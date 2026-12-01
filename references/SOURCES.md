# UALink 预研来源登记

检索日期：2026-12-01（Asia/Hong_Kong）。仅以联盟、标准相关厂商的第一方资料支撑技术结论。`Sxx` 是本项目来源编号；文档中的页码均为 PDF 页序，从 1 开始。

证据等级：**官方状态**用于确认发布与获取入口；**公开技术解读**不能替代规范正文；**厂商声明**不能替代本项目测量或独立互操作验证。网页日期、PDF封面日期、下载日期分别记录，不把搜索引擎抓取时间当作发布日期。

## 规范、联盟公告和公开技术资料

| ID | 来源与入口 | 日期或版本 | 本轮用途与访问状态 |
|---|---|---|---|
| S01 | [UALink Specifications](https://ualinkconsortium.org/specification/) | 2026-12-01 查看 | 当前公开规范目录；正文需进入各自下载页 |
| S02 | [四项新规范发布公告](https://ualinkconsortium.org/wp-content/uploads/2026/04/UALink-2.0-Specification-PR_FINAL.pdf) | 2026-04-07，2 页 | Common 2.0、200G DL/PL 2.0、Manageability 1.0、Chiplet 1.0 的发布公告；网页阅读，未归档 |
| S03 | [UALink Roadmap Insights](https://ualinkconsortium.org/blog/ualink-roadmap-insights-accelerating-open-scalable-ai-networking-1296/) | 2026-03-06 | 3.0 的 2027 年路线图；不能当作已发布标准 |
| S04 | [What's New in UALink? 技术演讲](https://ualinkconsortium.org/wp-content/uploads/2026/08/UALink-Deep-Dive-Webinar-Slides_FINAL.pdf) | 封面 2026-07-30；页脚 2026-08-17 | 80 页，已保存；p.4-6 为分层，p.39-44 为 DL/PL 更新与可选功能；是公开演讲而非规范正文 |
| S05 | [200G 1.0 Specification Overview Webinar](https://ualinkconsortium.org/wp-content/uploads/2025/04/UALink-1.0-Specification-Webinar_FINAL.pdf) | 2025-04-22 | 23 页，已保存；p.14 为简化 DL/FEC 结构；历史路线图不用于判断当前状态 |
| S06 | [UnifabriX: Accelerating AI with UALink](https://ualinkconsortium.org/wp-content/uploads/2025/12/UnifabriX_UALink-Webminar_20251210_PDF.pdf) | 联盟资源库标注 2025-12-10 | 32 页，已保存；p.3 标注 128G DL/PL 在 2025-09 发布及 PCIe 6.4 ESM 路线 |
| S07 | [Introducing UALink 200G 1.0，中文白皮书](https://ualinkconsortium.org/wp-content/uploads/2025/08/UALink-1.0-White_Paper_CH.pdf) | 联盟资源库标注 2025-08-22 | 18 页，已保存；p.8-10 的分层和物理层说明；翻译中的 GT/s 等单位需与英文和正文交叉核查 |
| S08 | [Introducing UALink 200G 1.0，英文白皮书](https://ualinkconsortium.org/wp-content/uploads/2025/04/UALink-1.0-White_Paper_FINAL_UPDATED.pdf) | 当前资源库链接；文件名含 FINAL_UPDATED | 11 页，已保存；p.5 为 106.25G/212.5G、PCS/RS/FEC 差异；不从 URL 推断修订日期 |
| S09 | [Common 2.0 下载与评估协议](https://ualinkconsortium.org/specification/ualink-common-2-0-specification/) | 2.0 | 阅读公开下载页；未填写身份、未提交接受协议，未取得正文 |
| S10 | [128G DL/PL 1.0 下载与评估协议](https://ualinkconsortium.org/specification/ualink-128g-data-link-and-physical-layers-1-0-specification/) | 1.0 | 同上；ESM 细节、降速规则和接口义务待正文核查 |
| S11 | [200G DL/PL 2.0 下载与评估协议](https://ualinkconsortium.org/specification/ualink-data-link-and-physical-layers-2-0-specification/) | 2.0 | 同上；2.0 中的 100G 模式要求与互操作组合待正文核查 |
| S12 | [UALink FAQ](https://ualinkconsortium.org/faq/) | 2026-12-01 查看 | 非会员开发、会员 IP 与测试权益说明；部分技术问答仍保留旧路线图，版本状态以 S01/S02 为准 |

## FPGA、控制器、验证生态

| ID | 来源与入口 | 本轮核查点 | 证据限制 |
|---|---|---|---|
| S13 | [Cadence Simulation VIP for UALink](https://www.cadence.com/en_US/home/tools/system-design-and-verification/verification-ip/simulation-vip/ua-link.html) | 公布 UALink 200G Rev1.0；100GPL/200GPL、x1/x2/x4；分层验证接口 | VIP 是验证模型，不是可综合控制器，不证明支持 2.0 |
| S14 | [Synopsys Verification IP for UALink](https://www.synopsys.com/verification/verification-ip/ualink.html) | 公布 UAL_200 1.0；100G/200G；UPLI、TL、DL、RS、PHY 的检查和故障注入 | 同上；报价、交付、2.0 覆盖未确认 |
| S15 | [AMD Versal Premium 产品页](https://www.amd.com/en/products/adaptive-socs-and-fpgas/versal/premium-series.html) | GTM 112G 类能力，器件间资源差异 | 家族最大值不代表具体封装、速率等级或板卡具备该能力 |
| S16 | [AMD Versal Premium Gen 2 产品页](https://www.amd.com/en/products/adaptive-socs-and-fpgas/versal/gen2/premium-series.html) | 128G 宣传值及脚注 5、7、8、9；CPM6 与 PL 直通限制 | 128G 需联系 AMD；CPM6 GT Direct 注明只到 32G NRZ（-3）/25G NRZ（-2）；不能推导支持 UALink128 |
| S17 | [AMD：106.25 Gb/s GTM 的激活 lane 与半密度模式](https://adaptivesupport.amd.com/s/article/Using-even-or-odd-active-lanes-when-DCMAC-line-rate-is-106-25-Gb-s?language=en_US) | 2023-07-18；超过 58 Gb/s PAM4 使用 half-density；320/512 位接口组合 | 需按目标器件和当前工具验证，不能以完整 quad 的通道数计算所有高速 lane |
| S18 | [Altera Agilex 7 产品页](https://www.altera.com/products/fpga/agilex-7) | I/M-Series 最高 116 Gb/s；F-Series 最高 58 Gb/s | 必须核对具体 tile、封装和速率等级 |
| S18a | [Agilex 7 异构收发器概述](https://docs.altera.com/r/docs/683458/current/agilex-7-fpgas-and-socs-device-overview/heterogeneous-3d-sip-transceivers-in-agilex-7-fpgas-and-socs) | 文档页面标注 2026-10-30；F-Tile 116G 通道与 PMA direct 能力 | PMA direct 的可配置速率、时钟与 FEC 接入需进一步核查 |
| S19 | [AMD PG369：MAC/PHY Independence](https://docs.amd.com/r/en-US/pg369-dcmac/MAC/PHY-Independence) | v3.2，2026-07-22；独立 MAC 与 PCS+FEC 模式 | 只证明存在接口切分，未证明 UALink 专用行为兼容 |
| S20 | [AMD PG369：Flex Interface Transmit Modes](https://docs.amd.com/r/en-US/pg369-dcmac/Flex-Interface-Transmit-Operating-Modes) | v3.2；FEC 接入与 transcoder bypass、scrambler/AM 控制 | 是否能实现 UALink 的码字边界与交织方式待验证 |
| S21 | [AMD PG369：Flex Interface Receive Modes](https://docs.amd.com/r/en-US/pg369-dcmac/Flex-Interface-Receive-Operating-Modes) | v3.2；接收 FEC 接入、transcoding/alignment bypass | 接收和发送必须成对验证，不能只证明 TX |
| S22 | [Netforward：UALink Switch/IP FPGA 原型](https://www.netforward-tech.com/xinwenzhongxin/23.html) | 2026-04-24；VU19P 直连，VU19P + VP1902 交换原型 | 厂商自述；搜索索引可读取文章，直接抓取超时；未归档。未明确公开实际串行速率与独立互操作结果 |
| S23 | [联盟：AI Infra Summit 演示预告](https://ualinkconsortium.org/blog/from-specification-to-silicon-see-ualink-in-action-at-ai-infra-summit-1558/) | 2026-08-31；Cadence 控制器及 Synopsys 200G/lane 电气演示 | 预告不是本项目实测，也不能将 PHY 演示等同完整 FPGA IP |
| S24 | [联盟：200G 1.0 技术概述](https://ualinkconsortium.org/blog/ualink-200g-1-0-specification-overview-802/) | 2025-05-15；Cadence 作者；加速器内存语义与主机本地连接边界 | 1.0 公开技术解读，不能替代 HIFM 的实际架构与最新版正文 |
| S25 | [Cadence：From Transactions to Flits](https://community.cadence.com/cadence_blogs_8/b/fv/posts/from-transactions-to-flits-an-engineer-s-guide-to-the-ualink-transaction-layer) | 2026-10-26；P1 于 2026-12-01 查看；事务/数据关联、分层信用和完成语义 | 厂商原始技术解读，非 Common 2.0 正文或项目实测 |
| S26 | [Cadence：UALink Under the Hood](https://community.cadence.com/cadence_blogs_8/b/fv/posts/ualink-under-the-hood-why-full-stack-verification-wins) | 2026-07-05；P1 于 2026-12-01 查看；UPLI/TL credit 与 DL 布局的验证边界 | 同上；未将此文中的字段/位序直接冻结为 RTL |

## 主机驱动与软件设计

| ID | 来源 | 本轮用途 | 限制 |
|---|---|---|---|
| S27 | [Linux Dynamic DMA mapping Guide](https://docs.kernel.org/core-api/dma-api-howto.html) | 2026-12-01 查看；DMA 地址、mapping/同步及缓冲生命周期的设计依据 | 不证明 HIFM 既有驱动已实现本项目接口 |
| S28 | [Linux kernel memory barriers](https://docs.kernel.org/core-api/wrappers/memory-barriers.html) | 2026-12-01 查看；设备访问与描述符/通知可见性边界 | 具体访问器与屏障在真实平台适配时验证 |

## 本地公开资料归档

模块/底板及厂商互连的补充来源见 [厂商接口调查 B01–B15](../docs/reviews/feasibility/VENDOR_INTERCONNECTS_2026-12-01.md)。另外归档了两份 OCP OAC 公开 PDF，见 [vendors 索引](vendors/README.md)；它们与下述五份联盟公开资料分别记录。

五份公开 PDF 保存在 [papers](papers/)，校验记录见 [download_manifest.json](papers/download_manifest.json)。该 manifest 的 SHA-256 仅用于固定本次下载版本，不是发布者签名。原文件保持不改写，版权归原发布者；UALink 规范正文、商业 IP 和 VIP 未下载。部分厂商公开网页另有 [HTML 归档索引](vendors/web/README.md)，其余网页仅保存来源链接与研究结论。

检索中出现过旧英文白皮书 `UALink-1.0-White_Paper_v3.pdf` 的索引，但直接访问为 404；已改用资源库当前链接 S08。未把失效链接作为唯一证据。
