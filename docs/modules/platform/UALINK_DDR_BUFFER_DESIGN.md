<!-- STD_DOCUMENT_COVER_BEGIN -->
# UALink DDR buffer 与 HIFM 存储适配设计

日期：2026-12-01。状态：Draft / 规划叶子已实现，完整适配未实现或签核。沿用 HIFM FPGA 模块设计的十二章结构，按本项目范围裁剪；未声明 STD 全项合规或独立批准。

| 文档字段 | 值 |
|---|---|
| Document ID | UALINK_DDR_BUFFER_DESIGN |
| Document Version | 0.1.0-draft.10 |
| Status | Draft |
| Project / Authority | ualink / ualink |
| Document Owner | UALink 项目设计维护者 |
| Authors | corezilla, OpenAI Codex |
| Created / Last Modified | 2026-12-01 / 2026-12-02 |
| Template ID / Version | design.fpga.module / 0.1.0 |
| Template Conformance | tailored |
| Tailoring Reference | UALINK_DOCUMENT_TAILORING |
| Design Level / Parent | module / UALINK_SYSTEM_DESIGN |
| Canonical Path | docs/modules/platform/UALINK_DDR_BUFFER_DESIGN.md |
| STD / Template checks | 未作完整合规批准；本轮结构与一致性检查见评审记录 |
<!-- STD_DOCUMENT_COVER_END -->

父设计：[总体设计](../../architecture/UALINK_SYSTEM_DESIGN.md)。公共约束：[工程接口](../../interfaces/P1_INTERNAL_INTERFACES.md)、[buffer/光口](../../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)、[时序合同](../../interfaces/INTERFACE_TIMING_CONTRACT.md)。架构/流程只使用 [OmniGraffle 原图](../../architecture/UALink_System_Architecture_and_Flows.graffle)，不以本文表格替代标准报文位图。

## 1. 模块功能和边界

承接 UR-02/04/06/07。只做 UALink 业务请求、HIFM DDR 服务、管理准备/读回之间的范围、权限、路由与完成适配；不实现 DDR 控制器、NoC、PCIe/DMA 或主机 PIO portal。Completer target、staged 预取和管理访问是三个不同访问者。


## 2. 内部结构与选定实现

![新增模块内部结构](../../assets/14_DDR_Buffer.png)

图 M-14：[OmniGraffle 可编辑源](../../architecture/UALink_System_Architecture_and_Flows.graffle)，画布 14；琥珀框仅表示引用依赖，不重写其内部设计。

选定静态分区、一个 staged 预取客户端、一个 target 客户端和 HIFM 已有仲裁/完成服务。首版 U4 target 串行一笔请求，先确定完整接纳/返回空间；扩至多 outstanding 时增加返回关联表并单独验收。图册 10 展示这两条数据通路；所有权授予独立于本地发生器状态。


## 3. 全部端口定义

| 端口组 | 方向 / 域 / 字段 | 合同 |
|---|---|---|
| target_req/wdata | I / core / IF-APP-* | 完整请求/数据及响应容量预留后才执行 |
| target_rdata/wrsp | O / core / tag8/status8/data512等 | 读或确定写完成后返回；保持到消费 |
| prefetch_req | I / core / local_offset64、bytes16 | 一笔≤256 B，源必须落 staged/expected 区 |
| prefetch_data/done/error | O / core / 512-bit beat、末拍/状态 | 完整冻结前不可发业务 |
| hifm_mem_req/rsp | O/I / mem 域 / 原 HIFM 服务字段 | 实际宽度/ID/时钟待绑定；按既有接口适配，不能发明完成信号 |
| target_command / status / pending | I/O / core | ABI v0.4 OPEN/CLOSE交给本地owner；状态/接受至响应消费计数独立于JOB，跨域完整握手 |
| resource_config | I / core / CSR/DDR及子区基址长度64 | 来自验证构建/既有资源表，不是新增动态 ABI |


## 4. 数据格式与存储结构

UALINK_DDR_BASE/DDR_BYTES 均待 HIFM 分配。区内 staged/expected、peer-target、可选 capture 预留互不重叠；首版结果在 CSR，完整 READ capture 不实现。local_offset 相对 UALink DDR 总窗口，实际范围必须落允许子区；remote 地址仅解码本地冻结 target aperture。RAM payload 不是寄存器表，不在释放时清零。


## 5. 内部状态与寄存器

target_seq 唯一更新请求保持、操作/长度/tag、写进度、读返回进度与响应占用；prefetch_seq 独立维护冻结块固定最大256 B及有效长度。reserved/occupied/visible/return_held 是不同事实。单 outstanding 仍要保存来源客户端和 last/error；多在途按实际 HIFM ID 建表，不用当前头请求猜返回归属。


## 6. 控制状态机与逐拍动作

所有权 PREPARE→ARM→RUN→DRAIN→READBACK。target 执行 EMPTY→VALIDATE→COLLECT(write)→ISSUE→WAIT_MEM→RESP_HELD；prefetch READ 完整成功才 READY。范围检查先 offset<=bytes，再 length<=bytes-offset，检查加法不溢出及权限/对齐。READ无COLLECT，WRITE/ADD64收齐各自必要数据才发；总线接受不能转memory_commit。


## 7. 数据通路、算术与流水级

捕获→范围/权限与地址准备→本地 grant→HIFM 发射分段。512-bit 返回先进入有容量的本地捕获/弹性边界，再做 ID/last/错误归属和 RAM EN。物理跨时钟按实际接口用 CDC；不把宽返回解码扇出到全片 buffer。实际服务延迟可变；新的本地寄存不会改变可见性事实。


## 8. 并发、反压与冲突裁决

管理准备必须先停止远端准入并收束旧引用；RUN 禁止管理改写已租用区域，对端不能写 staged/expected。既有 HIFM 保护若不足，集成侧必须补业务入口门控或证明独占，否则拒绝 ARM。prefetch 与 target 共用原仲裁但各自保持请求，不能互相覆盖。ADD64 仅在所有相关 master 被纳入串行互斥且可见性成立时支持，否则拒绝。


## 9. enable、初始化、停止及错误

JOB停止仅停止本地发起，不隐式关闭target。TARGET CLOSE关新内存副作用，但继续处理已接受请求及安全错误响应；已被HIFM接受的访问继续收束。abort/link-down 不取消既有 DDR 写或迟到读；在收到确定完成/取消且无迟到返回事实前保留路由和区占用。不能复位 HIFM 基座。软件不得因超时把同一区重新初始化用于下一测试。


## 10. 代表事务的周期展开

例：管理初始化写返回可见后授予 target。沿 n 接受远端64 B READ；n+1 捕获校验；后续发射级在 m 与 HIFM 握手；返回在 r 可变延迟到达并写已预留响应槽；r 后发布响应，若应用停顿则保持。管理读回要等 target 关闭且所有返回/响应消费结束，不以本地 Originator 空闲代替。


## 11. 局部资源与吞吐推导

staged 冻结块最大256 B=4×64 B，不按每笔重复预取计持续 DDR 读。单 target 最大 write组装256 B、read响应256 B是否复用取决于同时性，首版串行可由互斥状态共用但不能和 prefetch 冻结块共享。持续目标 WRITE 需约 R 字节/s DDR写；READ约R读；双向源/目标及原子开销分别计。无分配容量与最坏暂停上界，不给固定 DDR 大小。


## 12. 可编码性复核与交付

拟编码 ualink_hifm_memory_adapter、ualink_staged_prefetch、ualink_target_aperture；不新增 hifm_ddr_controller。U4/BO01—BO06/09/10 验收范围边界、管理冲突、乱序/迟到、写可见性和原子互斥。阻塞 OI-04/05：真实 HIFM 服务端口、保护与资源表；接口未取得前可用独立服务模型验证业务，不能声称 DDR 已接通。


### app字节与原存储口的归一化

app数据按逻辑地址紧凑排列，见工程接口§7。新增适配负责将address低6位偏移、跨字的data/BE映射到现有HIFM服务，不能直接把最多4个app beat等同4个原生字。若服务按64B对齐字访问，原生字数为ceil(((address mod64)+length)/64)，最大可达5；逐字请求不跨4KiB，实际可用宽度/BE/读副作用和完成语义由OI-04绑定。

首版串行化原生子访问，保留最多256B紧凑组装数据及每个原生字的BE/范围；返回按原偏移提取拼回紧凑app数据。只有所有合法子写取得规定可见性后才成功；中途错误整笔失败且既有副作用不回滚。禁止用未受互斥保护的read-modify-write替代缺少的byte-enable。

对原生对齐读的整个物理足迹也要授权，不能只检查逻辑length。首版peer-target基址/长度按实际原生粒度对齐；staged区同样保证物理读取不触碰未授权邻区。若服务不能安全表示请求（缺BE、窄读/可见性或对齐粒度未知），返回NOT_SUPPORTED或保留OI-04/05，不修改HIFM原模块。

ADD64的operand从低64bit提取；target内串行读改写仍需所有相关master互斥与可见性，不能因为只有一个app请求就宣称跨master原子。target控制和两阶段停止见ABI v0.4；LOCAL_IDLE仅本地事实，不是对端/链路排空证明。

READ/ADD64返回先完整收集并确认所有子状态，再向app发布；不先发布部分成功数据后再发现尾部错误。任一子读错则一次终止错误、零有效payload字节。前述串行子访问只限制请求执行，不免除返回/错误关联。


编码准入：允许先实现紧凑字节拆分/返回重组叶子，参数显式；不据64B算例生成虚构HIFM端口。target完整控制与真实DDR服务绑定仍受OI-04/05门禁。

C06已实现 [对齐字节访问规划RTL与scatter/gather oracle](../../../reports/implementation/C06_BYTE_PLAN_2026-12-01.md)。不包含实际HIFM端口、payload硬件归一化、真实读写/状态/可见性；不能将fragment消费当作完成。完整物理足迹必须先授权，真实BE须与片段有效mask相交。

## C19规范正文复核修订（2026-12-02）

每job在ARM前通过既有HIFM业务口完整预取/冻结一次staged块，RUN逐事务重复引用；引用/未知搬运未清不能释放。target READ仍每笔真实访问，二者不得混算带宽。UPLI侧自然64B字节lane、DW/256B约束与本地紧凑字节拆分分层，不能直接接线或扩大访问权限。未来Core payload/control驻留与搬运的保护按Common2.0 §3.1落实；本模块沿用HIFM完成/保护，不新建DDR控制器。 完整条款及边界引用[标准UPLI/工程适配合同](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，发现与建议复核见[本轮评审](../../reviews/normative-design-20261202/01-findings.md)。

C25落实[HIFM DDR预取同域薄适配](../../interfaces/HIFM_DDR_PREFETCH.md)：真实复用0.1.4读DMA，完整冻结后发布、逐burst ID/last检查和lease引用保持。该输出是紧凑逻辑字节；后续到UPLI自然字节lane仍需标准适配，不可直接接线声称完整WRITE。尚未实现target写/原子、管理入口保护或整板绑定。

C28功能bringup的具体分配见[机器资源表](../../../fpga/targets/ma_x3/hifm_control_binding.json)与[管理/DDR合同](../../interfaces/HIFM_CONTROL_BINDING.md)：c2最后64MiB，staged/capture各32MiB，host/PL物理地址明确区分。当前只开放staged只读probe；capture写和peer-target保持禁用。上层owner必须覆盖DMA准备、独立回读、probe、结果消费和不确定恢复；原始CPM DMA不受本地硬件租约强制保护。

C31按[DDR工程帧发送器合同](../../interfaces/OPTICAL_DDR_TX_ENGINE.md)复用C25真实读DMA，以96B固定整理buffer连接384b光口app口，完整帧范围先核验、块尾与帧尾分离，实际帧尾握手后仅报告QUEUED；晚故障保留partial/held-offer及未知引用。60—1514B为工程pre-FCS帧，按256B分块，不改变Core每事务256B边界。该独立模块尚未接入C30 NoC控制BD，capture/target写者及正式Core仍未开放；结果与有限物理范围见[C31报告](../../../reports/implementation/C31_OPTICAL_DDR_TX_2026-12-02.md)。

C32实现[工程帧捕获与HIFM写回合同](../../interfaces/OPTICAL_DDR_RX_ENGINE.md)：新建完整帧scratch及32bit固定回调，原HIFM写者/fence仅引用复用，物理padding授权与零填充、实际响应/引用保持详见合同。完整帧冻结后与源PHY解耦，本地VISIBLE不是链路成功；[有限验证](../../../reports/implementation/C32_OPTICAL_DDR_RX_2026-12-02.md)不代表实际NoC/光口/host绑定或标准Core。

C33新增[TX/RX调试管理银行](../../interfaces/OPTICAL_DMA_DEBUG_CONTROL.md)，组合C31/C32、逐引擎配置冻结、真实helper GO握手、结果/UNKNOWN所有权和APP帧尾计数。复用原HIFM AXI-Lite/DMA/writer/fence，不新增payload缓存或驱动；尚未接入实际NoC/光口顶层，独立APP环回模型不能充当原生光口/真板证据。

C34完成[实际活动数据薄绑定](../../interfaces/OPTICAL_DMA_SYSTEM_BINDING.md)的工程生成/地址接线验收：真实c2三路NoC源、C33↔C30 APP双向、UDMA BAR2+0x6000及XPM同步reset；三个bank指纹98c7a59a4a39b58d。此版本实际频率99999001Hz、逐帧工程profile，非100G持续RX；原生MAC+DDR整体联仿、host设备访问及新整机物理/CDC/RDC/SDF仍待完成，不沿用C30静态构建的时序结论。

C35[真实原生组合快仿](../../../reports/implementation/C35_OPTICAL_DMA_NATIVE_2026-12-02.md)已验证MAC/GTM+C33/C34/HIFM客户端及明确DDR模型：4个好帧、1634B及padding、blocked writer后的下一帧保持与真实MAC reset UNKNOWN引用。不是实际NoC/DDRMC/PCIe事务或新整机STA/SDF。W/B计数按原writer start清零，capture ARM前后可能仍是上个writer的raw值，不能跨tag归因。
