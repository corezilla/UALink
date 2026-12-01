# UALink FPGA IP Core 首轮预研摘要

日期：2026-12-01。交付状态：**公开资料研究完成；规范正文逐条核对与硬件可行性验证待开展**。

## 主要结论

建议继续预研，以 **200G 规范族中的 100G/lane 模式、单端口端点**作为首个验证候选。其物理速率更接近现有高端 FPGA；关键风险是 PCS/RS/FEC 是否能满足标准行为。该建议不代表已冻结器件、profile 或已证明标准互操作。

当前公开版本为 Common 2.0、200G DL/PL 2.0、128G DL/PL 1.0、Manageability 1.0、Chiplet 1.01，另有历史 200G 1.0。来源为 [联盟规范目录](https://ualinkconsortium.org/specification/)。3.0 仍按公开路线图的未来版本处理。

不能将 FPGA 功能原型、100G/lane 标准链路、200G/lane 满速实现混为同一结果。单 lane 200G 对本轮查到的 FPGA 候选存在明显线速缺口；UALink128 还需确认 PCIe ESM 和底层接口条件。

## 阅读入口

| 文档 | 内容 |
|---|---|
| [规范状态](../docs/requirements/spec/SPEC_STATUS_2026-12-01.md) | 当前版本、2.0 变化、下载和正文核查边界 |
| [FPGA 可行性评估](../docs/reviews/feasibility/FPGA_FEASIBILITY_2026-12-01.md) | 实现路线、候选平台、PHY 难点、量级估算与 HIFM 边界 |
| [待确认清单](../docs/reviews/feasibility/OPEN_QUESTIONS.md) | 进入实现前的阻塞项与厂商技术问题 |
| [验证关口](../docs/verification/BRINGUP_GATES.md) | 从规范到码流、协议、时序、板级和 HIFM 的验收证据 |
| [来源登记](../references/SOURCES.md) | 第一方链接、资料日期、证据等级和访问限制 |
| [厂商接口补充调查](../docs/reviews/feasibility/VENDOR_INTERCONNECTS_2026-12-01.md) | 各家三层连接方式、OAC v0.9.0、ZettaMAX 料号、UALoE 与原生 UALink 区分 |
| [公开 PDF 校验记录](../references/papers/download_manifest.json) | 五份原始公开 PDF 的来源、大小与 SHA-256 |

## 已完成与未完成

已核查官网公开规范列表、相关发布公告、公开技术演讲和厂商资料；已保存五份公开 PDF，并对关键分层、DL/PL 更新、128G 路线和 PHY 页面进行文本/图示核查。已整理研究结论与验证计划。

尚未取得受评估协议流程约束的最新版规范正文，未提交下载表单或代接受协议；尚无 RTL、FEC 复用实验证据、资源/时序结果、器件报价、板级测量或独立互操作结果。量级计算明确为模型假设。

下一步以 PCS/FEC 接入验证和规范最小端点 profile 核查为先；通过后再投入完整 RTL。当前没有向外部发送询问、购买硬件或修改 HIFM。
