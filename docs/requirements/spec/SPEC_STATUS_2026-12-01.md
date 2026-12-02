# UALink 规范与公开资料状态

核查更新：2026-12-02。文件名保留原建立日期。来源/hash及当前获取状态见[下载清单](../../../references/specs/download_manifest.json)；已取得200G1.0、Common2.0、Chiplet1.01和Manageability1.0正文，并按相关条款执行C19设计复核，尚非全条款符合性签核。

## 当前公开版本

| 文档 | 官网当前版本 | 与 FPGA IP 的关系 |
|---|---|---|
| UALink Common | 2.0 | 上层协议与通用要求；首版需求基线应研究此文档 |
| UALink 200G Data Link and Physical Layers | 2.0 | Ethernet PHY 路线的 DL/PL；与 Common 配套研究 |
| UALink 128G Data Link and Physical Layers | 1.0 | 独立物理/链路方案，不能理解为 200G 路线任意降到 128G |
| UALink Manageability | 1.0 | 管理与控制面，需明确哪些要求由 FPGA、固件或外部管理系统承担 |
| UALink Chiplet | 1.01 | 芯粒集成；普通板级 FPGA 原型不据此假定已有可用外置 PHY 芯片 |
| UALink 200G 综合规范 | 1.0 | 历史基线与现有公开 VIP 的重要参考；不能替代 2.0 差异审查 |

依据：[官方规范目录](https://ualinkconsortium.org/specification/)（S01）。2026-04-07 公告使用 Chiplet **1.0** 名称，而当前目录写 **1.01**；本项目保留这个差异，取得正文后核对标题、修订表及勘误，不自行解释为 1.0 与 1.01 完全相同（S02）。

3.0 在联盟 2026-03 路线图中面向 2027 年。本轮未找到官网将其列为可下载已发布规范，因此不以 3.0 为当前实施基线（S03）。

## 会改变 FPGA 实现判断的公开信息

### 100G/lane 与 200G/lane

200G 规范族的公开英文白皮书 p.5 同时描述单 lane 106.25G 和 212.5G 串行模式，对应 100G 和 200G 档，lane 聚合为 x1/x2/x4（S08）；Cadence 和 Synopsys 的 1.0 VIP 页面均列出 100G 模式（S13/S14）。因此“FPGA 没有 212.5G SerDes”不能直接推出所有 UALink 实现都不可行。

这里的 100G 模式是否完整保留于 200G DL/PL 2.0、哪些模式必须支持、端点与交换机可协商哪些组合，仍须核对 S11 正文。不能用 1.0 白皮书替 2.0 作符合性保证。

### 2.0 不只是重新排版

2026 技术演讲 p.4 说明 Common 与 DL/PL 拆分并增加 INC；p.39 列出勘误、DL Down Delay、Link Resiliency、Link Folding 和说明性附录。p.41 将 Link Resiliency 标为可选；p.44 将 Link Folding 标为可选，要求 Resiliency，且仅限 200G serial（S04）。

工程含义：协议状态机、错误路径和测试基线需要差异表；不能沿用 1.0 RTL/VIP 后直接宣称 2.0 支持。首版是否不实现 INC、UALinkSec 等功能，必须先确认目标 profile 的强制/可选义务，当前不作合规裁剪决定。

### 128G 采用另一套物理层路线

联盟托管的 UnifabriX 演讲 p.3 将 128G DL/PL 1.0 描述为基于 PCIe 6.4 Extended Speed Mode（ESM）的方案（S06）。这不代表可通过现成 PCIe TLP 或普通硬核 AXI 用户接口直接发送 UALink。支持 PCIe Gen6、具有某个 PAM4 标称速率，与开放 UALink 所需物理层接口，是不同的器件条件。

## 正文获取与研究边界

Common、128G DL/PL、200G DL/PL 下载页包含评估协议、姓名/组织/邮件字段及接受协议选项（S09-S11）。用户明确确认后已提交五个表单并接受评估下载协议；Common2.0、Chiplet1.01、Manageability1.0正文已保存，另有此前官方直接下载200G1.0。128G DL/PL1.0及200G DL/PL2.0仅收到申请确认，尚无PDF。

公开 FAQ 欢迎非会员下载并开发，同时说明会员的 IP 和测试权益（S12）；下载页进一步说明评估许可本身不授予会员同等的实施/IP 权益（S09）。研究获取条件、制造/销售所需权利和第三方 IP 授权应分别核对；本记录不作法律结论，也不把会员身份假定为阅读所有公开资料的前置条件。

正式条款追踪的下一步：取得适用版本后记录文档标识、日期、hash、勘误；将每个 `REQ-xxxx` 关联到 **具体版本 + 条款 + 角色 + 模式 + 验证项**。本轮已有[C19标准边界与条款映射](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，包括UPLI/两级信用、字节lane、发射/返回、角色与RAS；完整mandatory矩阵、codec及独立标准向量仍需逐包闭合，不再笼统等待厂家提供规范。

## C19研究/实现选择

Common2.0相关UPLI/TL条款可用于独立叶子实现；200G1.0的DL/PL章节只作版本限定研究，不与Common2.0未经审查拼为2.0完整Core。下一批开放UPLI单port单通道发送信用计账/初始化叶子；连接FSM、完整收发适配、TL codec、Core数据/控制保护及原生PHY仍单独验证。详见[规范fullreview](../../reviews/normative-design-20261202/01-findings.md)。
