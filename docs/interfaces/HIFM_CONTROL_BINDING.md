# HIFM管理/DDR第一阶段实际绑定

C28，2026-12-02。冻结输入UALink f2457bd4b42b19ea8cd57e31d639430e4f70697b；HIFM 0.1.4 / 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4。复用CIPS/CPM、NoC/DDR、HIFM axil_register、axi_dma_rd及host Mmio/bounded_dma，不改原模块。此阶段实际新增一个诊断控制端点并通过NoC读取DDR，不实现标准UALink或完整job ABI。

## 地址与资源

UALink构建配置显式把两个CPM的PF0 BAR2从8KiB扩为1MiB，基地址转换不变（0x20100000000）；不得用旧8KiB映射运行新镜像。BAR相对0..0x1fff保留HIFM原CSR/msg地址，0x2000..0x3fff预留现有shell ABI，当前均不实例化、不假造其ID/完成；当前诊断银行为0x4000..0x4fff。未来MRMAC 0x10000/64KiB、GT 0x40000/256KiB预留但未连接。未映射区域应返回总线decode error。

DDR预留c2最后64MiB：host DMA地址0x1fc000000、PL物理地址0x9fc000000。前32MiB为staged TX，后32MiB为RX capture预留；当前硬件只读staged TX，RX写入尚未开放。c3和其余c2不属于本增量分配，不开放peer-target。该分区是此镜像的集成分配，后续合入HIFM须加入其资源表，不能称已获通用HIFM租约。

诊断端点与PL读口均使用HIFM真实clk_m=100MHz；c2新增NoC原生aclk1承接100MHz PL读口，保留aclk0/CPM 300MHz原时钟。NoC处理其内部跨域，不添加假时钟、不把C25局部250MHz结果外推到300MHz。此为功能bringup配置，非100G持续带宽配置。Vivado必须验证新增NoC时钟/连接参数。

## 诊断寄存器（相对0x4000）

32bit LE、4B对齐。0x00 ID=0x55444247（UDBG）；0x04诊断版本=1；0x08能力=1（DDR只读probe）；0x0c状态bit0 owned、bit1 result、bit2 quarantine。配置0x10/14为staged相对offset低/高32bit，0x18为bytes（1..256），0x1c为caller sequence。0x20命令：1执行probe、2消费结果/释放；其它拒绝。配置写仅IDLE允许，按WSTRB更新；命令须全字写，零WSTRB不执行。无效地址/未对齐DECERR，RO或状态不允许操作SLVERR，响应保持到握手。

结果0x24 sequence、0x28错误（0成功，其余为C25错误），0x2c有效字节数、0x30字节无符号和（32bit）。0x40/44 staged host base、0x48/4c staged PL base、0x50 staged bytes、0x54 capture bytes、0x58/5c capture host base、0x60/64 capture PL base。0x68/6c显式非零64bit build ID。此诊断银行不是shell ABI v0.4，不发布其ID/version或标准Core ready。

一次probe必须先完整范围检查，再向真实C25发请求；在全部payload、DMA终态及加法流水线收齐前不发布结果。SUM只作调试数据检查，非强完整性校验或远端完成。Result保留至命令2；读结果不自动释放，失败/超时不自动重试。在途/结果保持期间配置和新probe均拒绝。C25协议故障进入quarantine，保留引用，无CSR强制清理或伪造done；系统协调总线隔离后才能reset。

## host所有权与可见性

直接使用现有HIFM Mmio对当前诊断银行读写；旧C17 GroupWindow不是HIFM 0.1.4板级scanner的任意寄存器入口，不能套用。bulk buffer仍通过HIFM bounded_dma读写，无PIO数据portal、无新驱动/设备。调用方持有同一个真实资源owner guard完成整个prepare/probe/结果消费；不是每次read32临时加锁。

依次确认镜像ID/build及范围→确认IDLE→写staged buffer→等待原DMA成功并独立读回校验→配置/提交probe→等匹配sequence的结果→核对sum/count/error→消费结果后再重用buffer。任何提交/传输后的异常均保留本地uncertain、禁止自动重试/写buffer。硬件无法阻止另一个进程或原始CPM DMA覆盖这块DDR；独占与入口授权由现有上层owner承担，不伪造硬件写保护。完成回读仅为本次观测证据，不是对未知驱动的通用fence保证；真板还须验证具体queue/驱动和跨CPM可见性。仅普通MM DMA queues受支持，不能启用原业务专用descriptor bypass队列。

## 本批验收与未运行范围

真实HIFM axil_register/axi_dma_rd RTL，独立AXI-Lite主机和字节级DDR模型：AW/W分离及背压、RO/部分写/非法访问、跨4KiB/最大长度/region边界、owner冻结/结果保持、DMA错误/畸形响应和超时不重试。A7048实际Vivado生成/validate真实CIPS/CPM+NoC/双DDR以及新增控制端点，检查BAR/地址/时钟回读；真实NoC编译/全系统综合/布线和板级访问须分别报告，不能由局部模型替代。后续依次接MAC状态控制、光口闭环、完整系统物理构建。

## 资源/时序补充

机器资源表：[hifm_control_binding.json](../../fpga/targets/ma_x3/hifm_control_binding.json)。现有shell job ABI仅预留地址，诊断银行独立标识、不可作为v0.4已实现端点使用。

CSR边界复用HIFM axil_register，AW/W/B/AR/R均REG_TYPE=2：各通道2项弹性寄存，前向/反压均由原寄存级切断组合贯通；原AW/W顺序各自保持，端点配对处理，另各保留1个本地B/R响应直到握手。总bus storage为原模块通道寄存/元数据，不新增多事务job队列。

C25已有4×577bit冻结块及原DMA内部FIFO，容量/释放沿用其合同。新增sum数据流水线为(8+4+2+1)×16=240bit，count流水线4×7=28bit及4bit有效标记；只存每beat统计，不保存第二份payload。每级一拍，可连续接受beat，末beat后必须等4级全排空和C25 done才能发布。sum/count结果保持至显式消费；payload和sum流水线数据不复位，有效位由初始/协调reset处理。100MHz为功能bringup选择，额外NoC时钟与bulk host可见性仍须用真实系统验证，不以浅buffer吸收持续100G输入。

只读命令：`PYTHONPATH=sw/lib python3 -m ualtest control-status --binding <confirmed.json> --hifm-tools <HIFM/fc4_replay.py> --hifm-sha256 <actual_sha256> --mmio-helper <existing_compiled_mmio32>`。binding复用HIFM的`mmio.device/offset/bytes`，新增显式`control_build_id`（16位hex，来自实际构建binding.txt）及`address_map_confirmed=true`。不猜设备节点、不用旧8KiB映射、不自动编译替代驱动。API `ControlProbe.probe`必须由已有owner调用；CLI本批只读状态，不提供脱离owner的DMA写入/重试入口。测试用常规文件和RTL DDR响应fixture不是板级验证。

队列模式依据：[AMD PG347 / MM Operation](https://docs.amd.com/r/en-US/pg347-cpm-dma-bridge/Operation)说明MM可接内部descriptor engine或bypass输入，internal队列不可另喂bypass descriptor；[Descriptor Engine](https://docs.amd.com/r/en-US/pg347-cpm-dma-bridge/Descriptor-Engine)按队列模式路由描述符。因此保留HIFM CIPS的bypass能力配置，当前镜像不处理旧业务bypass队列，要求上层选定/验证正常MM队列；不因存在bypass端口就擅自改掉原CPM参数，也不声称已验证现有真板队列上下文。
