# 各厂商 UALink 板内、板间与设备间连接调查

核查日期：2026-12-01（Asia/Hong_Kong）。本报告使用第一方网页、公开规范和厂商演讲，区分链路协议、模块连接器与外部端口；没有把通用高速连接器、PCIe fabric 或 Ethernet 演示当成原生 UALink 互操作证明。

## 结论与此前判断的修正

**已有面向 UALink 的模块到底板标准化路径：OCP Open Adapter Card（OAC）。**此前仅查 UALink 联盟规范列表而回答“没有找到配套接口标准”，检索范围不足。OAC 由 AMD、Dell、Intel、NVIDIA、Qualcomm 等参与，官网列出 2026-10-08 的 v0.90，并注明相关 Final Spec Agreement 尚未签署。因此应称为公开的评审中接口规范，不称为已经全面完成的量产互插生态。[B01]

实际厂商连接覆盖三个层级，但不是一个连接器贯穿全部层级：

| 层级 | 本次找到的具体路径 | 当前证据边界 |
|---|---|---|
| 板内 | 芯片 SerDes 经 PCB 通道，或 near-chip/co-packaged copper 引出；AMD 还公开了 GPU–NIC 的 UALink 路径 | PHY/系统实现证据与接口能力公开；不据此认定已经公开特定 PCB 的完整布线和球位 |
| 板间/模块到底板 | OAC 的高密度背板式连接器；有源/线缆背板；原型板之间也使用 DAC | 有具体规范和料号，但协议、阻抗、lane 分配仍须匹配；部分 200G 类连接器信息待定 |
| 设备之间 | OSFP 等可插拔接口、DAC/AEC，及更长距离的光连接方案 | 厂商已有端口/PHY/线缆证据；应分别确认原生 UALink、UALoE 和普通 Ethernet |

这里将“板内”限定为同一 PCB 上的芯片连接；用户关心的“加速模块插到底板”另外明确列出，避免把它误答成几根 PCB 走线。设备内部的独立模块、NIC 板、交换板之间也属于需要连接器定义的范围。

## 1. 厂商逐项对照

`未披露` 表示本轮公开材料不足，不表示厂商没有实现；`方案` 和 `路线图` 不等于量产交付。

| 厂商/对象 | 板内 | 板间/模块到底板 | 设备之间 | 证据性质与限制 |
|---|---|---|---|---|
| **AMD / Helios / Pensando** | AMD 明确 GPU 与 NIC 使用 UALink；未公开足以逐根核对的内部 pinout | Helios 采用定制 NIC 板和模块化托盘；本轮未核实其 GPU–NIC 连接器 P/N，不能由照片直接认定 OAC 或 OAM | Helios 明确使用 **UALink over Ethernet（UALoE）** 扩展 scale-up；Vulcano 标准卡另有明确 OSFP Ethernet 端口 | 官方系统描述和产品手册；原生 UALink 与 Ethernet 隧道必须区分。[B03-B05] |
| **UnifabriX** | 演讲描述 FPU 与内存交换架构，公开材料未给板内球位/布线 | Mem-oF 提供 x8/x16 adapter 和 MCIO 等选择；不能把整个产品系列的接口选项视为每个 UALink SKU 都具备 | 官网列出 OSFP、OSFP-XD、QSFP-DD；联盟托管演讲另展示 UALink Fabric NIC / Memory Switch / Active Cable 方案 | 有产品/架构图和接口选项；缺少逐 SKU 原生协议、速率及互操作配对表。[B06、既有 S06 p.24-25] |
| **Cadence** | 宣布 UALink 控制器+PHY 在 3nm 硅上运行，支持 106.25/212.5G | 联盟演示包含控制器；本轮没有取得连接器/板卡 pinout | 本轮核实的文章未给完整外部端口规格 | 是硅实现与协议能力证据，文章配图为均衡状态和事务日志，不是可辨识板内拓扑的照片。[B07] |
| **Synopsys** | 224G PHY 明确覆盖 chip-to-chip、chip-to-module 和 long-reach 通道 | 官方互操作文章涵盖 PCB、连接器、背板，以及 NPC/CPC 高密度连接 | 公开 OSFP、1–2m DAC 和 224G PHY 演示，支持 UALink200 设计 | PHY 通道/互操作证据不等于所有 UALink 协议层及任意对端已互通。[B08-B09] |
| **Netforward / 楠菲微** | 原型文中未披露单板内具体芯片间连接 | 两块 VU19P 板用 DAC 直连；另以 VP1902 板作交换原型，与端点板通过 DAC 组网 | 同上可见板外 DAC 链路，但插座系列和实际线速未明确披露 | 直接证明板外连线方式和原型功能；不能猜测为特定 OSFP 型号或满速 200G。[既有 S22] |
| **Credo / Blue Heron** | 224G SerDes retimer 放在链路中；支持 GPU/交换芯片位置灵活安排 | 明确针对 PCB backplane 与 cable backplane 延长通道 | 产品列出 Backplane / DAC / Optics / AEC | 互连器件产品，不是原生 UALink 端点或统一模块插口；具体型号 CRT90321-B0。[B10] |
| **Marvell** | 公开 CPC 路线：从封装附近进入铜缆，减少板上长走线损耗 | 柜内采用铜互连，CPC 是其封装选项之一 | 更远距离走光互连；页面将原生 UALink switch 列为开发中、1H27 | 同一页面还包含 Ethernet Teralynx T100；不能把它当作当前已交付的原生 UALink switch。[B11] |
| **Astera Labs** | Scorpio、retimer 与模块化平台生态；本轮未取得原生 UALink 板内布线 | 明确讨论 OAC 垂直卡＋背板结构，配合连接器厂商；Orion 另有 compute/link/fabric board 参考设计 | 当前 Orion 公告的 fabric 为 PCIe；UALink 是扩展路线图 | 不把现有 Scorpio/Orion PCIe 系统冒充已部署 UALink 系统。[B12-B13] |

## 2. OAC：模块到底板已找到什么

OAC 是**协议无关的适配器平台规范**，不要求所有插卡运行同一种链路协议。它同时解决机械/供电接口，并通过接口描述与管理流程表达协议、lane 和连接器要求。[B02]

Amphenol 2026-11-04 的第一方说明明确将 OAC 与 UALink 联系起来，并列出 ZettaMAX 连接器组合：[B14]

| 位置 | 插卡侧：Right-Angle Female | 底板侧：Vertical Header |
|---|---|---|
| CONN0 | 10202263-101LF | 10202259-101LF |
| CONN1–CONN6 | 10194720-101LF | 10194750-101LF |

**不要把这些现有料号直接下成 UALink200 的 BOM。**同一厂商说明将 85Ω 配置推荐给 PCIe Gen7，并指出面向 200G 类接口的 92Ω 版本料号/供应状态仍待确定。OAC 不是 SXM 兼容标准，支持多种协议也不意味着 UALink 与 NVLink 可以互相对话。[B14]

以下为 OAC 规范 p.37 的原始图局部，不是本项目自行设计的插口，也不是实物照片：

![OAC 供电与 CONN0-6 排列](../../../references/vendors/figures/OAC_connector_ordering.png)

关于“会不会插上却不能用”：OAC 定义 **CID（Connector Interface Definitions）** 等管理描述来声明连接器阻抗、协议/lane、供电与配置需求，并在主供电前进行兼容性检查。它提供识别和拒绝不兼容配置的机制，不保证任意两家 OAC 卡/底板天然兼容。v0.9.0 的部分通道损耗定义仍是 TBD。[B02 p.99、114、130、141-143]

工程含义：应寻找目标底板接受的 **OAC revision + CID/slot configuration + UALink profile**，而不是只验证连接器外形是否能插入。

## 3. AMD 的 OSFP 端口应如何解释

Vulcano 800 产品手册 p.2-3 给出标准 PCIe HHHL / OCP TSFF 卡：主机侧 PCIe，对外 **1×OSFP-800**；Helios 的 6-NIC / 4-NIC 定制板分别列出 **3×1.6T OSFP / 2×1.6T OSFP**。表中这些是 Ethernet 接口。手册注明产品图片仅作示意，不能仅凭图反推未公布的内部连接器。[B05]

因此，一张卡上看到 OSFP，不足以判断那是 UALink：必须继续查看它承载的是 Ethernet scale-out、UALoE，还是原生 UALink。AMD 的系统说明给出的 GPU–NIC UALink 与 GPU 扩展的 UALoE 是两种需要分别记录的路径。[B03-B04]

## 4. 对本项目的影响

1. **新增 OAC 路线评估**：若未来需要模块到底板互插，先评估 OAC 的空间、供电、管理成本与目标平台支持情况；不因发现规范就直接选定这个较大形态。
2. **独立保留端点链路验证**：FPGA 原生 UALink 的 100G 模式、PCS/FEC 和对端 profile 仍要验证；OAC 的存在不解决这些协议问题。
3. **分开定义两类交付**：标准 PCIe CEM 卡＋外部端口，与 OAC 模块＋底板，是不同机械平台。此前“顶部自定义接口即可兼容生态”的理解应撤回。
4. **在实际接线表里落实每一段**：芯片端口 → PCB → 连接器及 P/N → 线缆/底板 → 对端端口；逐段写清协议、速率、lane 映射、阻抗、供电/管理版本与证据。

本轮未找到可证明所有厂商共享固定 UALink 模块 pinout 的证据。OAC 是具体且重要的标准化路径，仍须核对版本和 profile；OAM/UBB 也不能仅凭物理连接器相同就认定 UALink 兼容。

## 5. 来源与访问记录

| 编号 | 第一方来源 | 用途/限制 |
|---|---|---|
| B01 | [OCP Open Adapter Card 项目](https://www.opencompute.org/projects/semi-private-workstreams/open-adapter-card/) | 参与方、公开版本、FSA 状态；2026-12-01 查看 |
| B02 | [OAC v0.9.0 原文](https://drive.google.com/file/d/1chi06JUAnNSKKA3IrpxXTLbJ5VNeYN9Y/view) | 由 B01 链接发现，152 页，封面/页脚为 2026-10；[本地副本](../../../references/vendors/OCP_OAC_Base_Specification_v0.9.0_2026-10.pdf) |
| B02a | [OCP APAC 2026 OAC 演讲](https://drive.google.com/file/d/1G61FpPuS0oiSQe2RK6AhN68GMqQtt3eu/view) | 由 B01 链接发现，10 页；p.6-7 为模块与系统 CAD 示例，非实物照片；[本地副本](../../../references/vendors/OCP_APAC_2026_Open_Adapter_Card.pdf) |
| B03 | [AMD：Open Standards for AI Scale](https://www.amd.com/en/blogs/2025/how-amd-and-ocp-are-shaping-the-next-era-of-ai.html) | GPU–NIC UALink 与 UALoE 的官方区分 |
| B04 | [AMD Helios 当前产品页](https://www.amd.com/en/products/rackscale-solutions/helios.html) | scale-up cartridges 的 UALoE、参考设计定位；不提供已核实的内部连接器 P/N |
| B05 | [AMD Vulcano 800 产品手册](https://www.amd.com/content/dam/amd/en/documents/pensando-business-docs/product-brief/product-brief-amd-pensando-vulcano-800-ai-nic.pdf) | web 工具可读取，5 页；本地下载失败，未归档；不伪称看到了本地完整副本 |
| B06 | [UnifabriX Connectivity](https://www.unifabrix.com/connectivity) | 产品系列的接口选项，非所有 UALink SKU 的逐项交付保证 |
| B07 | [Cadence：3nm UALink 控制器与 PHY](https://community.cadence.com/cadence_blogs_8/b/data-center/posts/industry-first-ualink-200g-controller-and-phy-running-in-3nm) | 2026-04-13；硅与协议实现声明，未披露可核实的整板 pinout |
| B08 | [Synopsys：224G Ethernet PHY](https://www.synopsys.com/designware-ip/interface-ip/ethernet/224g-ethernet-phy-ip.html) | 明确支持 UALink200 与 C2C/C2M/backplane 通道 |
| B09 | [Synopsys：224G SerDes 互操作](https://www.synopsys.com/articles/224g-serdes-interoperability-ai-hpc.html) | OSFP、DAC、NPC/CPC 等电气互操作；不是完整 UALink 认证 |
| B10 | [Credo Blue Heron](https://credosemi.com/products/retimers-macsec/blue-heron/) | PCB/线缆背板、224G retimer；[UALink 支持公告](https://investors.credosemi.com/news-events/news/news-details/2026/Credo-Introduces-Industrys-First-224G-Multiprotocol-AI-Scale-Up-Retimer-Supporting-UALink-ESUN-and-Ethernet/default.aspx) |
| B11 | [Marvell Scale-up](https://www.marvell.com/ai-data-center/scale-up.html) | CPC/铜/光路线及 UALink switch 的开发状态；网页随产品路线图变化 |
| B12 | [Astera：模块化与 OAC](https://www.asteralabs.com/resources/blog/accelerating-ai-design-and-deployment-modularity-is-how-inference-capacity-gets-built/) | OAC 平台形态，非原生 UALink 量产认证 |
| B13 | [Astera Orion 公告](https://www.asteralabs.com/news/astera-labs-unveils-orion-a-compute-agnostic-rack-scale-architecture-for-token-efficient-ai-factories/) | 当前参考 fabric 与未来 UALink 区分 |
| B14 | [Amphenol：OAC ZettaMAX 连接器](https://www.amphenol-cs.com/connect/zettamax-support-ocp-open-adapter-card-architectures.html) | 2026-11-04；具体料号、85Ω/92Ω 和待定项 |
| B15 | [Astera 2025 OCP 生态公告](https://ir.asteralabs.com/node/8431/pdf) | p.2 的 Molex UALink200 合作与 TE 有源背板；不同合作段落不可合并为某个已验证 UALink 产品 |

Netforward 来源继续使用 [S22](../../../references/SOURCES.md)：原文可由搜索索引读取，直接 web 抓取曾超时；此前 curl 可读取 HTML，但本报告不根据其照片猜测插座型号。所有未披露项保持未确认，不以“采用相同 SerDes”推导协议或模块互插兼容。
