# C42 原语时序库检查

基线 main `19887e8fda1b386d23452b601a175fc1bbf67262`。只运行单 FDRE 诊断，未改生产 RTL、HIFM、IP 或布局。该探针使用人工 SDF 验证工具机制，**不是 DUT 延迟来源或 DUT 后仿结果**。

实际结果：Vivado 2025.2 默认 `unisims_ver` 下 FDRE 不接受 LOC，表明该库中的模型不含对应时序参数。改用工具自带 `simprims_ver` 后，LOC 和 SDF 标注成功；安全相位控制无时序违规，负控制在 205000/205100 ps 分别准确报告 setup/hold 违规（限制 1000 ps，实际间隔 100 ps）。未使用 nospecify、notimingchecks、sdfnoerror、sdfnowarn 或禁用 notifier 的参数。

同时修正探针验收假设：该版本 FDRE 源码声明 notifier/notifier1，但 Q_out 的行为更新未使用它注入 X。因此违规报告并不保证 Q 变 X，最终 Q 正常也不能豁免时序违规。初版额外 Q-X 断言失败已保留说明和日志；修正后的最终探针同时验证安全控制与违规控制，检查成功。

下一批时序回放必须优先选用时序库，并逐项核对实际网表使用的全部原语及 SDF 覆盖；本批只证明 FDRE，不推及 BRAM/LUTRAM/其他原语。C41 的真实时钟连线边界、非采样相位 BFM、完整 PL fast/min 与 slow/max、错误绑定负例仍未完成。

原始默认库失败、locale 启动失败、最终两组编译/标注/运行日志、探针及人工 SDF、官方源码/预编译库指纹见[receipt](optical_timing_library_2026-12-03/confirmation.json)。[fullreview](../../docs/reviews/optical-timing-library-20261203/REVIEW.md)记录发现、建议复核、修正与未运行项。最终诊断退出 0，未将预期负控制的 warning 当作 DUT 通过证据。C39 STA、C40 功能回放和 C35 原生行为联仿结论保持原范围。
