# C28 HIFM管理与DDR第一阶段实际绑定

冻结输入UALink f2457bd4b42b19ea8cd57e31d639430e4f70697b，HIFM 0.1.4 / 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4。当前只实现不依赖DL/PL2.0的管理/DDR诊断，标准Core仍未完成。

## 交付

新增[控制端点](../../rtl/platform/ualink_hifm_control.sv)及纯接线Verilog BD wrapper；复用真实HIFM axil_register、axi_dma_rd与C25，不修改HIFM原源。[真实BD构建](../../scripts/ma_x3_hifm_control_bd.tcl)直接消费原CIPS/CPM、NoC/DDR、clock helpers，不实例化旧业务；BAR2只在UALink构建配置中显式扩大到1MiB，旧地址保留，UDBG诊断银行位于+0x4000/4KiB，完整job ABI仅预留+0x2000/8KiB。不能把UDBG ID当完整shell ABI已实现。

[资源分配](../../fpga/targets/ma_x3/hifm_control_binding.json)：c2最后64MiB，TX staged/RX capture预留各32MiB；当前硬件只读staged，host 0x1fc000000与PL 0x9fc000000明确分开。probe支持1..256B、冻结配置/owner、完整payload/DMA终态与4级sum流水线排空后发布结果，显式消费才释放；协议故障隔离，无CSR强制清理/自动重试。SUM为局部字节和，不是强完整性校验或对端成功。

同一[HIFM薄绑定](../../sw/lib/ualtest/hifm_binding.py)增加ControlProbe与只读control-status CLI，直接复用HIFM Mmio/bounded_dma及caller owner guard；整个写入、独立回读、probe和结果消费保持同一owner。新薄绑定不使用旧GroupWindow访问当前板级scanner，不新写DMA驱动或PIO portal。异常保留uncertain及本地引用；硬件不阻止其它进程/原始CPM DMA写，真实授权与不确定恢复仍由上层负责。

## fullreview与验证

[HC01..HC10 review](../../docs/reviews/hifm-control-20261202/REVIEW.md)保留发现、建议复核/清单及修正：BAR满、两种host/PL地址、旧portal不匹配、同步reset、实际频率及Vivado module_ref类型/参数限制。真实工具r1/r2/r3失败留存，不冒用中间通过或掩盖频率差异。当前诊断/PL读口使用真实管理域，名义100MHz；最终BD传播频率为99999001Hz，NoC额外aclk1原生处理该PL入口，保留原CPM/基础clock配置。

A7048真实XPM/HIFM模块回归：69次probe，64种字节偏移，跨4KiB/region尾边界，4类非法范围，AW/W分离、B/R背压、stalled AR保持、在途/结果配置冻结、显式释放、SLVERR和畸形RID隔离。地址混淆、owner写保护、sum错误、提前发布4种变异均被测试抓获。DDR响应为字节级fixture，未模拟NoC/DDR硬IP。

主机7项测试使用实际HIFM bounded_dma对稀疏常规文件访问，并编译实际mmio32.c执行只读CLI，CSR/错误注入部分为fixture；覆盖非重入owner整操作只进一次、旧8KiB映射/身份/范围拒绝、提交后异常/超时/读回不符不重试。文件测试不是板卡测试。本地126项通过，6项缺Vivado skip，其中新增C28两项已在A7048执行；其它未变模块沿用其冻结证据。

完整结果/源码和报告hash见[confirmation](hifm_control_2026-12-02/confirmation.json)。真实BD validate/generate、NoC IP编译与独立控制叶子物理结果各自分开报告，均不等于完整系统FPGA布局布线。

## 尚未完成

真实队列/设备、DDR写入可见性和跨CPM行为需板级验证；当前未编程板卡。完整capture写入、真实MAC/GTM控制与状态、光口闭环、完整系统综合/CDC/RDC/STA和后仿仍按后续顺序推进。标准2.0 DL/PL编码等待正式正文，不用1.0填空。

最终独立控制叶子物理：setup +4.703ns、hold +0.035ns（10ns注册边界，非完整NoC系统路径），DUT 4198 LUT/2309 FF/7 RAMB36+2 RAMB18。DCP sha256=cff3517dc051e5e42b8f1f0d1e9c2fc259090f5c50ce3882607cbc8df3c19bc8。保留AVALXA-268×2和RTSTAT-10×1 warning；原DMA primitive碰撞后仿未运行。

真实BD验证/生成、NoC IP编译及连接审计已通过；实际build指纹acba6a73f7291ff2，管理/PL读入口均99999001Hz。保留3条BD reset Critical warning和原NoC/shared-segment/unused-interface warnings，无waiver；这些结果不宣称完整CDC/RDC签核。读probe真实DDR硬件/队列/可见性与完整系统STA仍未运行。
