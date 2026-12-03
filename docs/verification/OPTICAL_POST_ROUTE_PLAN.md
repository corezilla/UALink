# 光口增量的布线后验证

通用流程、两角/标签/产物身份及Versal硬核限制直接引用[HIFM ADR](../../../HIFM/DATA/hifm-system-main/docs/90_decisions/ADR-0003-fc4-post-route-timing-regression.md)和[HIFM PL后仿计划](../../../HIFM/DATA/hifm-system-main/firmware/acu-fpga/docs/verification/FC4_PL_POST_IMPLEMENTATION_SIMULATION_PLAN_20261110.md)。本文件只列UALink新增工程模块的候选边界与观察迁移，不重写HIFM原方案。C39 已完成完整设计布线和 STA；C40 已从最终 DCP 合法导出 PL 父级网表与两角 SDF，并完成无 SDF 功能回放。C45 已完成 DMA 父级 PL 两角定向回放；其他边界仍按下表独立验证，参见[当前结果](../../reports/implementation/C40_MAPPED_FUNCTIONAL_2026-12-03.md)与[C41 导出边界审查](../../reports/implementation/C41_SDF_BOUNDARY_2026-12-03.md)。

完整物理构建使用[完整光口构建合同](../interfaces/WHOLE_OPTICAL_BUILD.md)的CPM/NoC/双DDR/MRMAC/GTM/活动DDR引擎镜像。物理输入先锁定已push注释tag、HIFM VERSION/commit及RTL/IP/XDC；后仿只归对应DCP。正式标准2.0 Core仍未完成，不能在报告中把工程自环改名为UALink标准互通。

| 新增候选边界 | 对应已有场景 | 后仿移植内容 | 当前状态/不能替代 |
|---|---|---|---|
| optical_dma的实际PL层次，含C33和原HIFM register/read-DMA/writer/fence | C33/C34暖场60B、1514B跨页/多chunk、padding、writer/fence阻塞、held AR/APP、UNKNOWN | 先从完整最终DCP核唯一实际层次/端口、原语/blackbox与路由，合法导出网表及fast/min、slow/max SDF；端口驱动/CSR核对与独立DDR oracle | C43旧布线两角因R脉宽FAIL；C44修正后C45 F_impl/fast-min/slow-max PASS；不含真实NoC/DDRMC/PCIe事务与外部MAC/CDC |
| C27会话的实际双时钟PL层次 | C27/C35 buffer保持、首尾resync、RX写者阻塞后的下一帧保持、PHY loss | 检查可合法导出的完整源→目的跨域边界；真实外部时钟关系，slot/引用仅通过有效端口及已有诊断观察 | NOT_RUN；不能用单个FIFO后仿代替跨域组合，也不能把CDC静态警告视为自动关闭 |
| 原生MAC/GTM与DDR客户端组合 | C35真实4帧、1634B逐字节/全部padding、真实MAC reset及已知结果 | 原生模型与PL网表必须分层标注；DDR仍明确协议模型，16条原厂integer serial bridge force仅在原生行为层 | fast 与标准 AM 行为联仿均 PASS（见 C35 补充报告）；该组合 SDF NOT_RUN，非真实NoC或板级 |
| 实物CPM/DDR/光模块及host服务 | C36控制流程、读取build/profile、源与目标全足迹oracle | 原HIFM实际独占owner及驱动，限定quiet外部自环后按tag/结果/计数交接；UNKNOWN不重试或解占 | NOT_RUN；不能由文件DMA或软件CSR fixture关闭 |

原TB的内部hierarchy、counter deposit和posedge输入更新不直接进入SDF测试。新增激励必须在安全非采样相位驱动输入，稳定valid/ready握手记账；C33 counter-saturation deposit保留RTL范围，不force网表。reset/GSR、clk插入延迟及init未知值依据实际导出/厂商库冻结；不能放宽uncertainty、关闭timing checks/notifier或关闭XPM检查来换PASS。

通过条件：合法导出且无未知blackbox；网表/两角SDF与DCP身份闭环；SDF标注实例/延迟/timing checks命中，缺失/错绑定被负例拒绝；所选端口级用例及独立oracle通过且无未解释时序/X错误。若某边界不受支持，保留工具原错误并记录BLOCKED，不删硬核后仍称完整系统后仿。

PL切分会排除边界之外的NoC/SmartConnect等硬核/布线，不能由BFM补造其实际时钟或延迟后宣称接口后仿通过。完整设计STA负责保留并核对这些源→目的路径；PL用例只归所导出子树及明确协议模型边界。

2026-12-03 库前置检查：[C42 单 FDRE 探针](../../reports/implementation/C42_TIMING_LIBRARY_2026-12-03.md)确认本机 `unisims_ver` 为该原语的功能模型，`simprims_ver` 可执行 SDF setup/hold 检查。后续时序 fixture 应核实际全部原语绑定时序库；必须独立拒绝违规日志，不能假定违规必令 Q 变 X。本探针不关闭 DUT 时序门禁。

C43 已完成真实 fast/min 与 slow/max，分别有161/77条同步R脉宽违规，数据 oracle 正确也不计时序通过，见[完整结果](../../reports/implementation/C43_OPTICAL_PL_TIMED_2026-12-03.md)。C44 按 HIFM 原有 RESET 重映射方法修正六个新增状态 FF，新布线及其后仿结论单列，不能沿用旧 DCP 结果。

C45 已在 C44 新DCP上完成同fixture的功能正负例和两角，0 timing violation，见[当前通过结果](../../reports/implementation/C45_OPTICAL_REMAPPED_TIMING_2026-12-03.md)。该结果只归 DMA 父级合法PL切分，C27及其他独立边界状态不变；不得删除C43失败记录或放宽检查。
