# C41 SDF 导出边界核查

本批为带 SDF 后仿的前置审查，**未运行时序回放**。冻结 C39 最终完整布线 DCP `8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8`；沿用 C40 `optical_dma` 父级合法 PL 切分。没有改变布局、RTL、HIFM、时钟约束或原始延迟。

Vivado 2025.2 官方只读探测完成，三种结果如下。

| 导出选择 | INTERCONNECT 条目 | 外部 APP 时钟至切分内部条目 | 结论 |
|---|---:|---:|---|
| C40 `-cell` | 65418 | 0 | 内部数据连线存在，外部时钟布线缺失 |
| `-cell` 加 `-filter_cell` | 65418 | 0 | 组合选项没有补回时钟 |
| 仅 `-filter_cell` | 77702 | 9039 | 保留实际时钟连线，但路径为全设计绝对路径且含跨边界数据连线 |

三者均有 18759 个 CELL、60891 条 IOPATH、9000 个 TIMINGCHECK 块；这些是文件清点，**不是仿真标注命中数**。例如 APP BUFG 输出至 reset FF 时钟脚的 fast 延迟为 `(2433.2:2847.4:2847.4) ps`。若仍使用缺失这些连线的 SDF 配合理想时钟，就没有回放这些真实延迟和偏斜。

因此不能直接启动原 fixture 后就声称两角时序验收。下一批需处理显式 PL 时钟边界及非采样相位 BFM，再验证厂商模型 timing checks、实际 SDF 命中和错误绑定负例；仍然排除边界外真实 NoC/CPM/DDRMC/MAC 事务。不得编造物理延迟、跳过未绑定项或关闭 notifier 来换取 PASS。

原始探测 Tcl、日志、可复核的清点脚本与 hash 见[证据目录](optical_sdf_boundary_2026-12-03/inventory.json)，[fullreview](../../docs/reviews/optical-sdf-20261203/REVIEW.md)记录接受/拒绝建议和未运行项。约 25/33 MiB 的原始 SDF 保留在 A7048 receipt 指定路径，Git 只归档 hash 与清点。脚本不解析通用 SDF，不改写原始产物，也不作为合法性或时序验收工具。
