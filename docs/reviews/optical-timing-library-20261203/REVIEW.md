# C42 原语时序库探针 fullreview

冻结 main 19887e8fda1b386d23452b601a175fc1bbf67262。范围仅为 Vivado 2025.2 FDRE 模型与时序检查机制诊断，不是 DUT 仿真，不使用它证明 C39 STA 或 PL SDF 通过。

TL01 P1：FDRE 的 LOC/XON 与 specify 块受 XIL_TIMING 控制，未证明预编译 unisims_ver 实际启用。接受用单 FDRE、LOC 参数及显式合成 SDF setup/hold 违规探针检查，正控制保持安全相位，负控制故意贴近时钟沿；只在探针使用人工延迟，绝不写入 DUT SDF。

清单：保留官方模型来源/hash→相同 SDF/库下安全与违规输入→核对标注错误、实际 timing violation/notifier；若默认库不支持，则记录原始错误，再使用官方原语源码 + XIL_TIMING 诊断，不能关闭检查。此探针不替代全部原语覆盖、完整 SDF 命中、两角回放或板卡验证。只添加诊断文件，不改 RTL/HIFM/布局。


TL02 P2（探针自身）：初版额外要求负控制 Q 变 X，但实际报告 setup/hold 违规、Q 仍可为正常值。核对官方 FDRE.v：声明 notifier/notifier1，但行为 Q_out 不由 notifier 赋 X，不能凭假定要求该模型输出 X。接受修正探针验收为 SDF 标注成功、安全输入无违规、负控制明确两项 setup/hold 报告；不修改官方模型或关闭任何检查。后续 DUT 即使字节 oracle PASS，也必须独立拒绝 timing violation 日志。r2 因额外 Q-X 断言失败，保留该次日志；不是 DUT 或厂商模型失败。

执行前 locale 启动失败保留；按项目既有 LOCPATH 设置后恢复。默认 unisims_ver 的实际 FDRE LOC 参数 elaboration 失败；simprims_ver 成功接受且负控制准确报告 1000 ps 限制内的 100 ps setup/hold 违规。不是通过私编译或降级功能模型绕过问题。

修改后复核：最终 r3 同一探针与 SDF，安全控制无 Timing violation，负控制恰有 setup 与 hold 两项，双方标注成功/正常结束，检查退出 0。保留厂商原生模型及全部检查参数；官方源码/库指纹、最终日志已归档。仅 FDRE 工具机制诊断通过，不涉及生产代码回归；全部 DUT 原语覆盖、实际两角/CDC/RDC/实板未运行。
