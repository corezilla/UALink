# OmniGraffle 架构与流程图

按用户要求，项目架构图和流程图统一维护为 OmniGraffle 原生可编辑文件。PNG 仅用于预览，不作为唯一源文件。

## 统一图册

[打开 UALink 软硬件架构与流程图册](../architecture/UALink_System_Architecture_and_Flows.graffle)

图册共 17 张画布，前两张沿用早期协议/物理概念图，第三张起补齐独立核心、测试壳、主机软件及流程。图内标明当前工程设计状态，不表示新增模块已实现。

| 画布 | 内容 | PNG 预览 | 对应设计 |
|---|---|---|---|
| 01 | 端点协议逻辑架构 | [查看](01_Core_Architecture.png) | [核心详细设计](../architecture/MA_X3_ENDPOINT_DESIGN_P1.md) |
| 02 | 全双工 lane 物理接口示意 | [查看](02_Physical_Interface.png) | 概念连线，非连接器 pinout |
| 03 | HIFM 基座 + UALink 验证业务总体架构 | [查看](03_System_Architecture.png) | [壳总架构](../architecture/DEBUG_TEST_SHELL_ARCHITECTURE.md) |
| 04 | HIFM 基座上的业务替换与核心边界 | [查看](04_FPGA_Test_Shell.png) | [壳模块](../architecture/DEBUG_TEST_SHELL_ARCHITECTURE.md) |
| 05 | CLI、测试控制与 HIFM 现有访问库/驱动 | [查看](05_Host_Software.png) | [软件/驱动设计](../architecture/DEBUG_TEST_SHELL_ARCHITECTURE.md) |
| 06 | 准备、提交、发流、提交完成、结果消费泳道 | [查看](06_End_to_End_Flow.png) | [HW/SW ABI](../interfaces/SHELL_HW_SW_ABI.md) |
| 07 | 故障、停止、DMA 收束和 UNKNOWN | [查看](07_Fault_Recovery_Flow.png) | [异常测试](../verification/SHELL_END_TO_END_TEST_PLAN.md) |
| 08 | 测试任务状态机与结果所有权 | [查看](08_Test_Run_State_Machine.png) | [壳状态与 ABI](../interfaces/SHELL_HW_SW_ABI.md) |
| 09 | 硬件、软件和验证同步推进路线 | [查看](09_Implementation_and_Verification.png) | [MA-X3 实施计划](../operations/MA_X3_DESIGN_IMPLEMENTATION_DEBUG_PLAN.md) |

## 编辑与维护

新增画布的形状、文字和连接线均为原生对象；对象、连线和背景区域分层，背景层默认锁定。需要修改区域时可在 OmniGraffle 中解锁对应层。

PNG 由 OmniGraffle 实际打开图册后逐画布导出，已逐张查看。早期的 [两画布原文件](../architecture/UALink_Logical_Architecture.graffle) 保留，不覆盖其历史版本。

辅助布局源位于 `scripts/diagrams/build_ualink_atlas.py`，导出入口位于 `scripts/diagrams/export_ualink_atlas.applescript`。重新生成会备份当前磁盘图册到 build；运行前应先在 OmniGraffle 保存并关闭该图册，以避免版本冲突或遗漏未保存编辑。日常修改以原生文件为准，不以 PNG 反向重建。

检查与导出记录见 [atlas_manifest.json](atlas_manifest.json)。

当前版本按 [ADR-0002](../architecture/decisions/ADR_0002_HIFM_BASE_BUSINESS_REPLACEMENT.md) 修正：寄存器读写、PCIe/DMA、DDR/NoC 与访问库全部复用 HIFM，UALink 仅替换验证构建的业务，并使用独立 CSR/DDR 区。

## Buffer 与光口 Review 补图

画布 10：[Buffer 与光口协作预览](10_Buffer_and_Optical.png)，展示 DDR 分区/交接、staged 预取、片内协议缓冲、CDC/整单元适配与原有光口。设计约束见 [协作合同](../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)。图册现有十七张画布，新增图仍为可编辑原生对象。

画布 09 已按 FC4 会话经验改为 U0—U6 逐级开放：每次增加一个可归因功能、保留最后通过基线；配套 [实施合同](../../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/INCREMENTAL_TIMING_BRINGUP.md)。原 S1—S5 只是工作包路线，当前实际增量顺序以 U0—U6 为准。

## 新增模块结构图（画布11—17）

| 画布 | 新增内容 | 预览 |
|---:|---|---|
| 11 | 准入/UPLI | [准入/UPLI](11_App_Admission.png) |
| 12 | TL | [TL](12_TL.png) |
| 13 | DL/replay | [DL/replay](13_DL_Replay.png) |
| 14 | DDR业务适配 | [DDR业务适配](14_DDR_Buffer.png) |
| 15 | 新增光口 | [新增光口](15_Optical.png) |
| 16 | 新增管理字段/快照 | [新增管理字段/快照](16_Management.png) |
| 17 | 有限测试引擎 | [有限测试引擎](17_Test_Engine.png) |

原生图册位于 [architecture](../architecture/UALink_System_Architecture_and_Flows.graffle)，原模块设计引用 [HF索引](../interfaces/hifm/HIFM_REFERENCE_INDEX.md)。图稿表达新增模块与引用边界，不证明RTL/标准互通已实现。
