# C28 fullreview：管理和DDR实际绑定

冻结UALink f2457bd、HIFM 0.1.4 8b2ec9d；本批开始前工作区干净。用户已授权逐批修正/验证/提交/push。未修改HIFM原模块；后续独立光口批次在本批交付前不开始。

发现、建议复核和清单：

- HC01 P1：原BAR2仅8KiB且已满。接受UALink构建显式扩1MiB，原地址保留，新增独立diagnostic aperture。真实CIPS参数和NoC地址回读验证；不偷偷覆盖HIFM CSR/msg。
- HC02 P1：原C17 GroupWindow与当前板级scanner不是同一入口；完整shell ABI尚无RTL。接受直接复用HIFM Mmio，单独明确诊断ID/version，保留job ABI窗口但不冒称其已实现。拒绝重新实现MMIO/DMA驱动和PIO payload portal。
- HC03 P1：host逻辑DDR与PL物理地址不同，且硬件不能屏蔽旁路原始DMA写。接受静态独立64MiB（TX32+RX32）及显式双地址；调用方在完整操作期间持有owner，硬件冻结本地引用。无硬件全局租约/写保护声明。边界/地址变异须失败。
- HC04 P1：C25先前250MHz局部结果不能当HIFM 300MHz通过。接受功能bringup端点与PL读口同为真实100MHz管理域，复用NoC原生额外clock。验证实际Vivado关联与回读；带宽和生产时钟后续报告。
- HC05 P1：CSR bus ACK不是DMA或buffer释放。接受单在途、结果显式消费、C25终态与sum流水线全部完成再发布；畸形AXI隔离，无CSR清fault。覆盖背压、迟到响应、结果保持和写配置拒绝。

具体实现/验收合同：docs/interfaces/HIFM_CONTROL_BINDING.md。代码前先冻结上述分配与语义；RTL/host/构建及测试只在此范围，不实现未知DL/PL2.0字段。

HC06（测试夹具修订）：首轮Icarus fixture将所有valid声明初始化为0，vendor always@*的next寄存器初始化事件未发生，首个reset释放后传播X导致写等待。readonly VCD确认初始源为vendor next组合值。接受fixture在t=1ns、reset保持期间由未定态驱动valid=0，按标准测试输入初始化顺序消除竞态，不改HIFM vendor RTL；后续68次probe/所有AXIL访问通过。

HC07（真实工具失败）：r1把fc4_channel_init.v以SystemVerilog类型读入，Vivado BD module_ref拒绝SV顶层。接受.v以Verilog读入、.sv保留SV，并为新增SV控制端点加纯接线Verilog wrapper。清单：实际Vivado重跑并回读参数/地址/时钟；不使用结构stub代替原控制端点。

HC08（真实工具失败）：r2 module_ref接受Verilog wrapper，但其参数UI拒绝64'h...格式的64bit BUILD_ID。接受wrapper仅用HI/LO两个32bit整型参数拼接原SV BUILD_ID，Tcl传普通整数；读回CSR仍为同一64bit指纹。重跑完整生成和wrapper级RTL测试，不改变已冻结诊断ABI。

HC09 P1（真实工具失败）：r3验证固定FREQ_HZ=100000000与原生clk_out2=99999001不符。接受去除新增module固定频率，沿真实IP传播并断言所有实际连接频率相同、在名义100MHz容差内；记录实际值，不改HIFM clock helper或伪造频率。

HC10 P1（复位复核）：host_reset/initialized异步断言、同步释放，不能直接进入新增同步if/ready/CE。接受本模块真实XPM sync reset同步双边沿（INIT=1）后才作为普通控制reset；全局reset须持有且NoC已协调隔离。实际XPM RTL回归改在A7048执行，本机缺Vivado明确skip，无行为替身。

修改后复核：69次probe与4类变异在真实XPM/HIFM仿真通过，7项host测试通过；126项本地回归通过、6项缺Vivado skip（新增2项已在A7048执行，其它未变单元沿用冻结证据）。实际BD审计核对两个BAR、3条实际AXI接线、双DDR/CSR地址、99999001Hz关联和build参数，NoC compiler成功；未进行完整系统synth/place/route。

最终控制叶子OOC（名义100MHz、10ns，较实际管理时钟略保守）setup +4.703ns/hold +0.035ns，DUT 4198 LUT（含372 LUTRAM）、2309 FF、7 RAMB36+2 RAMB18。保留2条AVALXA-268（原DMA FIFO common-clock写模式碰撞检查）和1条RTSTAT-10（OOC外边界）；不改HIFM RAM模式或降低DRC等级，未执行该原生BRAM碰撞后仿。本增量最多4个输出beat，不会填满原32深FIFO，仍需完整物理/primitive回归确认其映射。

BD保留3条reset Critical warning：原pl_reset/host_reset的异步源进入初始化同步逻辑，及新control异步输入；新增control内部通过真实XPM sync_rst双边沿同步后才进入普通控制。原始CPM/DDR的共享段和unused-interface tie-off warning保留在console，无waiver；BD验证/NoC编译成功不等于完整CDC/RDC/STA通过。

其它维度：未改HIFM原文件/driver/CPM bypass能力；未虚构完整job ABI或Core身份。host raw DMA写保护和长期资源owner不在硬件自创，guard不是通用租约。剩余capture/光口控制/完整物理工作按顺序后续实现。必要本批修正与验证已完成，交付前核对staged scope/hash/远端commit。
