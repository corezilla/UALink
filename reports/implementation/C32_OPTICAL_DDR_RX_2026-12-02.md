# C32：工程帧完整捕获与HIFM写回

基线4c41561ba28b9eaf1e45e0bf4b667a87e56efb6c已push/远端一致。本批按[捕获合同](../../docs/interfaces/OPTICAL_DDR_RX_ENGINE.md)新增独立384b完整帧scratch及固定两周期32bit回调，直接复用HIFM fcp_writer/ram_stream/read_queue/axi_fence。未改原HIFM/C25—31模块；尚未接入实际NoC/原生光口/host闭环，不是标准Core。

RTL验证通过87帧（14种长度×6种offset、连续复用，加AW/W先后次序、fence反压和已知结果保持）。独立模型检查完整帧接管后才写DDR、每个512B/4KiB burst、实际B退休/最后写字readback fence、逐字节/padding及左右哨兵。覆盖非法参数/keep/last、错误BID/RID/BRESP/RRESP/RLAST、partial捕获故障、held AW/W/AR、已承诺RAM回调不取消、空闲异常响应不接新命令、UNKNOWN consume不恢复；12种变异全部被拒绝。

拥有权复核修正为：完整帧已冻结到scratch后脱离源PHY，之后失链仍完成本地DDR写回/fence，留给host诊断；C30/runner独立报链路失败，不能把局部VISIBLE当链路成功。未完整捕获时的会话故障、整个写回期间的目标lease/AXI错误仍保留未知引用。详见[fullreview](../../docs/reviews/optical-ddr-rx-20261202/REVIEW.md)。

真实VP1502注册边界物理在100MHz、setup/hold均0.100ns不确定度下通过：setup +4.245ns、hold +0.004ns，全路由。hold余量只有4ps，不能外推活动整机。routed DCP远端保存于`/home/a7048/ualink-c32-20261202-r1/physical-r1`，SHA=`d3b3e44dbcb20615445871f732b2c7f086f96320a393ef4c8fdb483630a41e48`。

scratch逻辑1536B，另有384bit read-word和32bit回调数据（52B）、415bit优化前控制/metadata；HIFM写者的512B holding、收集寄存器及四槽返回队列另按原设计复用，未隐去。实际scratch用了5×RAMB36E5+1×RAMB18E5，物理block容量24.75KiB（含parity及未用深度），不能把1.5KiB逻辑容量当器件占用。单读/写阶段互斥、源尾字/物理padding零填充，未加整块RAM复位。

对实际WEBWE[8]转换告警，先检查全部5颗36K为PARITY_INTERLEAVED，再从同一routed DCP导出实际DUT及原注册夹具功能网表。参照[AM007的byte write语义](https://docs.amd.com/r/en-US/am007-versal-memory/Byte-Wide-Write-Enable)，该位作用依赖真实模式；没有一概忽略告警。测试wrapper仅旁路1390个已核对CE=1/R=0/bclk的显式测量边界FF，保留真实父层常量/LUT/时钟及未改DUT网表，不使用force或修改AMD模型。AMD原语功能复验87帧通过，padding/哨兵字节一致；导出时的LUT误匹配和准备时的实际父层别名拒绝过程均保留。此为实际mapped cell功能检查，不带SDF、不含这些边界FF延迟；依赖RTL内部别名的回调在途/内部RID退休观察仅在RTL测试，不冒用映射模式覆盖。

未运行/未完成：实际NoC/CPM/DDRMC与光口活动通路、host runner、完整Core、整机STA/CDC/RDC、SDF后仿、真板。正式DL/PL2.0依ADR继续等待，局部结果不解除门禁。

修改后fullreview：RX01—10按上述有限范围复核；最终本地134项为124通过10环境跳过，RTL12变异与实际mapped功能复验各自留证，8项本批源码Mac/A7048一致。静态合同/引用/既有OmniGraffle导出哈希检查通过。原样工具报告保留尾随空格和EOF空行以保持SHA；staged diff空白检查仅排除该artifact目录，手写源码/配置/文档仍全部检查。下一批为实际管理控制、HIFM主机初始化与顶层连接。
