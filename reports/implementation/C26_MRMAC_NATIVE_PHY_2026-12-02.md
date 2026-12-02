# C26 可实例化的100G原生光口wrapper

新增`prepare_mrmac_phy.py`从真实Vivado2025.2供体生成`ualink_mrmac_phy.sv`，保留原MAC/GTM/clock/reset实现，移除四个测试发生器、示例stream mux和wrapper全局warning降级，新增384bit/66bit TX/RX端口、真实ready、原生clock、分开的用户/Core reset和真实链路/错误状态。无第二套CIPS，生产wrapper无force或固定ready。[端口合同](../../docs/interfaces/MRMAC_NATIVE_PHY_WRAPPER.md)。生成源留独立构建目录，仓库保留可复现程序，不复制厂商大块生成源。

A7048实际Narrow profile（MRMAC3.2、GTM、156.25MHz配置、Independent384b）通过新增端口接真实C12和字节oracle。MODE=0x40000A24、FEC=0、TX/RX配置精确回读；PCS锁定后TX/RX均52帧、好帧均51，C12交付50预期好帧并独立校验5629字节，坏FCS指示采样3次（不是3个坏帧；硬IP统计坏帧1个）。保留一个warmup丢弃与故意坏FCS帧。fast模式在116810ns完成，不能当full AM间隔、真实模块或标准UALink互通通过。

相较C16，本批不再force MAC用户数据/ready/status，而是经过新的真实native端口。AMD原GTM模型的16条integer串行loopback桥force仍保留，逐条白名单；不声称pin级电气仿真。实际r5复用同克隆project/模型库，增量重编译当前源，脚本/hash及全部失败留证；不是正式tag整板构建。

fullreview修正：空括号TB头识别；只白名单原厂串行模型桥；初始化须覆盖真实GT/Core reset，避免C12 X状态；Narrow模式不能套Wide MODE预期。4项本地结构/拒绝回归通过，实际联仿零未知wr_en。[review/失败](../../docs/reviews/optical-phy-wrapper-20261202/REVIEW.md)、[证据](mrmac_phy_2026-12-02/confirmation.json)。原例程axis clock wizard的fractional BANDWIDTH=LOW警告保留，物理集成须修正/验证，不能据功能仿真关闭。

生产buffer的协调reset、运行中PHY loss隔离/引用保留、HIFM BAR/CSR/DDR绑定、实际GT9/ref18及板卡XDC、标准Core承载和完整STA仍须继续。只导出复位/状态，不自动用PHY reset清C12/DDR占用。新wrapper没有新增payload buffer；原生硬IP资源映射和完整物理检查NOT_RUN。

C27后续源码复验：C11 reset到普通使能逻辑修正后，在独立clone的真实MRMAC/GTM项目重新执行fast联仿（/home/a7048/ualink-c27-20261202-r3/native-r4），52TX/52RX、51good双向、5629字节、3次bad-FCS indicator样本、Narrow MODE/FEC回读及116810ns结束均通过。当前confirmation更新为该源码/日志，原C26 receipt和日志保留作历史记录；C27 session本体不在这次native联仿中，不能合并宣称运行中故障端到端已验证。

C29后续核查：fractional BANDWIDTH warning已通过实际Clocking Wizard/Unisim最小复现定位为当前模型字符串/数值枚举比较误触发；LOW配置和模型均未修改，保留原warning及源hash。详见[C29](C29_OPTICAL_CONTROL_GUARD_2026-12-02.md)。完整系统clock/GT placement/STA仍未完成。
