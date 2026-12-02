# 已下载规范对现有设计的 fullreview

输入见input-manifest。© 2025-2026 ULTRA ACCELERATOR LINK CONSORTIUM, INC. ALL RIGHTS RESERVED. 规范仅在本地保存；以下为本项目评审结论，引用条款/页码，不复制规范报文表或全文。页码为PDF页序（从1开始）。

| ID / 级别 | 位置与证据 | 后果与建议 |
|---|---|---|
| NR-01 P1 | 系统§8/9、规范状态与OI门禁仍沿用“只有C03/没有正文”；本地已有Common2.0，200G DL/PL2.0只收申请确认 | 混用版本/把自身研究工作当外部阻塞。明确Common2.0上层研究基线，200G1.0的DL/PL只作历史研究，不声称与2.0配套；更新真实C01—18证据，门禁按具体工作包开放 |
| NR-02 P1 | 接口目录顶层handshake统称valid&&ready；app/UPLI模块未列转换规则。Common2.0 §2.6、§2.7.8、§4.1—4.3，pp43—45/71—73/101—104 | 若直接接线会使信用接口停顿/错拍。valid/ready仅为私有工程边界；标准UPLI无该ready握手，按port/channel、VC或pool信用发beat；连接握手和同步reset独立 |
| NR-03 P1 | TL§2/5、单资源ledger描述未明确UPLI与TL的两套账本及单位；Common2.0 §2.6、§5.8，pp43—45/133—135 | 可能跨层重复返还/将每事务信用当每beat。分开UPLI四通道beat信用与TL四类信用；TL数据信用为64B，BE另有受保护side storage；返回须保留VC/Pool身份；不能把C03当标准发送信用模块 |
| NR-04 P1 | app§10的先header再逐拍data示例是私有工程流，但未明确禁止直接映射。Common2.0 §2.7.8—10，pp71—73；§2.7.4，pp49—50 | 标准WRITE/Atomic必须先有完整数据/信用，Request与首个OrigData同周期、后续数据连续；Read响应存在Single-Beat交织模式，旧whole-response lock不能直接约束真实UPLI。增加适配/去交织和响应预留门禁 |
| NR-05 P1 | app工程字段address64/tag8/任意byte length与标准未列差异；Common2.0 §2.7.4/§2.8，pp49—50/74—83 | 直接截断/按工程length编码会错地址、标识和尾拍。登记标准ReqAddr57/ReqTag11/长度按DW、4B对齐与256B区域限制；必须验证/拆分并维护parent/child，不能当直接接线；私有ADD64不是标准原子opcode |
| NR-06 P1 | 光口/IF-LINK仍易把总端口带宽当native PHY；200G1.0 §6.3/§7.1，pp142—149/180—182；Common2.0 §1.3，pp24—25 | 4×25G NRZ或8×56G级PAM4不等于规范x1/x2/x4的106.25/212.5G串行模式。MRMAC帧/FCS通过不能代替DL CRC/replay/PCS对齐。TL64B、half32B、DL640B不能按10个TL直接拼接；DL/PL2.0仍未取得 |
| NR-07 P1 | BUFFER_AND_OPTICAL §3说每笔staged预取，§7及DDR§11说job只预取一次；ABI§3定义重复冻结块 | 读取次数、DDR带宽和预留生命周期相矛盾。采用已有ABI语义：每job ARM前完整预取/冻结一次，RUN各事务重复引用，引用未尽不释放；target READ则每笔执行 |
| NR-08 P2 | 管理/host设计只描述私有ABI，缺已下载Manageability/Chiplet的角色适用分配；Manageability1.0 §2（PDFpp17—22），Chiplet1.01 §4 | 会把私有CLI或“非芯粒目标”外推为全部标准管理/RAS满足。Node/Pod/Switch管理由对应软件/固件集成另行闭合，FPGA只提供硬件事实；本板非UCIe芯粒交付，不声明Chiplet符合，基础Core RAS不能据此删掉 |

## 其余维度复核

七模块及host均检查：本地buffer占用/释放、DDR真正完成/迟到返回路由、Unknown、target独立排空仍应保留；没有证据要求重写HIFM驱动/管理/DDR。C11/C12仅debug整帧CDC，不把其16槽当标准TL/replay容量。现有C04/C05/C06工程叶子无需冒充标准接口而改ABI。现有图册作为逻辑分解保留，未新增或改变架构连线；标准信号精确约束在新增接口合同中给出，图不作为标准端口表。生产STA和整系统CDC/RDC没有新签核证据。

NR-09 P1：现有buffer容量表未冻结标准payload/control保护策略；Common2.0 §3.1—3.1.1（PDFpp84—85）要求数据保护及不可纠正数据poison，控制路径亦需保护。单纯帧CRC/FCS不能检测所有片内驻留/搬运错误。接受在Core payload/replay/关联控制存储表增加保护、poison/隔离与注入验收门禁；C11/C12无ECC的debug RAM不自动升级为标准Core存储。本轮不假称所有RAM已增加保护，也不把全局软件恢复放进FPGA。
