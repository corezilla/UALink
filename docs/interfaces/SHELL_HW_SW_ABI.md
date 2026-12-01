# 调试测试壳 HW/SW ABI v0.4

日期：2026-12-01。文档版 v0.4，候选 ABI 1.4。状态：工程草案，尚未实现或部署；不属于 UALink 标准协议。对应 [软硬件总架构](../architecture/DEBUG_TEST_SHELL_ARCHITECTURE.md)。

Buffer 与光口细化以 [协作合同](BUFFER_AND_OPTICAL_CONTRACT.md) 为准：DDR 业务区与片内协议缓冲分开；明确管理/远端所有权、staged 预取、完成路由与不可暂停 RX 的容量边界。

## 1. 地址空间与兼容检查

UALink 相对寄存器窗口候选 8 KiB，映射在 HIFM 已有寄存器地址域内；所有地址为 `UALINK_CSR_BASE + offset`。寄存器读写、管理总线/分发、PCIe/DMA 与 DDR 接口全部复用 HIFM，不建立新平台。实际基址由 HIFM 分配，见 [资源绑定](hifm/RESOURCE_BINDING.md)。

| 相对窗口 | 内容 | 实现归属 |
|---|---|---|
| 0x0000—0x0FFF | UALink 验证业务控制、mailbox、快照、注入；数据访问复用 HIFM | HIFM 寄存器机制中的 UALink 字段 |
| 0x1000—0x1FFF | 核心逻辑诊断视图，沿用 P1 草案的相对 offset | 壳中的核心配置/状态适配器；不在 IP Core 内集成 PCIe/AXI-Lite |

机器可读定义见 [shell_abi_v0_4.json](../../sw/abi/shell_abi_v0_4.json)。CLI/库/RTL 测试应从此描述生成常量和布局断言，避免三份手工 offset 漂移。

软件先检查 SHELL_ID=`0x55415331`、ABI_VERSION=`0x00010004`、CSR_BYTES、描述符/结果长度与实际资源长度。当前按精确版本匹配；不兼容时拒绝写操作，不能靠试读几个相似寄存器继续运行。后续兼容规则另行冻结。

## 2. 壳寄存器

以下 offset 均相对管理窗口起点。未列地址为保留；非法、未对齐和不支持的写入返回总线错误或明确拒绝状态。

| offset | 名称 | 访问 | 语义 |
|---:|---|---|---|
| 0x000 | SHELL_ID | RO | 壳标识 |
| 0x004 | ABI_VERSION | RO | 壳 ABI，不代替 UALink 协议版本 |
| 0x008/0x00C | CAPABILITIES_LO/HI | RO | 实际构建能力，不由软件置位 |
| 0x010 | CORE_ID | RO | 核心设计身份 |
| 0x014 | CORE_API_VERSION | RO | 核心配置/状态语义版本 |
| 0x018 | BUILD_MODE | RO | 0 local_pair、1 board_pair 开发承载、2 native_peer；不表示认证 |
| 0x01C | SHELL_STATE | RO | 0 IDLE、1 VALIDATE、2 PREPARED、3 RUNNING、4 DRAINING、5 RESULT_HELD、6 FAULT |
| 0x020 | CORE_STATE | RO | P1 核心管理状态，不是标准 DL FSM 编码 |
| 0x024 | LINK_STATUS | RO | 平台/核心实际 ready/fault；位定义在绑定时按能力补齐 |
| 0x028 | TIMER_HZ | RO | 计时器真实频率，0 表示不可换算时间 |
| 0x02C | STICKY_STATUS | RO | bit0 fault、1 counter_overflow、2 unknown_result、3 first_error_valid |
| 0x030 | CONTROL | RW/W1P | bit0 enable，bit1 drain_request，bit2 reset_request |
| 0x034 | LAST_COMMAND_STATUS | RO | 命令被接受或拒绝及错误分类，不等同于写总线完成 |
| 0x038/0x03C | BUILD_ID_LO/HI | RO | 构建指纹前缀；报告仍保存完整来源/镜像 hash |
| 0x040 | SNAPSHOT_REQUEST | W1P | bit0 请求全局一致性快照 |
| 0x044 | SNAPSHOT_ID | RO | 快照完成递增 |
| 0x048/0x04C | SNAPSHOT_TICK_LO/HI | RO | 锁存 tick |
| 0x050 | DIAG_COMMAND | W1P | bit0 clear_stats，bit1 clear_first_error |
| 0x054 | DIAG_STATUS | RO | bit0 snapshot_busy，bit1 reset_busy，bit2 drain_busy |
| 0x058 | IRQ_STATUS | RO/W1C | 事件 pending，只有能力支持时使用 |
| 0x05C | IRQ_ENABLE | RW | 结果、错误、快照完成事件使能 |
| 0x060 | CORE_OUTSTANDING | RO | 核心尚未解决的事务量 |
| 0x064 | CORE_REPLAY_PENDING | RO | 尚未确认的重放资源量 |
| 0x068 | TEST_REGION_TRANSFER_PENDING | RO | 仅本次 UALink 测试区/请求相关的 HIFM 搬运量；不是全设备 DMA |
| 0x06C | COMMAND_SEQUENCE | RO | 每次控制命令被处理后递增，包括拒绝 |
| 0x070 | CSR_BYTES | RO | 8192 或实际兼容扩展长度 |
| 0x074 | DESCRIPTOR_BYTES | RO | 64 |
| 0x078 | RESULT_BYTES | RO | 128 |
| 0x07C | MAX_TRANSFER_BYTES | RO | 构建实际支持上限，候选 256 |
| 0x080 | MAX_OUTSTANDING | RO | 构建实际限制，候选 128 |
| 0x088/0x08C | SNAPSHOT_VALID_MASK_LO/HI | RO | 按统计槽标记实际支持项，不支持项不能解释为测得零错误 |
| 0x090/0x094 | FAULT_SUPPORTED_PAIRS_LO/HI | RO | 已实现注入 hook 的公开支持表索引，由构建发布 |
| 0x100 | JOB_COMMAND | W1P | bit0 submit、bit1 abort、bit2 ack_result；一次只允许一种 |
| 0x104 | JOB_STATE | RO | 本次测试状态，与 SHELL_STATE 对应 |
| 0x108 | RESULT_SEQUENCE | RO | 新结果锁存时递增 |
| 0x10C | JOB_REJECT_CODE | RO | 描述符、状态、能力、范围等拒绝原因 |
| 0x110/0x114 | REMOTE_SPAN_LO/HI | RW | 目标测试地址窗口长度；只允许静止时配置 |
| 0x118/0x11C | LOCAL_WINDOW_BYTES_LO/HI | RO | HIFM 分配的独立 UALink DDR 区长度 |
| 0x120 | PEER_HANDLE | RW | 项目对端配置句柄，由 adapter 映射到协议身份，不是标准位域 |
| 0x124 | DRAIN_TIMEOUT_US | RW | 工程停止等待期限，不是标准 DL timer |
| 0x128 | TARGET_COMMAND | W1P | bit0 OPEN、bit1 CLOSE，一次一种；需TARGET_LEASE_CONTROL能力 |
| 0x12C | TARGET_STATUS | RO | bit0 OPEN、1 CLOSING、2 LOCAL_IDLE、3 QUARANTINED；非全链路quiesce证明 |
| 0x130 | TARGET_PENDING | RO | 本地target已接受但完整响应未消费的请求数，含错误响应 |
| 0x300—0x32F | FAULT_CONTROL | 按下节 | 有限故障规则 |
| 0x400—0x43F | TEST_DESCRIPTOR | RW | 64 B shadow mailbox |
| 0x480—0x4FF | TEST_RESULT | RO | 128 B 锁存结果 |
| 0x500—0x5FF | SNAPSHOT_COUNTERS | RO | 一次快照的 64-bit 统计；不直接读活计数器 |

从SUBMIT被接纳为待处理命令起，配置/描述符及被引用测试区禁止修改，覆盖VALIDATE/PREPARED/RUNNING/DRAINING；拒绝处理完成或ACK_RESULT后才解锁。DDR 访问限制须在 HIFM 实际资源入口生效，不能只在 CLI 中检查；peer-target 的授权与收束还需独立于本地运行状态。RESULT_HELD 允许只读结果和诊断，未 ack_result 前拒绝下一次 submit；准备下一次数据前需显式消费旧结果。计数器清除不清首错，故障与清除同周期优先保存新故障。

核心视图中的 snapshot/清错控制映射到同一壳握手机制，不能分别清零两套统计。核心 reset/config 写入同样受壳状态约束，不能绕过活动测试保护。软件正常路径只使用壳 API，不对核心视图实施盲写。

## 3. 64 B 描述符

以 byte offset 定义序列化，不直接依赖编译器 struct padding。库使用显式小端编码，C/RTL 均做长度/offset 断言。

| byte | 字段 | 类型 | 语义 |
|---:|---|---|---|
| 0 | format_version | u16 | 1 |
| 2 | descriptor_bytes | u16 | 64 |
| 4 | operation | u16 | 项目枚举：1 READ、2 WRITE、3 ADD64、0x100 LOCAL_RAM_BIST；不是 UALink opcode |
| 6 | flags | u16 | bit0 verify、bit1 stop_on_first_error、bit2 use_staged_payload；其余为 0 |
| 8 | run_id | u64 | 主机指定的本次测试标识，不进入协议报文 |
| 16 | remote_address | u64 | 对端测试窗口起始地址 |
| 24 | local_offset | u64 | 本地 UALink DDR 窗口偏移；所指范围须落在绑定的 staged/expected 子区 |
| 32 | transaction_count | u64 | 有限且大于 0 |
| 40 | transfer_bytes | u32 | 单笔长度，受核心/测试构建能力限制 |
| 44 | seed | u32 | 模式 seed；不凭 seed 代替目标初始化 |
| 48 | max_outstanding | u16 | 不超过实际能力 |
| 50 | pattern_id | u16 | 0 固定字节、1 递增字节、2 地址相关；算法须以向量冻结 |
| 52 | timeout_us | u32 | 有限硬件测试 watchdog；不是规范协议超时 |
| 56 | atomic_operand | u64 | ADD64 操作数，其他操作为 0 |

READ/WRITE 地址生成候选规则：`remote_address + (i mod floor(remote_span/transfer_bytes)) × transfer_bytes`；实际合法长度/对齐按核心 profile 验证。禁止 span 小于单笔、64-bit 加法溢出或跨出声明范围。local_offset 的读写/取样范围也必须单独验证；offset 必须先检查不大于区域长度，再进行减法范围检查。

ADD64 要求 8 B 自然对齐、transfer_bytes=8，操作数固定；并发对同一地址时校验每个返回旧值和最终总值，不能依赖完成顺序推断执行顺序。LOCAL_RAM_BIST 明确绕过协议核，不能作为 UALink 事务测试通过。

首版 ADD64 测试范围为固定目标地址、operand=1、count≤4096、初值+count 不回绕。初始期望值由本地 staged window 的前 8 B 提供，runner 负责先将远端初始化为同值。校验器以返回旧值减初值为 bitmap 索引，检测越界/重复/缺失，不假定响应顺序；最终内存值再由独立 READ 校验。其他 operand/回绕等用例暂返回 NOT_SUPPORTED，不能因为 IP Core 能发操作就声称壳已支持对应验证。

READ/WRITE 使用 staged_payload 时，每笔重复本地 local_offset 处的 transfer_bytes，READ 的 verify 用它作为期望；不使用 staged_payload 时按模式计算每个逻辑地址字节。ADD64 中 staged window 保存上述初值，不作为线上操作数。所有 staged/expected 数据先经 HIFM 业务读口完整预取到片内冻结块，成功后才允许发出事务。READ 返回在线校验，不隐式写入 local_offset；首版不支持完整 READ capture。

模式公式在本壳草案中固定为：ID0=`seed & 255`；ID1=`(seed + (a - remote_address)) & 255`；ID2=`xor(all 8 bytes of a, all 4 bytes of seed)`，a 为当前逻辑测试地址。手工例：base=0x1000、seed=7、8 B 时，ID0=`0707070707070707`，ID1=`0708090a0b0c0d0e`，ID2=`1716151413121110`。这些是壳测试模式，不是 UALink 的 PRBS/CRC 定义。

SUBMIT 接受时锁存完整有效配置：64 B mailbox、REMOTE_SPAN、PEER_HANDLE、DRAIN_TIMEOUT_US及已验证静态资源绑定。跨域采用源保持到目的owner应答的完整邮箱；管理侧影子与核心侧活动配置各自唯一写者。接受后修改 shadow 不得影响运行；首版直接拒绝运行期间的 shadow 写入。库记录 COMMAND_SEQUENCE，执行有序 doorbell 后检查命令处理结果，不能以 MMIO 写返回当作命令已经接受。

壳对 shadow 的 64 个 byte 逐字节记录写入有效位，受实际 byte strobe 控制；SUBMIT 要求全部 byte 已写齐，否则 FORMAT 拒绝。每次 SUBMIT 被处理后清除该有效掩码，下一次必须完整重写，不能借旧字段凑成一个新描述符。run_id 由主机在测试会话内唯一分配；显式接管已有任务才复用其 ID，不由 FPGA 建立通用历史任务表。

## 4. 128 B 结果

| byte | 字段 | 类型 | 语义 |
|---:|---|---|---|
| 0 | format_version | u16 | 1 |
| 2 | result_bytes | u16 | 128 |
| 4 | status | u32 | 1 PASS、2 FAIL、3 TIMEOUT_UNKNOWN、4 ABORTED、5 FAULT、6 NOT_SUPPORTED |
| 8 | run_id | u64 | 原样返回锁存值 |
| 16 | issued | u64 | 实际被核心接受的请求数 |
| 24 | completed | u64 | 已收到完整结果并由校验器处理的请求数 |
| 32 | verified_bytes | u64 | 实际校验的数据量，不等于发送线速字节数 |
| 40 | mismatch_count | u64 | 校验失败次数，饱和计数 |
| 48 | start_tick | u64 | 第一笔请求实际接受；没有发出时有效位清除 |
| 56 | end_tick | u64 | 最后一次本任务完成/停止事件 |
| 64 | first_error_address | u64 | 首错地址，有效性由 flags 指示 |
| 72 | first_error_local_tag | u32 | 本地 tag；不假定标准 tag 宽度 |
| 76 | error_code | u32 | 壳错误分类，非标准响应码 |
| 80 | expected_low64 | u64 | 从首错字节起最多8B期望值，短尾高位填0；有效长度按§10重建 |
| 88 | actual_low64 | u64 | 对应实际字节窗口，短尾高位填0 |
| 96 | unresolved_count | u64 | 可能已提交但没有可靠完整结果的数量 |
| 104 | tx_payload_bytes | u64 | 有效业务发送，不重复统计重放 |
| 112 | rx_payload_bytes | u64 | 有效业务接收，不重复统计重放 |
| 120 | flags | u32 | bit0 时间有效、1 地址有效、2 tag 有效、3 比对值有效、4 DMA 已 quiesced |
| 124 | reserved | u32 | 0 |

PASS只表示该job声明范围完成且无未解决事务、本job相关搬运不再引用主机缓冲。READ verify需独立比对有效返回字节；WRITE job只验证确定完成，verified_bytes=0，不能证明目标payload正确；ADD64 bitmap仅证明返回旧值集合，最终值另读回。runner只有在所有必需阶段（包括WRITE独立读回比对/原子最终值）通过后才发布工作流data_integrity=PASS。verify=0只可报告completion/measurement范围，不声称数据校验通过；只读info成功也不是测试PASS。

ABORTED 只用于已停止且已接受事务均有可靠结果的情况；unresolved_count>0 时优先报告 TIMEOUT_UNKNOWN，并在 error_code/首错保留导致停止的故障原因。已成功提交任务后设备失联，库的 wait 结果同样为 UNKNOWN，不能按“设备不存在”推断未执行；普通 info/open 失败仍使用设备 I/O 错误分类。

读取流程：等待 RESULT_SEQUENCE 更新且 RESULT_HELD，核对 run_id，复制完整结果，前后再读序号保证一致，然后显式 ACK_RESULT。结果未消费不得被下一运行覆盖。

任务完成不强制等于全核心 replay 为空；ACK 丢失时 replay 可仍持有自己的副本。变更传输模式、复位或重新绑定平台则需要完整 quiesce，不能只看 completed==issued。

## 5. 故障规则与快照

0x300 domain、0x304 kind、0x308/0x30C after_units、0x310 count、0x314 bit_index；0x318 arm/disarm，0x31C state，0x320/0x324 实际注入次数，0x328/0x32C 最后触发位置。

首版只允许一个有限规则，count>0，arm 前确认域/类型已实现。候选域为 APP、DL 边界、开发承载、平台 PHY；候选类型为指定位置改位、丢弃单元、抑制确认、有限背压。支持矩阵随实际 hook 发布，不承诺所有交叉组合。读出 arming 不代表已注入；必须检查实际次数及对应错误/恢复统计。停止、结果锁存或复位后自动 disarm。

域编码为 0 APP、1 DL_BOUNDARY、2 DEV_TRANSPORT、3 PLATFORM_PHY；类型为 0 FLIP_BIT、1 DROP_UNIT、2 SUPPRESS_ACK、3 BACKPRESSURE。FAULT_DOMAIN 低 8 bit 为域，bit8 为方向（0 TX、1 RX），其他为 0；支持位索引为 `direction×16 + domain×4 + kind`。after_units 从 arm 后选定接口的可匹配单元开始计数，0 表示第一个；BACKPRESSURE 的 count 为周期数，其余为注入单元数，报告必须带 kind/单位。

快照覆盖壳运行和核心适配器统计；通过跨域请求/应答锁存，不做逐 bit 同步。v0.4的tick/frequency界定核心域一致快照；其他时钟域通过握手取得的样本不宣称同一物理时刻。没有可核对样本区间/有效性合同的FEC统计valid-mask置0，不用单个core tick计算跨域误码率或同时刻守恒。计数器单位、握手计数点、重放是否计入 payload 由字段固定，不能在 CLI 端靠名称猜测。

0x500 起每槽 8 B，依次为 issued、completed、tx_payload_bytes、rx_payload_bytes、verified_bytes、mismatch_count、replay_units、integrity_errors、admission_stall_cycles、response_stall_cycles、unresolved_on_reset、injected_units、tx_total_units、rx_total_units、fec_corrected、fec_uncorrectable、active_ticks、link_faults、outstanding_high_water。未实现统计的 valid-mask 位为 0；全部计数饱和并报告溢出。

LAST_COMMAND_STATUS 的低 16 bit 为 0 NONE、1 ACCEPTED、2 REJECTED；高 16 bit 为原因码。拒绝码为 1 FORMAT、2 FLAGS、3 NOT_SUPPORTED、4 LENGTH、5 RANGE、6 BUSY、7 CORE_NOT_READY、8 RESOURCE、9 TIMEOUT_CONFIG。JOB_REJECT_CODE 保存最近一次测试提交的原因。命令处理序号与接收总线应答分开，软件必须检查实际处理状态。

## 6. 既有 HIFM API 绑定、通知与退出

薄绑定层仅把既有 HIFM API 映射到 `open/close/query_resources/read32/write32/read_window/write_window/wait_event` 的测试调用语义，应用独立 CSR/DDR 基址与范围；不实现新的 read/write 引擎、DMA、ioctl 或内核驱动。DMA 收束直接消费 HIFM 服务对本次请求的完成状态。MMIO 顺序、DMA cache/mapping/同步由平台驱动和访问器保证，不用普通指针读写或 `volatile` 代替。

库/绑定层使用 HIFM 现有设备访问/资源同步机制串行化本测试命令：短锁覆盖状态/run_id 检查、完整 shadow 写入、doorbell 和命令接受读回；等待长任务完成时释放短锁，诊断请求仍可推进。不能只用单进程线程锁保护全局 COMMAND_SEQUENCE/LAST_COMMAND_STATUS。活动槽和 RESULT_HELD 另保护运行/结果，非所属运行的 abort/ack 必须在同一受保护命令事务中被拒绝。

clear_stats 仅在 IDLE、RESULT_HELD 或 FAULT 允许；clear_first_error 还要求核心 DISABLED/FAULT。清除后缓存快照不会伪装成新数据，需完成新 SNAPSHOT 再读取。测试 watchdog 需要有效计时服务；TIMER_HZ=0 时拒绝依赖 us watchdog/异步有界运行的配置。

首版可使用有界轮询；有 IRQ 能力后仍在同一 wait_event 合同中报告事件，并按状态/序号确认结果，不能只因中断到了就返回 PASS。

默认 `test run` 同步等待、取结果和清理。`--async` 仅允许有界、仅使用板上窗口且没有依赖当前进程主机 DMA 缓冲的任务；退出前确认提交成功，后续 wait/result/abort 必须带 run_id。活动测试与未消费结果由壳 BUSY/RESULT_HELD 保护，另一个进程不能覆盖它。

进程异常退出后，后继控制者先读取现有 run_id/状态，显式接管等待、停止或取结果，不自动重新提交。任何使用主机 DMA 缓冲的操作，必须由驱动保持映射直到确定停止；无法 quiesce 时报告故障并保留必需资源，不把 close 当作远端回滚。

控制 RESET 仅针对 UALink 核心/测试业务，不复位 HIFM PCIe、DDR 或寄存器基座，不清除壳中已锁存结果和首错；活动任务需先停止/收束，无法确认的结果锁存为 UNKNOWN，再按平台合同恢复。壳的掉电/硬复位会丢失片上状态，软件只能根据此前日志报告失联/未知，不能编造恢复成功。

## 7. CLI 退出码与结果分类

| exit | 含义 |
|---:|---|
| 0 | 信息命令成功，或测试按其声明范围 PASS |
| 2 | 命令参数/文件格式非法 |
| 3 | 设备不存在、访问失败或平台 I/O 错误 |
| 4 | ABI/窗口/构建不兼容 |
| 5 | BUSY、状态不允许或 run_id 不匹配 |
| 6 | 能力不支持 |
| 7 | 数据/协议测试 FAIL |
| 8 | 超时或提交结果 UNKNOWN |
| 9 | 已停止/中止 |
| 10 | 核心/平台 FAULT |

runner 对必需设备缺失记录 setup ERROR/FAIL；只有拓扑明确标为可选的设备/能力可 SKIP。没有标准 PHY 时，自定义承载功能可以 PASS，但对应标准互通用例不能 PASS。

## 8. HIFM 复用修订

v0.3 撤销尚未实现的独立 PIO portal/复制状态机，0x140—0x157 和 0x800—0xFFF 保留不使用。初始化、staged payload、目标数据和读回全部通过 HIFM 现有 DDR/主机访问接口；不再实现 PIO 命令。DMA/停止条件只涉及分配给本测试的资源，不阻塞其他 HIFM 搬运。原 v0.2 文件仅作为历史草案保留。

## 9. v0.4 target独立控制与命令交接

TARGET_COMMAND的OPEN/CLOSE和所有其他命令共用既有COMMAND_SEQUENCE/LAST_COMMAND_STATUS的串行处理合同，不新增HIFM机制。目标owner已处理后才更新序号/结果；总线写应答、命令暂存与owner生效不是同一事件。命令pending期间不接受另一有副作用命令覆盖；在进入单槽前被拒绝的写通过既有总线/访问拒绝返回，不改写pending命令的序号/结果。只有进入处理槽并完成owner处理（含确定拒绝）的命令才推进COMMAND_SEQUENCE；只读状态仍可访问。owner停钟/超时使结果未确认时，调用方保留原命令上下文并查询，不自动重发。

OPEN在协议初始化、静态target区/权限就绪、无旧引用/隔离未决时才成功；再次授权还须可信控制端确认双端旧请求排空或按profile完成链路隔离。它独立于本地JOB和Core enable，不会由SUBMIT/ACK隐式打开。CLOSE禁止新target内存副作用，保留接收/控制、已接受请求完成或确定错误响应能力；不能仅拉低ready丢弃已承诺请求。若正式profile不能完成安全拒绝/隔离，则不能标LOCAL_IDLE或重新授权，保持UNKNOWN/QUARANTINED。

LOCAL_IDLE仅在target owner已初始化且本地target请求、内存访问/返回和响应引用均为零时为1；reset/停钟未确认的采样不能以pending读0冒充LOCAL_IDLE。它不是对端已停止或DL replay清空的证据。CLOSING在关闭后仍有已接受事务时为1；QUARANTINED保留无法确定副作用/迟到返回的事实。TARGET_PENDING按target接受/完整响应消费增减，不按DDR已发命令计数。活动target的权限/边界不随本地JOB结束改变。

正常双端停机：先停双方发生器并保持target服务，等双方本地job在途完成；再各端CLOSE，等LOCAL_IDLE与本区其他引用清空，再管理读回。JOB abort/自然完成只处理本地job，不隐式关闭对端仍在用的target，也不等待无关远端工作。Core disable/reset/资源重绑必须另外通过target关闭、引用收束与必要DL/profile隔离门槛。

v0.3保留原文件为历史草案；旧客户端与v0.4精确版本不兼容，不试探性写新地址。新能力尚未实现时不得置位。光口专有配置字段仍未分配。

## 10. 编码冻结补充：计时、隔离和结果精确定义

以下补齐尚未实现的v0.4草案语义，寄存器/64B描述符/128B结果布局不变；v0.2/v0.3历史文件不改。机器常量由ABI JSON读取，本文语义对照 [编码准入](../operations/CODING_READINESS.md)，不借此宣布ABI已部署。

### 计时与停止

`timeout_us`和`DRAIN_TIMEOUT_US`必须非0，TIMER_HZ必须非0。阈值 `ticks=ceil(us×TIMER_HZ/1_000_000)`，用至少64bit无符号中间值计算，不用32bit乘法；要求1<=ticks<2^63，否则TIMEOUT_CONFIG拒绝。64bit单调tick按模2^64差值计算经过时间，达到阈值的沿到期；约束实际等待不超过半周期，不能用有符号绝对deadline比较处理回绕。计时域需持续运行；若core停钟不能继续保证硬件watchdog，此时管理访问仍可达，由主机有界等待报告UNKNOWN，不伪称已由硬件超时/停止。

job watchdog从core owner接受完整SUBMIT、进入VALIDATE时开始，包含验证后预取/等待准入与RUNNING，不由第一笔req_fire启动；无首笔仍可能超时。拒绝的命令不启动job。首次进入DRAINING时单独启动drain watchdog，后续abort/重复命令不能重置此计时；正常计时不因背压暂停。起止性能tick仍以结果字段定义为准，与watchdog起点不同。

超时只停止产生新的请求，不撤销已经公布但未握手的valid。仍有未握手offer时必须保留其数据、tag和预留；若无法在drain期限内握手或通过协调通道隔离确认其永不被接受，保持FAULT/不可回收，不能发布暗示该offer已安全消失的硬件终态结果。主机超时可以先返回UNKNOWN及实时诊断，缺少硬件结果时不得伪造128B结果。对已握手但结果未知的请求，可锁存TIMEOUT_UNKNOWN，保留原tag、返回路由和区引用。

RESULT_HELD的128B发布后不再被迟到响应修改。迟到事实只更新仍保留的本地占用/故障/诊断；ACK_RESULT仅消费结果槽，不解除隔离，也不清未完成路由。即使JOB状态回IDLE，仍有本地offer、UNKNOWN隔离、旧任务引用时SUBMIT拒绝RESOURCE；重新使用tag/DDR区还需原有target和链路隔离条件。禁止为了下一任务把未知槽或计数清零。

### 校验、首错与计数

`mismatch_count`为数据比对失败的**事务数**，一笔READ即使多个beat/字节不同也只加1；ADD64旧值重复/越界/缺失归为原子验证失败，使用ATOMIC_VERIFY而不增加普通字节mismatch_count。协议/内存非OK是另一错误分类，不伪装成字节差异。verify=0时verified_bytes/mismatch_count均0；开启verify时verified_bytes只统计实际执行比对的成功返回有效字节，包含被比对但值不匹配的字节；错误终止无数据字节不计。WRITE始终verified_bytes=0。

首错数据地址是该事务最低逻辑偏移处的不匹配字节地址；该事务收齐后才提交一次首错，跨事务按完整校验完成事件先到者优先，同拍按较小tag确定。expected_low64/actual_low64从该地址起按小端收录min(8,本事务末地址-首错地址+1)字节，余高字节填0。软件根据锁存描述符/地址生成规则求其事务内偏移与有效长度；描述符保持可读至ACK，库归档时连同完整配置保存。比对值有效flag仅用于普通字节比对且地址/长度可重建的情况；原子集合/协议/内存错误清此flag，不输出含义不明的“前8B”。地址/tag有效位各按是否确知独立设置。

result_error_codes及descriptor_flag_bits/result_flag_bits已登记在ABI JSON，未列flag位必须0。结果error_code工程枚举：0 NONE、1 DATA_MISMATCH、2 APP_CONTRACT、3 MEMORY_ERROR、4 ATOMIC_VERIFY、5 JOB_TIMEOUT、6 DRAIN_TIMEOUT、7 LINK_FAULT、8 COUNTER_OVERFLOW；不与命令reject码或app status8混用。首错只存一次，新故障优先同拍clear；出现更严重UNKNOWN仍保留最初原因，不用最终status反推首错。最终status优先序：未解决已发事务→TIMEOUT_UNKNOWN；否则硬件/通道FAULT→FAULT；否则测试超时/数据或确定操作错误/计数溢出→FAIL；否则主动停止且全部已发已收束→ABORTED；否则全部期望事务及本job引用收束才PASS。SUBMIT前不支持应拒绝；已接受job不能静默少做count后PASS。

VALIDATE检查`transaction_count>0`、1<=max_outstanding<=构建上限、合法flags/操作/长度/模式。保守要求`transaction_count×transfer_bytes<=2^64-1`，避免payload/校验字节计数先天溢出；按操作验证remote span、base+span-1不溢出、local子区及ADD64已有包络。运行期64bit统计饱和并置overflow，出现溢出不得PASS或发布有效吞吐。issued/completed只按真实事件增加，不能为凑count在超时补记；已发请求未知数至少与issued-completed及具体tag事实一致。
