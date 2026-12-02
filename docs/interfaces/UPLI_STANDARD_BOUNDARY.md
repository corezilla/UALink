# 标准UPLI与项目工程接口的边界

2026-12-02；C19规范fullreview修订。© 2025-2026 ULTRA ACCELERATOR LINK CONSORTIUM, INC. ALL RIGHTS RESERVED. 本文是本项目设计约束，不是规范复制件或符合性证明。规范原件/hash见[本地规范索引](../../references/specs/download_manifest.json)；引用页码为PDF页序，从1开始。

## 版本与角色

首期正式目标按用户选择固定为2.0，见[ADR-0004](../architecture/decisions/ADR_0004_PROTOCOL_BASELINE_2_0.md)。缺少DL/PL2.0正文的协议部分等待，不以200G1.0替代；以下1.0条款只保留历史比较/边界研究用途。

- 上层端口/事务/TL本轮以已下载Common2.0的相关条款建立研究和叶子实现依据；不直接宣布完整2.0 profile成立。
- 200G1.0包含DL/PL章节，可限定版本研究；200G DL/PL2.0、128G DL/PL1.0目前只收到官网申请确认。禁止把Common2.0与1.0 DL无差异审查地拼成“2.0完整Core”。
- 当前目标是FPGA端点开发，不是交换机或UCIe芯粒产品。Common2.0的Switch章节、Chiplet1.01的芯粒接口要求按角色分配；不能因此删掉端点自己的RAS/错误处理。

## 工程到标准适配的硬约束

| 对象 | 设计约束 | 正文依据 |
|---|---|---|
| 握手 | IF-APP等私有接口仍valid/ready；真实UPLI按已持有信用发beat，没有工程ready停顿合同；数据beat须四控制信号握手完成；信用按其发送方向握手完成后即可传递，不能等待双向beat资格 | Common2.0 §2.6/2.7.8/4.3，pp43—45/71/103—104 |
| 时钟/复位 | UPLI信号同域；UPLIReset_N两沿同步，复位终止该UPLI会话及信用。已接受HIFM DDR副作用/迟到返回仍由本地owner排空/隔离，不用UPLI reset假装取消 | §4.1/4.2，pp101—102；HIFM完成合同 |
| 标识与地址 | 项目tag8/addr64不是ReqTag11/ReqAddr57；端口、源/目的10bit身份、其他字段和tag命名空间须完整翻译，越界不得截断 | §2.7.4，pp49—50 |
| 长度/字节位置 | 标准Read的DW长度、4B对齐、不跨256B与64B自然字节lane不同于紧凑工程流；如私有addr60/len8，工程一拍8B，UPLI须两个自然位置数据beat。不能直接用ceil(length/64)作为标准beat数 | §2.8，pp74—83 |
| 拆分 | 工程Read/Write如需拆分/重组，发生在初始UPLI请求生成前，检查授权物理足迹，保留parent/child/错误身份；UPLI/TL内部不得擅自分解已成立的标准请求。Atomic语义未映射时拒绝，不拆成普通读写冒充 | §2.7.10/2.8，pp73—83 |
| 写/原子发射 | 在标准Request发出前取得所有所需Request及OrigData信用、数据已冻结；Request与第一数据beat同周期，余下beat在该port适用TDM周期连续（N1才是每物理周期）；私有COLLECT可以有停顿，标准发射不可照搬 | §2.6/2.7.8，pp44/71—72 |
| 读响应 | 必须区分Multi-Beat连续模式与Single-Beat可乱offset/有间隙/交织模式；按tag+offset完整接收与检查后再适配为私有整响应。私有whole-response锁不约束线上UPLI | §2.7.8/2.7.9，pp71—73 |
| 请求排序 | 按源/目的、VC和256B区域、所选严格排序/安全模式落实顺序；“最多128并发”不是允许任意改序。未实现模式不得宣称支持 | §2.7.9，pp72—73 |
| UPLI信用 | 四个通道分别计beat，按port、Pool/四个VC计账；Num编码加1；InitDone在最后初始返信用后至少下一周期，发送方连续观察大于1周期确认，此后忽略其变化直到reset | §2.6，pp43—44 |
| TL信用 | 与UPLI完全独立：Request CMD/Response CMD/Request Data/Response Data，含各Pool/VC；Data信用对应64B，BE另占受保护side storage。TL Data的Pool/VC继承对应命令，不能套UPLI逐beat任意选择规则 | §5.8，pp133—135 |
| TL格式 | 64B TL、32B half-flit；半flit类型、field footprint和后续数据/BE/消息顺序按codec规则。发送可不用压缩不等于无条件省略接收缓存/对端约束；相关能力继续逐条冻结 | §5.1/5.5/5.9，pp105—107/124—126/136起 |
| DL/PL | 1.0的640B DL有头、分段与CRC，不是10个64B TL直接拼接；1.0 PL为x1/x2/x4的106.25/212.5G串行模式。MA-X3 4×25G/8×56G级模式只是开发平台能力，不构成原生PHY证据 | 200G1.0 §6.3/7.1，pp142—149/180—182 |
| RAS | Core payload驻留/搬运须有parity/ECC等保护、不可纠正数据poison；控制/关联状态也要保护和隔离。MAC FCS、DL CRC、片内保护各有边界；不能等同 | Common2.0 §3.1/3.1.1，pp84—85 |

## 系统功能分配与未完成项

现有C01—18均保留原验证范围，不改私有ABI冒充标准。标准codec、完整UPLI连接/写突发准入/响应去交织、TL packing/信用与独立向量、payload/control保护、完整DL/训练和PHY仍须实现与验证。UPLI发送信用计数可按[单元合同](UPLI_TX_CREDIT_CONTRACT.md)单独实现/综合，不能代替上述整体功能。

Manageability1.0 §2.5（PDFp19）允许NMA内部与加速器的接口由实现定义；既有HIFM+私有CSR可作为这种内部访问基础，不要求重写驱动，但不自动满足NMA/Pod的外部标准接口/数据模型。Pod/Node管理由上层软件/固件集成；FPGA导出真实link、错误、资源/能力。Chiplet1.01 §4.11.2（PDFp43）明确协议RAS与芯粒附加RAS不是同一层，本板不声明Chiplet符合。Common2.0 §6.7（PDFp182）的INC支持组合、§8安全模式及§3 RAS均须按具体角色形成feature矩阵；不能以私有READ/WRITE/ADD64测试覆盖代替强制功能审查。

C21方向连接许可、准备保持、reset间隔及故障合同见[连接控制](UPLI_CONNECTION_CONTRACT.md)。§4.3细化§2.7.8的连接前提，信用方向不能与beat资格混为一谈。

Common2.0 §2.5 pp41—42的每port TDM周期约束、§2.7.7 pp69—70的OrigDataVC匹配及§2.8 pp80—82预定义Atomic单数据beat，落实在[C22发射合同](UPLI_WRITE_TX_CONTRACT.md)。本批仅N1/Port0，不宣称已实现多port发射或Atomic语义codec。
