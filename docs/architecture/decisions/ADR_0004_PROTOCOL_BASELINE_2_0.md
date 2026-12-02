# ADR-0004：首期协议核固定UALink 2.0

日期：2026-12-02。状态：Accepted，来自用户本会话选择“2：必须采用2.0，协议部分等齐DL/PL正文后实现”。

正式目标为Common2.0配套UALink 200G DL/PL2.0。已有200G1.0正文仅作历史研究/差异比较，不作为2.0 DL/PL的实现替代，不混用版本后宣称符合2.0。

本地Common2.0正文已验证；DL/PL2.0仍无本地PDF，先前官方表单仅确认收到申请。2026-12-02再次核对[官方2.0入口](https://ualinkconsortium.org/specification/ualink-data-link-and-physical-layers-2-0-specification/)，入口/目录的Available Now文字不等于本项目已经取得正文；公开页面与媒体搜索未取得直接PDF。状态与原始来源/hash仍以[下载清单](../../../references/specs/download_manifest.json)为准。

依赖DL/PL2.0格式的新增协议编码及完整协议核等待正式正文，取得后先做目标profile、字段/流程/向量的fullreview，再继续实现；不以1.0填空。已有按Common2.0独立实现的UPLI连接/信用/准备发射模块保持其已验证范围，不等于完整2.0 Core。

继续推进不依赖该正文的工作：复用HIFM的PCIe/DMA/NoC/DDR/驱动、地址/资源分配、管理和测试绑定；100G MAC/GTM、buffer、时钟复位/CDC、运行中隔离和物理构建。开发光口/局部UPLI测试与标准协议端到端结果分开报告，未实现能力必须明确禁用，不以常量ready/done或自创码流代替。
