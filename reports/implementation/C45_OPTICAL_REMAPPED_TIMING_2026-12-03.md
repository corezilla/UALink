# C45 修正后的光口 DMA PL 两角回放

**新布线的 fast/min、slow/max 均通过，时序违规为 0。** 同一端口级 oracle 完成 6116 字节独立数据检查及 92 字节 padding 零检查，覆盖跨页/多 chunk、非对齐源、FIFO 回卷、held AR/APP、结果消费和 PHY loss 后 UNKNOWN 引用保持。

| 实际运行 | 结果 |
|---|---|
| 新网表 F_impl 正例 | PASS |
| F_impl 独立黄金源偏移负例 | 唯一预期 RX byte/padding Fatal；核验通过 |
| fast/min | PASS，50.676 us，0 timing violation |
| slow/max | PASS，50.676 us，0 timing violation |
| 仓库回归 | 175 项：165 PASS、10 skip |
| 专项检查 | 10 项 fixture、2 项原 HIFM 方法检查通过 |

两角执行于干净注释标签 `ualink-optical-remapped-c45-20261203`，提交 `2c432aa971f4322f839f6a45ee73f32d48495809`。物理方法标签为 `ualink-optical-reset-c44-20261203` / `b09557bdb37a5b1d7b1c1bc7dc44f5056767bcb7`。精确 DCP SHA：`ae8b019fec98c51568687f6259e88499f6bb8f98531a4d06130d2c79751e6668`。方法、回放和后续报告提交分别记录，未将当前 main 冒充执行版本。

[C43](C43_OPTICAL_PL_TIMED_2026-12-03.md) 旧布线两角虽数据正确，仍有 161/77 条同步 R 脉宽违规。沿用原 HIFM RESET 重映射方法，只适配六个新增状态 FF 并验证其 R 脚 GND；[C44](C44_OPTICAL_RESET_REMAP_2026-12-03.md) 完整工程重新布线后 setup +0.003 ns、hold +0.010 ns，108602 nets fully routed，4468 个 capture LOC/BEL 及全部板级/clock 属性保留。未改生产 RTL、原 HIFM 模块、IP 或约束。本次两角不再出现原有脉宽违规，也没有新增 setup/hold 等时序事件。

回放仍使用原始厂商时序库及全部检查，未关闭 pulse/notifier/timing checks。原始 filter SDF 的 18768 个原语延迟/检查块逐块不变，60913 条 IOPATH、9000 个 TIMINGCHECK 实例均保留；73268 条选定连线逐条核对，其中 9039 条为实际 BUFG 到时钟脚。工具两角均明确报告标注成功，无未匹配项；文件库存不是工具逐项运行时命中计数。新回放有 139 条与冻结 C40 日志精确一致的环境/BRAM warning，原文保留，没有用它们豁免时序违规。厂商库/FDRE/glbl 指纹与已验证版本一致。

错误根实例负例保留 C43 在同一工具、同一顶层路径上的实际拒绝和严格核验，本批未在新 DCP 上重复展开该负例；新 F_impl 黄金参考负例已实际重跑。功能三组正例 fixture 内容一致，负例只修改独立期望源地址。两角内存峰值约 3.02 GiB，OOM 为 0；任务均退出 0，原其他 HIFM 任务未被终止。

[完整 receipt](optical_remapped_replay_2026-12-03/confirmation.json)记录每角 DCP、网表、原始/适配 SDF、fixture、日志和资源指纹；[fullreview](../../docs/reviews/optical-remapped-replay-20261203/REVIEW.md)记录冻结、建议复核、修改和执行后验证。原始大网表/SDF 留在 A7048 receipt 指定路径，Git 归档核验工具、指纹及文本证据。

范围是完整 HIFM 基座/光口工程中的 **optical_dma 父级 PL 定向回放**，DDR/APP 对端为明确协议模型。C27 跨域会话、独立控制预取、真实 NoC/PCIe/DDRMC/native MAC 事务、CDC/RDC、112 项原有未约束内部端点、板卡及正式 UALink 2.0 Core 均不由本结果关闭。
