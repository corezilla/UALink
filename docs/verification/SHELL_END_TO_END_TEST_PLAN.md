# 调试测试壳、驱动与 CLI 验证计划

日期：2026-12-01。状态：计划，尚未执行新增壳/软件测试。已有 P1 模型 21 项结果保持原范围，不计入下表的实现验收。

流程图见 [OmniGraffle 图册](../architecture/UALink_System_Architecture_and_Flows.graffle) 画布 06—09，或查看 [正常流程](../assets/06_End_to_End_Flow.png)、[异常流程](../assets/07_Fault_Recovery_Flow.png) 和 [验证路线](../assets/09_Implementation_and_Verification.png)。

## 1. 分层回归

| 套件 | 执行对象 | 必须包含的场景 | 独立判据 |
|---|---|---|---|
| shell-csr | HIFM 寄存器访问 BFM + UALink 字段 | ABI、对齐、保留地址/位、byte strobe、RO/W1C/W1P、忙时写入 | ABI 常量与 BFM scoreboard |
| shell-job | 控制器、mailbox 与结果 | 描述符原子锁存、重复 submit、旧结果未消费、run_id 错配、部分写、abort/drain | 锁存配置与有限期望事务表 |
| shell-window | HIFM DDR 测试区业务适配 | 独立 CSR/DDR 区、地址溢出/越界、busy 时配置、HIFM API 调用范围 | 预生成字节向量与内存比对 |
| shell-data | 发生器/校验器 + 核心 | read/write、staged/pattern、不同长度/并发、背压、ADD64 返回集合 | 手工向量、独立软件 oracle、最终读回 |
| shell-observe | 快照/首错/统计 | 跨域、低高 word 一致、溢出、清错与故障同周期、未知上下文 | 同一快照标识、事件级计数 |
| shell-fault | 注入 hook | 精确次数、触发点、TX/RX、unsupported、自动解除、注入前后因果统计 | 注入计数与接收/恢复证据 |
| host-library | libualtest + HIFM 现有 API mock | ABI/资源边界、基址重定位、转发现有访问、HIFM API 错误/通知、UNKNOWN | 明确返回码与不发生非法写入 |
| host-cli | CLI 调用真实控制库和测试 HAL | 参数、JSON、stderr、退出码、超时、设备缺失、run_id | 子进程 stdout/exit 与 schema |
| cli-rtl | CLI→库→仿真管理接口→壳/核心 | prepare→submit→wait→result→snapshot→ack，含错误/中止 | 实际 RTL 数据和独立 oracle |
| board-local | 同一 CLI 接真实单板 local_pair | 同样用例、构建/模式核对、本测试相关 HIFM 搬运已结束 | 硬件 tick、数据、首错和版本 |
| board-pair | 双端准备、启动、传输、停止 | 双向、不同启动顺序、单端失联、长背压、重复/重放 | 双方结果及独立存储读回 |
| native-peer | 正式 PHY/profile 与独立端点 | 标准互通、流控、错误与压力 | 独立对端/VIP 与正式向量 |

HAL mock 只验证软件合同；RTL BFM 验证真实壳 RTL；二者不能被命名为实板测试。所有命令失败默认保留证据，不自动切换到模拟设备。

## 2. 首版端到端场景

### E01：发现与版本

发现设备，读取窗口资源、壳 ABI、核心版本、实际构建模式与能力。对错误 ABI、过小窗口和不支持命令应在产生任何测试事务前退出。只读 info/status 命令应能在故障态返回诊断。

### E02：已知数据的写读校验

准备双方不重叠的测试/期望窗口，记录初始化向量；执行有限 WRITE 并确认远端完成，再 READ/verify 同一范围。覆盖 1、8、64、128、256 B 中实际支持的长度、窗口首尾、重复轮转和不同 outstanding。目标未初始化或长度不支持必须显式失败/拒绝。

### E03：原子操作与副作用

按 ABI 首版范围初始化固定 8 B 目标和 staged 初值，执行有限 ADD64。校验返回旧值集合无越界/重复/缺失，再通过独立 READ 确认最终总值。分别注入请求损坏、请求/ACK 丢失和响应重放，检查副作用次数；不能以 completed 计数正确代替最终内存验证。

其他 operand、回绕和其他原子类型进入后续 capability/profile 扩展，不将被拒绝用例记为已通过协议支持测试。

### E04：停止、超时与资源生命期

在发出前、发出后未完成、远端已提交但响应缺失、结果已锁存四个位置执行停止/失联。确认没有自动重新提交、没有误报回滚；在 UNKNOWN 下记录未解决数量。驱动 mock/RTL 仿真注入 DMA 延迟，确认测试代码遵守 HIFM 提供的完成/取消合同，不另建缓冲映射机制。

包括正常进程退出、提交后的强制退出、后继进程读取现有 run_id 并显式等待/停止的用例。有限板上任务的异步模式与引用主机缓冲的操作分别测试。

### E05：故障诊断

验证首错先保存再读取、快照前后 ID 一致、注入规则只执行约定次数、停止/结果/复位自动 disarm。FEC 可纠正错误、不可纠错、CRC 拒绝及最终事务错误分开检查；没有对应能力时返回 NOT_SUPPORTED。

### E06：压力与性能

硬件发生器持续发有限批次，runner 重复批次形成约定运行时长；每批仍做数据/状态对账。分别记录有效 payload 单向/同时双向吞吐、响应延迟、queue/credit stall、replay 和存储瓶颈。主机 PIO/DMA 初始化时间不纳入链路 payload 计时，另作主机路径测量。

## 3. 运行配置与证据

topology 文件至少包含 schema、拓扑类型、每端显式设备/主机入口、必需/可选能力、构建/profile 期望、窗口布局和接线标识。跨主机控制必须显式配置，不默认连接 a7048 或新增常驻 daemon。

单次目录包含：配置原件、设备/版本信息、run descriptor/result、起止 snapshot、首错、双端 stdout/stderr、退出码、测试 seed、手工/生成数据 hash 和复现命令。大型原始数据放 build，报告保留路径/hash。

报告区分 `PASS / FAIL / SETUP_ERROR / SKIP / NOT_SUPPORTED / UNKNOWN`；必需设备缺失是 SETUP_ERROR，不是可选跳过。测试模式另外标为 `software_mock / rtl_sim / hardware_local / hardware_board_pair / native_interop`。

性能证据必须同时标明计时来源 `rtl_cycle / hardware_tick / host_wallclock`。有用吞吐按 `payload_bytes×8×timer_hz/(delta_tick×10^9)` 得 Gbit/s；GiB/s 按 `payload_bytes×timer_hz/(delta_tick×2^30)`。delta_tick=0、计时无效或计数溢出时不生成伪造性能值。

## 4. 完成条件

测试壳只有在 CLI 经真实控制库、管理接口和真实壳 RTL 完成 E01—E05 后，才算形成可用于上板的调试闭环；软件 mock 或参考模型单独通过不够。上板后用同样命令复测，再扩大到压力和双板。

IP Core 的标准协议验收继续使用独立协议证据，不因壳、驱动或 CLI 可运行而自动通过。平台基础验证由 HIFM 提供，壳/CLI 自己的端到端测试仍由本项目承担。

## HIFM 复用后的验收范围

仅验证 UALink 业务对既有基座的接入：在两组不同的 CSR/DDR 基址下，相同相对 offset 和测试向量结果一致；越界请求不落入 HIFM 其他资源；停止/复位只作用于本验证业务。已有 PCIe/DDR/寄存器访问引擎和内核驱动本身的基础验收继续由 HIFM 负责。

## 原有光口与管理通道的联合验收

先证明 HIFM 管理通道可读写 UALink 寄存器及 DDR buffer（首尾、偏移、越界拒绝）；随后验证原有光口的 UALink 业务连接，记录端口、模块/线缆、速率、时钟/复位、链路状态和错误计数。最后双端执行 buffer 初始化、经光口 WRITE/READ、完成确认和管理通道读回比对，覆盖双向、背压、断链及重连。近端环回和片内 local_pair 不替代板间光口验收；开发承载通过不推导标准 PHY 互通。

## Buffer / 光口 Review 新增验收（待实现）

| ID | 场景 | 期望与证据 |
|---|---|---|
| BO01 | 本地测试不发流、远端持续访问 target | target 授权独立有效；本地 IDLE 不能让管理准备覆盖远端写入 |
| BO02 | 管理与远端同时写 staged/expected/target，含绕过 CLI 的入口 | 活动区管理写拒绝；远端仅可访问 target aperture；越界、下溢、溢出无内存副作用 |
| BO03 | staged 预取延迟、分拍返回、读错及预取后尝试改写 | 首笔发流前冻结完整数据，预取失败零发流；运行期源不可变；READ 不隐式回存 |
| BO04 | DDR 最大服务暂停、RX 线速尾流、CDC 高水位 | 授信/单元预留不超容量，无覆盖/静默丢弃；记录各 FIFO 实际峰值及对预算的余量 |
| BO05 | HIFM 读返回乱序/交错（若接口允许）、响应消费者暂停 | 每个 beat/last/error 归属正确事务，全部返回空间预留，路由未提前释放 |
| BO06 | abort/光口断链/业务 reset 后迟到 DDR 返回和旧帧 | 不串到新任务，不复用仍被引用的槽/区域，无法确认者 UNKNOWN；不复位 HIFM 基座 |
| BO07 | 两端同时拥塞、TX 暂停、控制队列竞争 | 响应/credit/ACK/恢复控制保持进展；不能仅以数据发生器停下来判定无死锁 |
| BO08 | 光口 MTU/单元边界、坏帧、截断、重放、重连 | 整单元合法交付，损坏/重复不重复副作用；丢弃不伪造 ACK；旧链路未隔离前不得重新授权 |
| BO09 | ADD64 与重叠 WRITE/READ，插入管理访问 | 原子性或明确不支持；所有可达 master 被纳入互斥，不用两个独立 DDR 请求证明原子 |
| BO10 | 双向业务及管理争用、长传输 | 按实际 DDR 读写工作量/有效光口速率核对预算；无饥饿，名义端口速率不作为实测 goodput |

这些用例尚未执行；已有 21 项 Python 模型测试没有真实 DDR/CDC/光口，不覆盖本节验收。详见 [Buffer 与光口合同](../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)。

## 光口新增子系统的独立验收

HIFM 尚未使用光口，本项目先验证新增控制器/IP、SerDes/PCS/FEC 对接、光口时钟复位、CDC、收发缓冲及管理状态/计数，再接 UALink Core。保存实际 IP/参数/约束、模块与线缆、锁定状态、环回和双板独立模式收发、错误及重连记录。独立光口测试可与 Core 开发并行；随后执行 BO01—BO10 联合验收。全部增量作为后续 HIFM 合入交付，不要求 HIFM 先实现光口功能。

## 接口时序门槛

新增接口执行 [T01—T08 时序合同](../interfaces/INTERFACE_TIMING_CONTRACT.md)：功能验收需加入完整 register-slice/弹性缓冲后的背压、数据/tag/last 对齐和信用容量测试；时序验收需同版本集成 post-route setup/hold、约束完整性及 CDC/RDC 证据。零逻辑级短路径、高扇出 CE/地址、RAM EN/读出/合法时钟路径均在覆盖内。所有实际报告当前待实现，旧模型/100 MHz smoke 结果不替代。

## 逐级开放回归

按 [U0—U6](../../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/INCREMENTAL_TIMING_BRINGUP.md) 保留最后通过基线和每次新增模块的失败证据。存储映射验证需覆盖空队首首次写、出入同拍转发、满/空/停顿、tag/last 对齐、SRL/FF 的 CE 与初始化、各域 reset 释放。控制全局 CDC/总线偏斜与未约束路径逐版核对；完整阶段 post-route 未通过，不叠加下一功能掩盖原因。当前这些新增验证尚未执行。

## Fullreview新增合同验收（FRV-01—09，尚未执行RTL）

| ID | 输入/触发 | 必须观察到的行为 |
|---|---|---|
| FRV-01 | READ无wdata；ADD64低8B operand；tag=N/重复tag；尾BE/last错 | READ不等数据；ADD64读旧值；无效tag不接受；畸形已接受请求一次错误结束，无新副作用 |
| FRV-02 | 不运行本地job，只OPEN/CLOSE target；本地job先结束 | v0.4独立命令/状态/pending可观察；job ACK不隐式撤销/重开target，旧ABI拒绝 |
| FRV-03 | 双端不等量任务、已授信/排队请求，正常停止与故障强关 | 正常先双端停源并服务在途，再关闭；不能靠ready=0静默卡住。故障无可靠拒绝/隔离即UNKNOWN，不重新授权 |
| FRV-04 | 地址低6位63、长度256；4KiB边界；稀疏BE；子读/写末尾错误 | 5个原生字拆分/紧凑重组，邻字节不改；整个物理读足迹已授权；错误读不先发布成功前缀；子写不承诺回滚 |
| FRV-05 | SUBMIT后修改span/peer/timeout；目的域停钟；命令pending再次写 | VALIDATE/PREPARED也拒绝覆盖，完整配置不撕裂；序号在owner处理后更新，超时不自动重发 |
| FRV-06 | WRITE响应OK但故意损坏目标；verify=0；ADD64旧值集正确但最终值错 | job和workflow分开：WRITE verified_bytes=0，独立读回错则整体FAIL；未verify不声称数据正确；最终原子值错误不PASS |
| FRV-07 | pool=4授信4，收2、释放1；同拍授信/到达/释放 | 授信后free=0；到达只granted→occupied；不借未到达授信、不重复扣/退；四项和恒等capacity |
| FRV-08 | 按图核对TX/RX、命令/结果/快照、DDR客户端与返回 | 独立数据方向和正确返回归属；图中没有TX经过RX的虚假串行链，也没有广播返回 |
| FRV-09 | core/optical异步时钟、光口样本延迟、缺区间元数据 | 只声明各域样本内部一致；不以单core tick宣称同时刻/误码率；无有效合同的FEC valid-mask=0 |

这些是未来执行的验收要求，不把本次规格算例或文档检查记为RTL通过。全量标准profile仍依OI-01—06冻结。

## 编码准入新增验收 CRV-01—06（全部NOT_RUN实现）

| ID | 触发与独立预期 |
|---|---|
| CRV-01 | 128B写早last/尾拍缺last，消费预定2拍后一次错误、零执行；错tag/无头/缺beat故障或有界等待后隔离，不将下一笔当余拍继续执行 |
| CRV-02 | 两笔读响应乱序允许，但同笔多拍不交织；非法tag/通道/重复响应不得计completed或释放别人的槽；wrsp/rdata不同tag同拍可推进 |
| CRV-03 | 验证阶段无首笔、无ready的offer、drain超时、tick回绕和core停钟；超时不撤valid，不确认收束不发布可回收终态；迟到不改已发布结果，ACK后旧引用阻止新SUBMIT |
| CRV-04 | 短尾首错窗口、同事务多处错、同拍多tag错、原子集合错、count×len溢出和计数饱和；软硬件精确一致，未知/溢出不得PASS |
| CRV-05 | 每个构建核对开工表/参数/能力；未知codec/光口/HIFM项不生成占位生产端口或常量ready；首批叶子通过不升级完整U阶段状态 |
| CRV-06 | 新克隆执行入库检查器；不依赖/tmp/build的历史输入或兄弟STD/HIFM仓库来伪报当前静态检查通过；外部依赖单列 |

工程输入违约发生关联丢失时，以接口§9故障隔离为准；此前FRV-01“一次错误结束”仅适用于能安全确定头与有限剩余拍数的错误，不承诺错tag/缺拍也能自动重新同步。实现验收须观察真实RTL，不以当前规格算例替代。
