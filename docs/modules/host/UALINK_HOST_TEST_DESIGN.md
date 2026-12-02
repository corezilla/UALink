# UALink 主机控制库、CLI 与测试编排设计

Document ID：UALINK_HOST_TEST_DESIGN；Version：0.1.0-draft.7；Status：Draft；日期：2026-12-02。参照HIFM软件模块“单元摘要—需求—操作面—边界—数据—流程—失败—性能—实现—验收”的十五章结构。ABI/算术/参数校验与离线命令叶子已实现，真实设备控制库/CLI/runner尚未实现；HIFM驱动/API只引用，不复制设计或新增替代实现。

## 1. 单元摘要：为什么存在

ualctl供人工调试，runner组织两端测试，libualtest保证共同的ABI、提交、等待、结果和错误流程。薄资源绑定调用HIFM现有接口，见 [HF-03/05](../../interfaces/hifm/HIFM_REFERENCE_INDEX.md)；不实现新BAR/mmap/ioctl或DMA引擎。

## 2. 需求、功能与验收条件

承接UR-02/04/07/12/13/15。必须能发现实际构建、准备/读回授权buffer、配置/提交有限测试、诊断/停止/取结果。软件mock只能证明软件合同；CLI→真实RTL与实板各自验收。

## 3. UI、CLI 或设备操作面

候选命令为info、status、resources、prepare、target-open、target-close、run、wait、result、abort、snapshot、errors、optical-status；target命令使用v0.4，不猜测enable语义。默认run同步；可选异步仅限有限板上任务、提交已确认且不依赖进程内主机DMA缓冲。新增光口控制字段未冻结前仅保留设计语义，不声称命令可运行；未实现返回NOT_SUPPORTED，不回退模型PASS。

## 4. 外部边界与依赖

[OmniGraffle画布05](../../architecture/UALink_System_Architecture_and_Flows.graffle)是软件架构。调用端只依赖libualtest；它使用HIFM既有设备打开/资源查询、read32/write32、DDR上下传、等待事件和完成查询。本文名称是测试调用语义，不是新的HIFM ABI符号；真实函数签名OI-04待绑定。

## 5. 内部结构与实现位置

拟实现 sw/lib/ 的控制流程、sw/platform/ 的既有API资源绑定、sw/cli/ 的参数/输出、sw/runner/ 的双端编排。路径是规划不是已存在实现。访问与恢复不在CLI和runner中各写一套；不新增驻留服务或隐式远程入口。

## 6. 数据模型、状态与 ownership

resource_binding保存设备标识、构建/ABI、CSR/DDR范围、静态子区和peer配置。test_session保存run_id、活动配置、提交确认、结果和必需缓冲引用。设备DDR地址、host指针和DMA地址严格区分。resource_binding来自HIFM交付/构建资源，不由软件任意改写设备物理映射。

## 7. 主流程与数据流

发现v0.4/能力→确认旧双端源排空和target CLOSED/LOCAL_IDLE、资源无引用→通过HIFM写初值并等可见→分别TARGET OPEN并检查生效→提交完整锁存配置→等待各job结果。正常停止先停双方新发起并保持target服务，等双方job在途完成，再TARGET CLOSE、LOCAL_IDLE及本区其他引用收束，最后管理读回/比较并发布工作流结论。必要的后续READ验证job须在target仍OPEN且前阶段完成有序之后执行，不能先关target再盲发READ。ACK本地job结果只释放结果槽，不等于归还target租用/DDR区。不要只依据CLI退出码推断数据完整，必须核对run_id、状态和验证模式。

## 8. 关键算法与业务规则

显式小端编码64 B描述符和解码128 B结果，不依赖C struct padding。相对地址换算先检查范围/加法溢出。模式与ADD64验证来自 [ABI](../../interfaces/SHELL_HW_SW_ABI.md)，runner先独立初始化目标；最终值另用有完成顺序的READ或目标管理读回。远端span只是配置，真正target权限由接收端执行。

## 9. 接口与机器契约

[ABI JSON](../../../sw/abi/shell_abi_v0_4.json)是唯一二进制布局源，ABI版本精确匹配。JSON报告候选字段：schema_version、build_ids、binding、run_id、operation、seed、issued/completed/unresolved、status、first_error、bytes、tick_hz、timing_valid、verification_mode、scope。报告schema尚未实现，不误称已有HIFM日志编号；只记录本测试事实。

## 10. 并发、失败与恢复

调用HIFM既有设备/资源同步：短锁覆盖状态检查、完整写入、命令提交/确认，长等待不持短锁。设备失联后结果UNKNOWN，不能自动重新提交WRITE/ADD64。进程退出也不能释放仍被实际搬运引用的host缓冲；映射生命周期由HIFM现有机制保证。无法quiesce保留资源并报告故障，不新增“close即取消”的假语义。

## 11. 安全、权限与可观测性

管理只允许分配资源内访问，活动DDR区拒绝改写；CLI检查不是硬件互斥证明。日志保留双方版本、端口/模块、模式、seed、配置、错误与未知结果。stdout供机器JSON，stderr供进度/错误；不把原始接收payload当期望。

## 12. 容量、性能与运行限制

硬件发生器承担持续压力，主机不逐事务驱动数据。轮询首版有界、遵循硬件超时；IRQ只唤醒，不等于测试通过。吞吐记录测量窗口、方向、有效字节和验证模式，主机准备/DDR服务吞吐与光口payload goodput分开报告。

## 13. 实现步骤与文件清单

U1先资源/ABI/只读和mock；U3接有限运行；U4接真实HIFM DDR服务；U2/U5增加光口状态与双板编排；U6压力和故障回归。HIFM驱动及其read/write实现不在本项目文件清单中。OI-04未关闭前不伪造其函数名。

## 14. 测试与验收

参数与退出码、ABI不匹配、部分写、BUSY/错误run_id、结果一致读取、超时/设备缺失/进程接管、活动buffer权限、双端启动差异、断链/重连、UNKNOWN不自动重试。见 [端到端计划](../../verification/SHELL_END_TO_END_TEST_PLAN.md)。当前新增软件测试均未运行。

## 15. 风险、未决问题与引用

OI-03光口控制语义、OI-04真实HIFM API/同步与完成、OI-05资源范围仍阻塞真实设备绑定。文档补齐不证明驱动、CLI或板上通过。继承的HIFM行为全部以原设计/交付为准，若接口不足先记录独立变更需求，不在薄绑定层重建底层机制。


本地job PASS不自动转为工作流data_integrity=PASS；报告区分job_status、verification_mode、workflow_status和实际verified_bytes。WRITE completion-only阶段不得声称已校验字节；读回失败/不支持/缺失即不能发布完整数据PASS。verify=0仅发布completion/measurement结果。

提交元组中的REMOTE_SPAN/PEER_HANDLE/DRAIN_TIMEOUT_US与描述符同一次冻结；短锁要覆盖配置写/提交/owner确认，pending期间不能被其他控制命令覆盖。确认超时后先查序号/状态，不盲重试有副作用命令。快照报告不得把不同域样本用单个tick解释为同时刻或误码率。

若用Core READ job进行后续验证：先把WRITE阶段结果完整归档，再ACK_RESULT释放本地job槽；保持对端target OPEN及DDR租用不变，再提交READ verify job。ACK_RESULT不归还DDR区/target授权。待所有必需阶段结束再CLOSE/收束/读回或交回资源，防止RESULT_HELD阻塞后续验证。


编码补充：库按ABI§10解释首错窗口、mismatch_count事务单位、错误码和状态优先级；软件超时缺硬件结果时记录UNKNOWN及诊断，不能合成硬件结果。ACK后仍隔离/旧引用时新SUBMIT会RESOURCE拒绝，不自动reset重试。ABI/模式/算术叶子可先实现，真实设备CLI及报告schema待实际HIFM绑定冻结。

## C13参数校验与离线命令增量（2026-12-02）

新增`sw/lib/ualtest/job_validation.py`，调用现有codec与算术叶子，校验有限READ/WRITE/ADD64参数和调用者显式提供的构建/静态资源范围。`python -m ualtest validate-job`仅校验JSON文件，输出scope=offline_parameter_validation、device_access=false及status=VALID；不生成设备job结果，不做HIFM调用。输入/退出码与示例见[离线合同](../../interfaces/OFFLINE_JOB_VALIDATION.md)。该输出不是§9的设备测试报告schema，也不关闭B05/B06。

## C14离线结果语义检查增量（2026-12-02）

新增`result_validation.inspect_result`及`python -m ualtest inspect-result`，对归档的128B结果与描述符/参数事实检查run_id、实际请求/完成/未知计数、验证字节、首错窗口与模计时；原始reported_job_status独立保留。输出只是offline_result_record_check，workflow_data_integrity始终NOT_ESTABLISHED。合同见[离线结果检查](../../interfaces/OFFLINE_RESULT_VALIDATION.md)。不是设备结果一致读取或双端runner。

## C17/C18 HIFM调试访问薄绑定（2026-12-02）

`hifm_binding.py`消费实际HIFM Mmio、fc4_bar_window与bounded_dma，完整接口/租约/身份/超时/可见性边界引用[薄绑定合同](../../interfaces/HIFM_DEBUG_THIN_BINDING.md)。没有新的BAR、驱动或DMA实现；当前仅提供实际既有服务之上的访问叶子，未接完整任务控制/资源分配或实卡CLI。真实窗口RTL和普通文件传输结果分列，见[实施报告](../../../reports/implementation/C17_C18_HIFM_THIN_BINDING_2026-12-02.md)。

## C19规范正文复核修订（2026-12-02）

Manageability1.0 §2.5（PDFp19）不规定NMA到加速器的内部接口，因此HIFM服务/私有CSR可作为基础，不要求新驱动；标准NMA/Pod外部接口与功能需由相应软件/固件另行集成，当前ualtest不宣称替代这些管理代理。固件/上层负责通用恢复，保留FPGA硬件事实和本地隔离。Core、光口工程调试和标准对端符合性的报告必须分开，MRMAC环回不能让runner输出native UALink通过。 完整条款及边界引用[标准UPLI/工程适配合同](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，发现与建议复核见[本轮评审](../../reviews/normative-design-20261202/01-findings.md)。
