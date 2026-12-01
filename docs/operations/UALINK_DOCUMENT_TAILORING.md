# UALink 文档结构采用与裁剪

Document ID：UALINK_DOCUMENT_TAILORING；日期：2026-12-01；状态：Draft。

采用HIFM ACU-FPGA的 requirements、architecture、modules、interfaces、verification、operations、reviews、assets 结构。只描述UALink新增模块/接口增量，复用HIFM的部分以HF引用索引为准，不复制其需求或内部设计。

FPGA模块采用十二章：边界、结构、全部端口、格式/存储、状态、FSM逐拍动作、数据通路/流水、并发/反压、初始化/停止/错误、周期展开、资源吞吐、编码与交付。软件模块采用HIFM软件模块十五章组织，不强套RTL状态机。总体设计是系统入口。

模板参考为本地STD的 design/fpga-module-design.md；metadata记录实际参考文件hash和tailored状态。保留项目明确要求：图与流程使用OmniGraffle原生对象，.graffle在architecture、PNG与清单在assets。二进制ABI字段仍由现有JSON唯一拥有，不生成第二份手写布局。

当前正式标准端口、codec/PHY、光口控制器及HIFM实际接口尚未全部冻结，故端口表用明确工程字段和参数/未决项区分；这是设计未完成项，不能以“章节齐全”批准可编码或标准兼容。本轮只做结构、元数据、引用与合同一致性检查，不声称STD全项合规/人工批准。

目录迁移前后hash见 [迁移清单](document-structure-migration-20261201.json)；报告JSON中的历史路径/hash保持其原来时间点含义。HIFM两份时序方法文档继续保留在HIFM，仅更新导航，不重新迁回。
