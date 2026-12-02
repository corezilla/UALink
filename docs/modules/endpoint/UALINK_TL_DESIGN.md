<!-- STD_DOCUMENT_COVER_BEGIN -->
# UALink TL 收发与信用设计

日期：2026-12-01。状态：Draft / 设计补齐，未实现或签核。沿用 HIFM FPGA 模块设计的十二章结构，按本项目范围裁剪；未声明 STD 全项合规或独立批准。

| 文档字段 | 值 |
|---|---|
| Document ID | UALINK_TL_DESIGN |
| Document Version | 0.1.0-draft.5 |
| Status | Draft |
| Project / Authority | ualink / ualink |
| Document Owner | UALink 项目设计维护者 |
| Authors | corezilla, OpenAI Codex |
| Created / Last Modified | 2026-12-01 / 2026-12-02 |
| Template ID / Version | design.fpga.module / 0.1.0 |
| Template Conformance | tailored |
| Tailoring Reference | UALINK_DOCUMENT_TAILORING |
| Design Level / Parent | module / UALINK_SYSTEM_DESIGN |
| Canonical Path | docs/modules/endpoint/UALINK_TL_DESIGN.md |
| STD / Template checks | 未作完整合规批准；本轮结构与一致性检查见评审记录 |
<!-- STD_DOCUMENT_COVER_END -->

父设计：[总体设计](../../architecture/UALINK_SYSTEM_DESIGN.md)。公共约束：[工程接口](../../interfaces/P1_INTERNAL_INTERFACES.md)、[buffer/光口](../../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)、[时序合同](../../interfaces/INTERFACE_TIMING_CONTRACT.md)。架构/流程只使用 [OmniGraffle 原图](../../architecture/UALink_System_Architecture_and_Flows.graffle)，不以本文表格替代标准报文位图。

## 1. 模块功能和边界

承接 UR-03/05/08。输入工程语义事务/数据，输出正式编码 TL 内容并接收对端内容；维护各 class/VC/pool 的真实接收资源。正式 VC/pool、opcode、打包/排序条款未冻结，线上 codec 是 OPEN，而工程资源分配原则已确定。


## 2. 内部结构与选定实现

![新增模块内部结构](../../assets/12_TL.png)

图 M-12：[OmniGraffle 可编辑源](../../architecture/UALink_System_Architecture_and_Flows.graffle)，画布 12；琥珀框仅表示引用依赖，不重写其内部设计。

拆为关联/排序、各类接收存储、credit ledger、TX 仲裁与 codec。请求命令/请求数据/响应命令/响应数据独立记账；元数据和 payload 可分离到达，但完整验证后才向应用交付。credit ledger 唯一控制授信，不能用一根 app_ready 冒充信用。图册 01/04 的 TL 为本模块。


## 3. 全部端口定义

| 端口组 | 方向 / 域 / 记录 | 合同 |
|---|---|---|
| app_tx_req/data | I / core / IF-APP 记录 | 真实握手接管；保持字段 |
| app_rx_req/response | O / core / IF-APP 记录 | 完整关联再交付；释放信用看实际存储释放 |
| dl_tx_content | O / core / IF-LINK 编码段 | 先获得下层容量，codec/段边界由 profile 冻结 |
| dl_rx_content | I / core / IF-LINK 编码段 | 只接收 DL 认定可上交的可靠有序内容 |
| credit_control | 双向 / core / 标准字段待冻结 | 初始化、更新和通道规则按正式条款 |
| fault/events | O / core / 逻辑事件 | 非法关联/信用越界等形成首错 |


## 4. 数据格式与存储结构

各类存储分别列 depth、元数据宽度、数据 beat、BE 和关联状态。候选 P1 请求/响应命令各128×32 B、数据各512×64 B仅是局部估算；VC 隔离、额外 metadata 与取整未完成。credit_capacity 必须对应已实现池，不能把 DDR 区大小相加。64 B TL 与 640 B DL 不能直接按十个拼接，线上 packing 待冻结。


## 5. 内部状态与寄存器

每接收池唯一ledger保存free_unpromised、granted_unspent、local_reserved、occupied与初始化完成；capacity为四项之和。授信提交前即free→granted，收到数据时granted→occupied，不再扣一次本地资源；只有实际释放/可靠复制后occupied→free。未到达的远端授信不能借给本地客户端。发送端远端信用另列，不计入本地池；同拍事件合并，越界立即阻止正常授信。确切标准编码仍待规范。


## 6. 控制状态机与逐拍动作

内部 PREINIT→INIT_WAIT→ACTIVE→DRAIN/FAULT 是项目管理状态，非标准 FSM。TX 在完整数据与必要控制资源具备后排队；RX 解析头→关联 payload→完整性/长度/操作合法性→应用交付。ACK/credit 发出时机严格由其独立条款决定，不因应用暂时空闲直接返还全部信用。


## 7. 数据通路、算术与流水级

将元数据捕获、表项查找、候选仲裁、codec 输出分级。优先选择/比较与全局 enable 不穿多层反馈。流水深度和仲裁 II 待 codec/profile 冻结后确定；接口描述阶段不编造每拍十 flit。同步 BRAM 读要预取/保持队首，不能沿用异步读表达式假装时序不变。


## 8. 并发、反压与冲突裁决

接收池不允许被某类数据耗尽后阻塞所有响应/控制。正式 VC/pool 的无死锁分配必须按目标条款复核；开发仲裁策略不能替代标准证明。任何新增寄存层延长反应时间时，重新计算已授信在途与尾流。DL 重发不二次消耗同一 TL 接收资源。


## 9. enable、初始化、停止及错误

disable 后停止新事务，继续已有授信下的合法接收及收束。信用初始化未完不能 ACTIVE。link-down 对 TL 在途和应用 UNKNOWN 分开处理，不把信用计数清零当作远端取消。恢复须与 DL/对端约定旧业务隔离。


## 10. 代表事务的周期展开

RX 示意：n DL 完整上交可靠内容；n+1 局部捕获头/关联信息；数据未齐则等待，不访问 DDR；最后一 beat 收齐并合法后下一交付级请求 app_ready。应用阻塞 k 拍则 payload、tag 和池占用保留 k 拍。释放事件发生后才进入 credit-return 待发。各 n+级为工程逻辑分段，最终 codec 延迟仍待冻结。


## 11. 局部资源与吞吐推导

每池预算按最大已授信内容、消费者暂停和带宽延迟积计算，隔离池不能用总空闲量替代。计数宽度至少 ceil(log2(capacity+1))，同拍 +alloc/-release 不按代码顺序丢事件。实际 flit 开销、VC 数与字段宽度未齐，不给总 BRAM 或线速保证。


## 12. 可编码性复核与交付

拟编码 ualink_tl_credit、ualink_tl_rx_assoc、ualink_tl_tx_sched、ualink_tl_codec。U3 工程资源断言可先实现；正式 codec/VC/顺序为 OI-01/02 阻塞。验收四类耗尽、跨类同时活动、重复/错误关联、credit 同拍返回、长背压及黄金位向量；现有 Python 单 pool 模型不能关闭这些项。


例：capacity=4，授出4个后free=0/granted=4，禁止本地再分配；接收2个后granted=2/occupied=2；释放1个后free=1/granted=2/occupied=1，是否重新授出该1个由标准规则决定。链路未完成恢复时不能把未归还授信凭空清回free。FRV-07验证同拍发授信/到达/释放及无重复归还。

同拍准入采用保守旧值边界：grant_new+reserve_local<=old_free；arrival<=old_granted；commit_local+cancel_local<=old_local_reserved；release<=old_occupied。所有事件统一计算新账本，不由多个always块分别覆盖计数。新返容量默认下一拍可用；以后若做同拍旁路，须另证唯一授权，不能让授信和本地预留各自看到同一份空闲。

C03资源账本叶子已编码，冻结端口/原子事件/同步reset与故障语义见 [RTL说明](../../../rtl/endpoint/README.md)，局部验证见 [首批报告](../../../reports/implementation/C01_C03_FIRST_CODE_2026-12-01.md)。这不是完整ualink_tl_credit标准信用模块；其余TL对象仍未实现。

## C19规范正文复核修订（2026-12-02）

UPLI四通道信用与TL Request CMD/Response CMD/Request Data/Response Data信用是两套独立环路，后者Data信用对应64B，BE需另有受保护side storage；TL数据信用继承命令的VC/Pool。C03只实现本地接收资源账本，不能代替标准发送信用/初始化或TL Flow Control编码。标准TL的64B/32B半flit、field footprint、message与数据/BE序列和缓存配置按具体条款冻结。下一批仅开放单port单通道UPLI发送信用计账，合同另列，不冒充完整ualink_tl_credit。 完整条款及边界引用[标准UPLI/工程适配合同](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，发现与建议复核见[本轮评审](../../reviews/normative-design-20261202/01-findings.md)。

C20只实现[UPLI发送信用叶子](../../interfaces/UPLI_TX_CREDIT_CONTRACT.md)，由集成侧按通道/port分别实例化；[实现与验证报告](../../../reports/implementation/C20_UPLI_TX_CREDIT_2026-12-02.md)。不改变图M-12逻辑连接，不把该单元当TL线上信用或已完成的连接FSM/生产RAS。
