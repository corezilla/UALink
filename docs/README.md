# UALink 设计文档入口

采用HIFM ACU-FPGA文档结构。只设计新增内容；复用HIFM管理、PCIe/DMA、DDR/NoC、驱动和既有平台机制时，引用原设计。现阶段不计划改变原模块内部设计，集成增量为顶层连接、资源/地址及构建配置。

| 目录 | 入口 / 内容 |
|---|---|
| requirements | [新增需求UR-01—15](requirements/UALINK_REQUIREMENTS.md)、平台范围及规范资料状态 |
| architecture | [系统总体设计](architecture/UALINK_SYSTEM_DESIGN.md)、已有P1专题及原生OmniGraffle |
| modules | [新增模块索引](modules/README.md)：七份FPGA十二章设计和一份软件设计 |
| interfaces | [工程接口](interfaces/P1_INTERNAL_INTERFACES.md)、[机器目录](interfaces/UALINK_INTERFACE_CATALOG.json)、[ABI](interfaces/SHELL_HW_SW_ABI.md)、[HF复用引用](interfaces/hifm/HIFM_REFERENCE_INDEX.md)、buffer/时序合同 |
| verification | [需求/设计/验收矩阵](verification/UALINK_DESIGN_VERIFICATION_MATRIX.md)、模型与端到端验收 |
| operations | [编码准入](operations/CODING_READINESS.md)、 [实施计划](operations/MA_X3_DESIGN_IMPLEMENTATION_DEBUG_PLAN.md)、[结构裁剪](operations/UALINK_DOCUMENT_TAILORING.md)、[目录迁移](operations/document-structure-migration-20261201.json) |
| reviews | [编码准入Fullreview](reviews/coding-readiness-20261201/README.md)、 [新增设计Fullreview](reviews/fullreview-20261201/README.md)、[此前设计补齐复核](reviews/design-completion-20261201/REVIEW.md)与可行性研究 |
| assets | [图稿索引](assets/README.md)、PNG导出和图册清单 |

时序经验和逐级开放方法保留在 [HIFM](../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/README.md)，不复制回本项目。当前模块为Draft，正式codec/PHY和实板尚未通过；既有模型21项保持原范围。
