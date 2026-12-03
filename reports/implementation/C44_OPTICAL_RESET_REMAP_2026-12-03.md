# C44 六个新增状态 R 脚重映射及完整布线

物理方法标签 `ualink-optical-reset-c44-20261203`，提交 `b09557bdb37a5b1d7b1c1bc7dc44f5056767bcb7`。从冻结 C39 最终 DCP 修正六个新增状态 FF 的同步清零映射，未改生产 RTL、HIFM 原模块、IP、时钟或 uncertainty。HIFM 51 项输入及原工程 41 行源清单等价检查通过。

原 HIFM [reset 重映射方法](../../../HIFM/DATA/hifm-system-main/firmware/acu-fpga/tools/vivado/fc4_acc_alignment_opt.tcl)按 SHA 加载，原 property/opt/GND 验证正文不变；本项目只指定 TX/prefetch 的 state[0..2]。state[3] 的协调复位保持原样。重新合法 unroute/unplace、property-opt、place/route 后，六个 R 脚均核为 GND；原 4468 个 capture LOC/BEL、全部板级 port 属性与 clock profile、三个光口硬核站点均核对不变。

完整 HIFM PCIe/CPM、NoC、双 DDR、MRMAC/GTM 和活动工程 DMA：108602/108602 nets fully routed，routing errors 0；setup **+0.003 ns**、hold **+0.010 ns**，TNS/THS/失败端点均 0。8 项 bus-skew 均 MET，最小余量 1.665 ns。裕量很小，结论仅归当前冻结约束和精确产物。

新 DCP SHA-256：`ae8b019fec98c51568687f6259e88499f6bb8f98531a4d06130d2c79751e6668`。来源、完整日志、报告及资源记录见[receipt](optical_reset_remap_2026-12-03/confirmation.json)，[fullreview](../../docs/reviews/optical-reset-remap-20261203/REVIEW.md)。旧 DCP/SDF 未被覆盖，在本报告物理验收时新 DCP 尚未运行 SDF；后续已在 [C45](C45_OPTICAL_REMAPPED_TIMING_2026-12-03.md) 重新导出并通过同一 oracle 的两角回放。

原有 DRC 三类 warning 共 34 项，与 C39 一致，没有新增 Error/Critical Warning。check_timing 各类别与 C39 完全一致：no_clock=0、constant_clock=0、unconstrained_internal_endpoints=112、pulse_width_clock=5、no_input_delay=4。C39 报告将 112 项写成“常量时钟端点”不准确，已按原始报告更正；它们没有因此获得豁免。CDC/RDC、这些未约束项、硬核事务、板卡与标准 Core 仍为独立未关闭门禁。
