# C33 TX/RX调试管理组合

输入main 0d1d8b1a36c990ed6ee9f05b8ac6186da279228b已push核远端。复用冻结HIFM 0.1.4/8b2ec9d的实际AXI-Lite register、读DMA、writer与fence，原HIFM与C25—32源码未改。[合同](../../docs/interfaces/OPTICAL_DMA_DEBUG_CONTROL.md)、[fullreview](../../docs/reviews/optical-dma-control-20261202/REVIEW.md)。

新增UDMA 4KiB银行和C31/C32组合：逐引擎配置冻结；GO只在实际helper ready时当拍握手；已知结果与UNKNOWN分别保持原所有权；零WSTRB、非法高位、RO/地址/状态错误以及posted拒写sticky有明确规则。四个本地GO/APP尾计数饱和，不当作native或对端完成。C33不增加payload存储；显式333bit配置/计数/CSR控制，AXI-Lite五通道使用原HIFM skid。

实际HIFM RTL + 直接APP环回/首尾丢弃模型：RX先arm→60B warmup→60B实际帧；同epoch1514B帧跨chunk/burst回写，逐字节与独立地址函数比对并检查64B padding。AW/W前后顺序和B/R阻塞、配置冻结、描述符无效不读DDR、held AR/APP故障保持、UNKNOWN消费不回收、光口未ready不接受GO、近饱和计数均覆盖。近饱和使用显式test-only counter deposit，未force数据/请求/完成。10个mutant均被预期断言检出；首次两项mutant选择器不唯一的测试错误已修，原日志保留。

回归136项：126 PASS、10 skip（缺相应环境）；新增组合RTL无自身Verilator告警，沿用的HIFM/vendor告警原样记录。静态文档/源码/图稿hash检查单独记录，不能代替仿真。

首轮注册夹具100MHz/0.100ns setup+hold：setup +3.986ns、hold -0.065ns，已保留失败证据；641条同Slice RAMD32→FDRE路径经census确认属于47组预取payload/原DMA keep。冻结输入DCP/map与HIFM原pair-placement方法，修正后setup +3.968ns、hold +0.010ns，641个固定捕获位置逐项核验、全部布通。最终DCP SHA256 `e1a0a4fe6c910fc76b23a30ef4dab469676f018befc4e302d35b1bc6b9d9c5a5`，仅注册夹具内部时序通过；[封存确认](optical_dma_2026-12-02/confirmation.json)记录11项源码Mac/A7048一致、8项HIFM依赖一致、输入/报告hash。

首轮利用率（含2234个测量边界寄存器）：7178 LUT、10470 FF、12 RAMB36+3 RAMB18；DUT为7177 LUT、8236 FF，333bit本银行显式寄存器优化为332 FF，原HIFM AXI-Lite boundary为205 FF。BRAM总物理容量60.75KiB含parity/未用深度，不等于逻辑帧缓存大小。原生RAMB36E5→INT转换/外部OOC driverless输入等warning原样保留；此夹具只验证内部时序，未运行本组合映射网表的功能/SDF仿真。

未运行：实际NoC/CPM/DDRMC活动数据绑定、C33+真实MRMAC/GTM联仿、host设备访问、CDC/RDC整机签核、整机SDF后仿、光模块/板卡互通和UALink2.0完整Core。建议BAR2+0x6000尚非本批实际BD分配。上层仍负责独占板卡与DDR，UNKNOWN不得由释放进程锁变为可重用。
