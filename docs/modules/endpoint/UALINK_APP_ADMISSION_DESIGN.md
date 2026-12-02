<!-- STD_DOCUMENT_COVER_BEGIN -->
# UALink 应用准入与 UPLI 适配设计

日期：2026-12-01。状态：Draft / 设计补齐，未实现或签核。沿用 HIFM FPGA 模块设计的十二章结构，按本项目范围裁剪；未声明 STD 全项合规或独立批准。

| 文档字段 | 值 |
|---|---|
| Document ID | UALINK_APP_ADMISSION_DESIGN |
| Document Version | 0.1.0-draft.8 |
| Status | Draft |
| Project / Authority | ualink / ualink |
| Document Owner | UALink 项目设计维护者 |
| Authors | corezilla, OpenAI Codex |
| Created / Last Modified | 2026-12-01 / 2026-12-02 |
| Template ID / Version | design.fpga.module / 0.1.0 |
| Template Conformance | tailored |
| Tailoring Reference | UALINK_DOCUMENT_TAILORING |
| Design Level / Parent | module / UALINK_SYSTEM_DESIGN |
| Canonical Path | docs/modules/endpoint/UALINK_APP_ADMISSION_DESIGN.md |
| STD / Template checks | 未作完整合规批准；本轮结构与一致性检查见评审记录 |
<!-- STD_DOCUMENT_COVER_END -->

父设计：[总体设计](../../architecture/UALINK_SYSTEM_DESIGN.md)。公共约束：[工程接口](../../interfaces/P1_INTERNAL_INTERFACES.md)、[buffer/光口](../../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)、[时序合同](../../interfaces/INTERFACE_TIMING_CONTRACT.md)。架构/流程只使用 [OmniGraffle 原图](../../architecture/UALink_System_Architecture_and_Flows.graffle)，不以本文表格替代标准报文位图。

## 1. 模块功能和边界

承接 UR-01/03/05/08，接受本地完整事务、交付协议请求并接回响应；Completer 方向将协议事务交给本地存储适配。事务单位是请求及全部数据/响应，不是单个 beat。Core 不知道 CSR、DDR 基址、run_id 或 PCIe。项目 app 接口已定义；正式 UPLI 信号/信用初始化未冻结，标准适配面不可声称可直接编码。


## 2. 内部结构与选定实现

![新增模块内部结构](../../assets/11_App_Admission.png)

图 M-11：[OmniGraffle 可编辑源](../../architecture/UALink_System_Architecture_and_Flows.graffle)，画布 11；琥珀框仅表示引用依赖，不重写其内部设计。

选定本地 outstanding 表、整事务资源预留、请求组装及响应保持四部分。初版应用数据通道在 last 前不交织；多个事务仍用 local_tag 关联。元数据不从 payload 反推。图册 01/04 中 UPLI Originator/Completer 对应本模块；TL、存储与发生器独立推进。


## 3. 全部端口定义

下表方向相对 Originator 适配；Completer 对应通道反向。准确工程字段见接口目录 IF-APP-*。

| 端口组 | 方向 / 位宽 / 域 | 接受、保持与完成 |
|---|---|---|
| core_clk / core_reset / clock_ready | I / 各 1 / core | reset 释放按本域合同 |
| app_req | I / tag8、op16、addr64、length16、attrs 参数 / core | valid&&ready 原子预留；attrs/路由最终宽度待 profile |
| app_wdata | I / tag8、beat16、data512、be64、last1、error1 / core | 阻塞时完整保持；长度上限 256 B |
| app_rdata / app_wrsp | O / tag8、status8；读数据同 512-bit beat / core | 完整结果保留至应用握手消费 |
| tl_tx / tl_rx | O/I / 语义记录 / core | 线上位宽由 TL codec 冻结，不把工程位宽当 UPLI |
| event / state | O / 项目逻辑事件 / core | 只导出事实，管理层做跨域快照 |


## 4. 数据格式与存储结构

caller选择[0,N)空闲tag，receiver校验/直接索引预留；Originator和Completer的app实例命名空间独立。候选最多N=128个local_tag槽；数据槽按实际最大长度与响应类型预留。另设N项×8bit的header顺序FIFO和N项×8bit的数据header顺序FIFO；READ只进前者，WRITE/ADD64进两者，前者在TL实际接走时弹出、后者在数据完整合法时弹出。每槽记录有效、操作类型、期望长度、已收beat、完成状态；仅保存返回关联所需字段。命令、数据、byte-enable、响应空间各自记账，不与 DL replay 混用。单笔 payload<=256 B；这是工程子集，不是标准限制。


## 5. 内部状态与寄存器

唯一更新块 admission_seq 维护槽和计数。FREE→ADMITTED→WAIT_RESPONSE→RESPONSE_HELD→FREE；失联可转 UNRESOLVED。free_next=free-accept+retire，同时发生按同拍旧占用判定、提交后合并；禁止下溢/溢出。local_tag 在完整 app_consume 前不能复用。派生 busy 不另存镜像。


## 6. 控制状态机与逐拍动作

沿n的req_fire接管并预留。READ没有wdata，下一本地处理级进入READY；WRITE/ADD64进入COLLECT，按已接受的数据header顺序收齐必要数据后READY；TL取走后进入WAIT_RESPONSE。响应合法且空间已留才接收，逐 beat 记录，last 验证通过形成 HELD。消费完整结果才退休；WRITE 不能在最后一个输入 beat 到达时直接成功。所有非法/缺失 beat 留首错并停止该事务的正常推进。


## 7. 数据通路、算术与流水级

分开“输入捕获→局部合法性/容量检查→TL 发射”。局部 valid 由持有事实产生，不组合等待下游 ready。data/tag/be/last/error 同级推进；增加弹性级时把尾流计入容量。检查槽位、优先分配和信用计数到 CE 的路径，避免全表比较组合回输入。


## 8. 并发、反压与冲突裁决

资源全齐才接受，不先消耗一半。响应消费者停顿只占已保留响应槽，不覆盖请求数据。四类通道资源分开；必要控制/响应有进展能力。初版可用单 outstanding 参数验证，但最终报告区分 1 与 N=128 构建，不把一个 tag 通过当作全并发通过。


## 9. enable、初始化、停止及错误

enable 只限制新准入，不撤销已公布 valid。INITIALIZING 等待时钟、复位、UPLI/信用实际初始化；link-down/timeout 不自动重发原子。存在旧返回或未确认副作用时保留 UNKNOWN；复位必须在协调收束后执行。项目 run_id 不进入线上报文。


## 10. 代表事务的周期展开

例：128 B WRITE，512-bit 数据拍。n 接 req；n+1 接 beat0；n+2 若 ready=0 则 beat1/tag/last 保持；n+3 接 beat1,last；之后下一局部处理级才能发布完整请求。TL 接受、远端 memory_commit、响应返回和 app_consume 均为独立后续事件，等待拍数可变，不伪造固定 RTT。


## 11. 局部资源与吞吐推导

N=128时两个tag顺序FIFO共256 B逻辑存储。仅128槽×最大256B payload的有效字节上界是32 KiB；请求与响应是否同时保留须分别计账，不包含 metadata/BE/ECC/物理取整。事务满带宽下界近似 ceil(payload_rate×transaction_RTT/bytes_per_txn)，与 DL ACK RTT 分开。按实际存储访问口数选择 bank，不照搬模型容量为硬件利用率。


## 12. 可编码性复核与交付

已实现C04单槽ualink_request_collector和ualink_response_hold叶子，见 [实现/局部验证](../../../reports/implementation/C04_STAGING_2026-12-01.md)。完整ualink_app_admission/tag管理、多header组装与ualink_upli_adapter尚未实现。U3 验收重复 tag、满/空、缺 last、乱序完成、背压和同时分配/释放。阻塞：正式 UPLI/attrs/路由与规范强制特性，见 OI-01/02；不能越过该门槛实现“标准 UPLI”。


工程操作/字节/终止错误的唯一规则见 [工程接口§7](../../interfaces/P1_INTERNAL_INTERFACES.md#7-工程操作拍与tag合同)。ADD64的8B operand由app_wdata传入，READ绝不能等待last。调用者在req_fire前保留对应期望元数据，直到完整成功/错误响应消费才释放；receiver不再私下替换caller的tag。新增验收FRV-01覆盖READ无数据、ADD64和不合法tag。


编码补充：工程接口§9冻结畸形流的预定拍数丢弃、错tag通道隔离与rdata整响应tag锁定。不能在缺beat/关联丢失时声称已经一次错误退休；尚有offer/旧引用的回收门禁见ABI§10。本轮只允许收集/保持叶子独立编码，完整UPLI/路由外壳仍阻塞。

C07已实现 [本地多tag拥有权表](../../../reports/implementation/C07_TAG_TABLE_2026-12-01.md)，尚未将其与多槽payload、响应调度及正式UPLI组装成完整admission。

## C19规范正文复核修订（2026-12-02）

私有IF-APP的紧凑字节、tag8和valid/ready只作为本地合同；真实UPLI须另适配57bit地址/11bit tag、DW长度与自然字节位置、256B区域约束。写/原子Req与首beat同周期、数据连续及全部必要信用预留；Single-Beat读响应须按tag/offset接收去交织，不能直接施加本地whole-response锁。UPLI连接与同步reset不替代本地HIFM迟到返回隔离。C04/C07仍保留工程叶子范围，不改私有ABI冒充标准。 完整条款及边界引用[标准UPLI/工程适配合同](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，发现与建议复核见[本轮评审](../../reviews/normative-design-20261202/01-findings.md)。

C21实现的同域[UPLI连接控制](../../interfaces/UPLI_CONNECTION_CONTRACT.md)区分方向信用资格与双向beat资格。只控制Req/Ack及本地许可，不提供接收buffer、不完成整个adapter或生产RAS。

C22 [单port发射合同](../../interfaces/UPLI_WRITE_TX_CONTRACT.md)实现已自然定位的WRITE与预定义Atomic单槽准备/同步预取；显式response_reserved、独占C20双银行、完整数据与信用就绪后发射，Req与首数据同拍，N1后续逐周期连续。SENT只交接本地buffer，不退休应用tag/响应context；请求地址/操作码/语义、完整标准codec、多port、响应去交织和生产控制RAS仍OPEN。[交付报告](../../../reports/implementation/C22_UPLI_WRITE_TX_2026-12-02.md)。
