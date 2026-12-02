# Buffer、DDR 与光口协作合同

日期：2026-12-01。工程设计草案，未实现。修订依据：[设计 Review](../../reports/ma_x3/BUFFER_OPTICAL_DESIGN_REVIEW_2026-12-01.md)。本合同补充P1与ABI v0.4；v0.4新增target控制字段，既有描述符/结果布局不变；与早期文字冲突时以本合同为准。

## 1. 两类 buffer，职责分开

板上 DDR 是业务数据/测试 buffer；片内 BRAM/URAM/FIFO 是协议及时接收、信用、重放和跨时钟所需的存储。不能因为 DDR 有空闲容量，就授出没有实际接收暂存支撑的信用。首版不将核心 replay 或信用池转移到共享 DDR。

| 存储 | 写入者/读取者 | 回收或变更条件 |
|---|---|---|
| DDR staged/expected 区 | 管理通道准备；本地发生器/校验器取数 | HIFM 准备写已可见；运行前冻结；本次引用收束后管理通道才能改写 |
| DDR peer-target 区 | 对端经 Completer 读写；管理通道准备/事后读回 | 仅在明确授予对端访问期间开放；停止远端准入、所有本地存储请求收束后交回管理 |
| DDR sample/capture 区 | 后续若实现，明确唯一写入者和有效长度 | 首版不实现完整 READ 回存；仅预留空间不代表存在 capture 功能 |
| 请求/响应接收 FIFO | 对端信用对应的协议输入；本地服务/校验器读取 | 只有释放，或复制到另一个已计账的可靠位置后才还对应信用 |
| TX replay 存储 | DL 保存已发单元；重发读取 | 规定的 DL 确认后释放；不能因 DDR 完成/应用完成提前释放 |
| CDC/光口收发暂存 | 各时钟域适配器 | 按完整单元与真实消费回收；接收中的尾部也必须有预留 |
| outstanding/DDR 返回关联 | 准入/存储适配 | 完整结果被消费者接受，或平台明确完成/取消后才能复用关联槽 |

首版子区布局由验证构建/现有 HIFM 资源表静态绑定，并由既有资源查询提供给软件；活动期间不可更改。ABI v0.4 尚无动态 target-aperture 配置字段，所以首版不宣称可通过现有 mailbox 任意重分区。运行时可重配置若需要，须单独修订 ABI。

DDR 区域之间不重叠；peer-target 不能包含 staged/expected、CSR 或非本测试资源。管理访问与 UALink 业务访问在既有 HIFM DDR 服务处仲裁；协议流控不能依赖管理软件及时处理。

## 2. 首版 DDR 所有权和可见性

首版采用有限测试、静态分区和运行期间数据区不可修改，不引入通用硬件任务生命周期管理。

1. **PREPARE**：双端停止发起新请求，target 保持服务直至此前请求收束，再关闭 target；确认旧请求/返回不再引用待初始化区域。管理通道写 staged/expected 与 peer-target 初值，等 HIFM 返回其规定的可见性事实。仅 MMIO 返回、DMA 发出或 CPU memcpy 返回不算此事实。
2. **ARM**：锁存基址、长度、权限和测试参数。所有本次准备搬运完成；禁止后续管理写入已租用区域。双端控制程序各自确认本地 target 就绪，再允许对方发送；本地 run_id 不作为对端内存授权。
3. **RUN**：核心只访问授予的区域。staged/expected 只读，peer-target 按冻结权限访问。管理通道仍可读状态/快照，但禁止活动数据区写入；活动 target 的普通读回也不作为一致快照。若需要实时观测数据，应另设计快照/取样，本版不承诺。
4. **DRAIN**：正常情况下先停止双方Originator的新请求，继续服务target和控制/ACK，等待双方已发事务完成；随后各端TARGET CLOSE并等LOCAL_IDLE及本区其他引用清空。不能把关target简单实现为ready=0来扣住已授信/排队请求。本地job完成不隐式撤销独立target授权。故障force-close仍须完成已接受请求或按profile给确定拒绝；能力不满足则保留UNKNOWN/隔离，不能宣称已回收。
5. **READBACK**：本地所有引用该区的 HIFM 搬运、业务读写、返回路由、校验器引用均已结束，且旧链路不能再向新授权窗口注入旧业务后，才允许管理读回、改写或下一次授权。先读回结果，再复用区域。

数据区锁定必须覆盖管理访问的所有实际入口。优先使用 HIFM 已有资源保护/同步机制；若它只能约束软件调用，需由集成侧补上本测试业务的范围/准入门控，或限制可访问客户端并证明独占。在不能保证互斥前拒绝 ARM，不能仅依赖 CLI 的短锁。此要求不意味着新建内核驱动或 DDR 控制器。

即使本地没有主动测试，开放的 Completer 也可能接收对端请求，所以 target 授权/收束独立于本地测试状态。远端未完成或失联时关闭新准入、保留未知结果及相关资源；不能超时即把同一 DDR 区交给下一任务。链路重建前停止双方旧业务并按实际承载/profile 清除或隔离旧在途数据；不自行发明线上 epoch 字段。

地址检查采用 `offset <= region_bytes` 且 `length <= region_bytes - offset`，同时检查地址加法溢出、对齐和操作权限；不能先做无符号减法再判断。远端地址按本地冻结的 target aperture 解码后校验；不得相信对端宣称的 remote_span。权限在实际业务访问入口执行。

## 3. 发生器/校验器到 DDR 的缺失连接

必须存在两个使用既有 HIFM 业务侧 DDR 读写服务的客户端：

- **本地发生器取数**：staged 模式每个job在ARM放行前，将 local_offset 的 transfer_bytes（当前最多 256 B）完整预取一次到片内冻结块；READ 的期望数据及 ADD64 的初值同样先冻结。DDR 读出错或未完整返回则不发事务。RUN的每笔事务重复引用同一冻结块，引用未尽/UNKNOWN未解除不回收；不按每笔重新预取，也不偷偷变成遍历大型 DDR 流式数据源。
- **远端请求存储适配**：Completer 的 WRITE/READ/ADD64 转为 HIFM 业务侧存储请求。WRITE 收齐数据后提交；READ 先预留完整返回空间；响应需按关联返回正确事务。两个客户端共用原有仲裁服务，需避免其中一个长期饿死另一个。

模式生成数据不需要从 DDR 预取。READ 返回先进入已预留的片内响应槽，由校验器在线处理；首版不保证所有 READ 数据落本地 DDR。要检查目标存储实际内容，可停止后由目标板管理通道读回 peer-target。未实现的完整 capture/连续大 buffer DMA 模式必须报告不支持，不能把 local_offset 当作隐式回存目的地。

prefetch 完成、数据可见和冻结是新增业务控制，不是新建寄存器搬运 portal。所有长期数据搬运仍走 HIFM。

## 4. DDR 请求完成、排序与原子

每个被 HIFM 接受的业务请求都保留本地关联：客户端、事务 tag、请求种类、beat/长度和保留响应空间。HIFM 若有返回 ID，则路由表直到最后一个返回/确定错误才释放；若接口不能提供区分能力，首版串行到一个 outstanding，不能猜测返回顺序。WRITE 的总线接受不是可见性完成，READ/后续管理读回必须遵守 HIFM 给出的同一排序域完成/屏障语义。

ADD64 首版通过存储适配串行化同一 target 窗口的读改写及其他重叠访问，覆盖所有 UALink 客户端；运行期间管理写入被禁止。如果 HIFM 还允许其他 master 绕过该互斥，则该窗口不能宣称支持原子。没有满足条件时拒绝 ADD64，不用普通独立 read+write 假冒原子。

abort/link-down 后可停止新请求，但已接受的 DDR 读写仍可能返回或产生副作用。业务复位不得提前清除其路由/响应槽，也不能在旧返回尚存时复用 ID。先 drain 或取得 HIFM 明确取消及无迟到返回的事实；不满足时保持故障隔离和 UNKNOWN。不能用复位整个 HIFM 基座解决。

正常结果锁存后可以仍有由 DL 自有副本支撑的 replay；但在重新授权 target、切换承载或复位前，必须满足该层自己的 quiesce。应用结果完整不等于所有层资源均已释放。

## 5. 光口与 Core 的边界

HIFM 当前没有使用光口。板上光口硬件资源可利用，但光口子系统由本项目新增实现，并随 UALink 合入 HIFM，见 [ADR-0003](../architecture/decisions/ADR_0003_OPTICAL_SUBSYSTEM_OWNERSHIP.md)。本项目完成控制器/IP 选型、SerDes 配置、PCS/FEC 对接、光口时钟/复位、CDC、收发缓冲、管理状态与错误统计，并冻结 Core 外适配边界。记录端口/模块、每 lane 速率与数量、控制器模式、暴露边界（MAC 用户流、PCS 或 PMA）、位宽/时钟、单元边界、允许停顿位置、最大单元及错误/复位语义；不等待 HIFM 提供现成光口功能，也不重复其基础工程核对。

| 路径 | 核心到光口的处理 | 验收性质 |
|---|---|---|
| 原生目标 UALink PHY | DL codec → 满足目标规范的 RS/PCS/FEC 适配 → SerDes/模块 | 正式 profile、位序/码字边界/训练与独立对端全部核对后才作原生互通结论 |
| 本项目光口开发承载（待选） | 核心 DL 边界 → 有明确单元封装/恢复语义的承载适配 → 新增光口子系统 | 只能证明功能开发链路；若是 Ethernet 用户帧，必须另冻结 MTU/分片/重组/丢错策略，不自动等同于标准 UALoE |

本轮尚未选定具体开发承载协议。本项目光口接口尚未冻结时，光口直连 RTL 属于未冻结项。若一个开发单元装不进选定控制器的最大帧，须先选择合法的整帧模式或审查分段方案；不能任意截断/拼接。封装应保持 DL 单元边界/顺序和错误可见性，正常承载不能绕过核心 CRC/重放；发生丢弃时不得向核心伪造成功确认。

联盟 [1.0 技术说明](https://ualinkconsortium.org/blog/ualink-200g-1-0-specification-overview-802/) 说明 PHY 借用 Ethernet 技术并作相应适配；这不是整个 Ethernet MAC 或任意 PCS 配置可直接复用的证明。[规范列表](https://ualinkconsortium.org/specification/) 当前包含 Common 2.0 与 200G DLPL 2.0；正式映射仍需目标正文，不能用 1.0 解释推定 2.0 规则。

## 6. 背压必须走完整回路

- **TX**：应用发起前预留事务/响应容量；DL 在发出前保存可重放副本。承载适配在接受一整个不能中途暂停的传输单元前预留其完整容量。TX ready 仅表示该边界可接收，不代表远端存储完成。
- **RX**：SerDes/PCS 接收不是任意可暂停的 valid/ready。到线上的数据及授信后可能到达的数据必须有真实容量；FIFO 水位高时，抑制后续授信/接纳并由上层协议限制后续发送，不能对串行线直接拉 ready=0。
- **DDR 停顿**：保留完整请求/数据，延后释放相应资源/信用；根据实际 profile，DL 可确认可靠持有的单元，但 TL 不必因此返还信用。禁止 DDR 一暂停就丢已承诺接收的数据。
- **进展**：响应、credit/ACK 和恢复控制不能依赖被阻塞的数据占用释放后才有空间。按正式 VC/pool/控制规则保留必要进展能力；开发承载亦需提供有界服务，不用一个可能塞满的共享队列替代证明。

RX 暂存的保守场景预算：`B_rx >= B_already_committed + R_ingress × T_reaction / 8 + B_uninterruptible + B_CDC_margin`，单位用 byte、bit/s、s。各项必须定义互不重计：已授信且尚未计入反应尾流的最大到达量、抑制真正生效前新增量、不可暂停单元余量、CDC/水位量化余量。按实际传输层边界列账；无法给出上界则不允许以当前容量上线。

100 Gbit/s 每 1 μs 对应 12,500 B（约 12.21 KiB）流量。旧稿 `2 × 640 B` RX DL staging 只是某一级局部暂存示例，不是所有 RX/CDC/尾流的总预算。TX replay 使用其真实保护边界的发送字节率和 DL ACK RTT；不能用 Ethernet goodput 或 DDR 完成 RTT 替代。

## 7. 吞吐和 DDR 预算

逐方向列出 `core实际可持续速率、适配有效速率、光口有效速率、DDR可用速率`，取瓶颈并以有限 FIFO 吸收有界突发。512 bit × 250 MHz = 128 Gbit/s 是理想总线容量：不能据此宣称能接满 400G 光口，也不保证计入空拍、封装、重放后的 100G 有效负载。

开发承载的低速率会延长核心单元 ACK 时间并改变 replay 所需容量；应限制发送或增大已验证的 replay 容量，不能把核心时钟调高当作解决方法。

持续 DDR 工作量分别记录读/写及共享通道总量。例如远端持续 WRITE 的 R B/s 需要约 R 的 DDR 写流量；远端持续 READ 则需要约 R 的 DDR 读流量。若未来同时以 DDR 作为本地持续 TX 源并持续接收 RX 落 DDR，所需约为 R_tx 读 + R_rx 写，再加管理、原子和采样开销。首版 staged 预取只发生一次，不应按每笔重复计 DDR 读取。实际峰值/平均值与 HIFM 保证的可用带宽和最坏服务停顿对比，不能将端口名义带宽当作 DDR 可用带宽。

当前参数未齐，不分配固定 DDR 大小或声明线速。既有 buffer_budget.py 只保留其局部 replay/事务估算用途，尚未覆盖本合同的全链路容量。

## 8. 实施冻结门槛

1. HIFM 给出既有 DDR 服务/管理保护合同；本项目实现光口子系统并冻结其接口。UALink 集成侧列每个 buffer 的位置、容量、分配/释放事件、时钟域和访问者。
2. 分别验证管理准备可见性、staged 预取、远端 target、迟到返回路由和范围/权限；不先连线再猜访问语义。
3. 通过 DDR 长暂停、响应消费者停顿、承载 TX 停顿和控制消息拥塞等边界，证明不溢出、不重复执行、不死锁；实际参数算出高水位/授信上限后再启用光口发流。
4. 双板完成管理准备 → 光口请求/响应 → DDR 可见性 → 停止/收束 → 管理读回，区分 local Originator 与 local Completer 的两套在途状态。

配套：[OmniGraffle 图册](../architecture/UALink_System_Architecture_and_Flows.graffle) 画布 10；[验收用例](../verification/SHELL_END_TO_END_TEST_PLAN.md)。

## 接口时序重点要求

遵循 [接口时序与收敛合同](INTERFACE_TIMING_CONTRACT.md) 的 T01—T08：登记时钟/宽度/延迟，分段 ready/valid 与地址/CE/RAM 路径，新增流水延迟计入 buffer/信用/replay 预算。setup、hold 和 CDC/RDC 分别取证，局部/OOC 通过不代表完整集成通过；不得用时序例外掩盖真实路径。

## FC4 经验落实

buffer 生产参数的存储映射、BRAM 队首预取/转发、固定抽头链与分域初始化须在大量复制前验证。按 [逐级开放合同](../../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/INCREMENTAL_TIMING_BRINGUP.md) 实施，不能把所有数组都转 FF 或所有 FIFO 都留作 LUTRAM，也不能仅登记“读等几拍”而忽略物理 hold。


## Fullreview补充：工程字节、控制与测量范围

应用拍采用紧凑字节规则，物理字拆分/BE/对齐足迹检查由新增DDR业务适配完成，见其模块§12补充。target OPEN/CLOSE和状态/pending由ABI v0.4明确；正常两端“先停源、再关闭target”与故障隔离分开。READ/ADD64的操作拍及错误终止见工程接口§7。跨域样本不是同一物理时刻；WRITE job成功响应不是完整payload验证。

## C19标准边界与保护补充

UPLI信用和TL信用独立，TL Data信用每个对应64B，BE侧存储必须另有保护和容量；流量不能跨层重复授信。Core payload/replay/控制关联需按Common2.0 §3.1保护及poison/隔离，MAC FCS/DL CRC不能代替片内保护。MRMAC debug RAM不直接当合规Core存储。字节lane、发射/响应规则和版本分界完整引用[标准边界合同](UPLI_STANDARD_BOUNDARY.md)。C19统一staged每job一次预取，target业务READ仍逐笔访问，二者预算不混用。
