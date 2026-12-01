# P1 调试寄存器草案

日期：2026-12-01。项目私有 4 KiB 管理窗口，32-bit word、小端、4-byte 对齐。不属于 UALink Manageability 标准，也未绑定 PCIe BAR 或 HIFM ABI。当前仅定义，尚未实现 RTL/驱动。

壳架构更新：此表作为核心**逻辑诊断视图**，由壳适配器投影到完整管理窗口的 `0x1000—0x1FFF`。IP Core 只导出配置/状态/事件，不因此内置 MMIO。完整壳窗口、测试任务和主机接口见 [壳 HW/SW ABI](SHELL_HW_SW_ABI.md)；本表 offset 需加该子窗口 base，不能当作完整壳地址直接写入。

## 访问规则

- 控制寄存器完整写入采用平台总线 byte strobe；保留位写 0、读 0。未定义或未对齐地址返回总线错误，不能误触发控制。
- 配置仅在 DISABLED 时允许修改；ACTIVE/INITIALIZING/DRAINING/FAULT 下对配置的写入返回错误。诊断快照和显式清错有独立允许条件。
- 64-bit 统计计数器饱和计数并设置溢出标志；计数语义明确事件和方向，不按每周期 valid 重复计数。
- SNAPSHOT 请求跨域锁存所有统计与时间戳；忙时拒绝新请求。SNAPSHOT_ID 更新后读取缓存，低/高 word 来自同一快照。
- 清计数不清首错；首错显式清除。仅在 DISABLED/FAULT 下允许清首错，避免运行中覆盖诊断；同周期故障优先于清除，不静默丢错。
- SOFT_RESET 为协调请求，先停止准入并处理跨域握手。不能解释为远端回滚；不包含自动重发业务。

## 控制与状态

| offset | 名称 | 访问 | 内容 |
|---:|---|---|---|
| 0x000 | DESIGN_ID | RO | P1 架构标识候选 0x55414C31；与 P0 smoke 0x55414C30 区分 |
| 0x004 | ABI_VERSION | RO | 草案 0x00010000；部署前冻结 |
| 0x008 | CAPABILITIES | RO | 构建实际支持的功能；位定义随 feature matrix 冻结，不由软件写成“标准兼容” |
| 0x00C | CONTROL | RW/W1P | bit0 enable；bit1 soft_reset_request 脉冲；其余保留 |
| 0x010 | CORE_STATE | RO | 0 DISABLED、1 INITIALIZING、2 ACTIVE、3 DRAINING、4 FAULT |
| 0x014 | BUILD_MODE | RO | 0 片内模型、1 开发承载、2 标准 PHY 构建；模式值不等于验收通过 |
| 0x018 | READY_STATUS | RO | bit0 clock_ready、1 reset_done、2 protocol_init_done、3 credit_init_done、4 link_ready |
| 0x01C | STICKY_STATUS | RO | bit0 fault、1 stats_overflow、2 unresolved_transactions、3 first_error_valid |
| 0x020 | TIMER_HZ | RO | 核心时间计数频率，由真实平台构建填入 |
| 0x024 | OUTSTANDING_LIMIT | RW | 本地准入上限，不代表标准 tag 或信用最大值 |
| 0x028 | DRAIN_TIMEOUT_US | RW | 工程控制超时；不是规范 DL timer |
| 0x040 | SNAPSHOT_REQUEST | W1P | bit0 请求一致性快照 |
| 0x044 | SNAPSHOT_ID | RO | 每次快照完成递增，支持前后比较 |
| 0x048/0x04C | SNAPSHOT_TIME_LO/HI | RO | 一次快照锁存的 64-bit tick |
| 0x050 | DIAG_COMMAND | W1P | bit0 clear_stats、bit1 clear_first_error；按访问规则限制 |
| 0x054 | DIAG_STATUS | RO | bit0 snapshot_busy、bit1 reset_busy、bit2 drain_busy |

## 首错锁存

| offset | 名称 | 语义 |
|---:|---|---|
| 0x080 | FIRST_ERROR_CODE | 项目错误枚举：配置、资源越界、关联、完整性、重放、存储、链路；非标准响应编码 |
| 0x084 | FIRST_ERROR_LOCAL_TAG | 对应本地 tag；无事务关联时以有效位标记，不伪造 tag |
| 0x088/0x08C | FIRST_ERROR_TIME_LO/HI | 同一次错误的时间戳 |
| 0x090 | FIRST_ERROR_CONTEXT_VALID | 指明 tag/sequence/address 等哪些上下文实际有效 |
| 0x094 | FIRST_ERROR_CORE_STATE | 故障发生前的核心状态 |
| 0x098/0x09C | FIRST_ERROR_ADDRESS_LO/HI | 可取得时记录地址；不要求所有协议错误都有地址 |

更宽的标准序号、VC/端口与错误上下文在正式字段冻结后扩展到保留区域；不先填入猜测的宽度。

## 快照统计区

以下每项 64-bit，base 为低 word，base+4 为高 word：

| base | 名称 | 计数事件 |
|---:|---|---|
| 0x100 | APP_REQUEST_ACCEPTED | 应用请求握手一次 |
| 0x108 | REMOTE_REQUEST_ACCEPTED | Completer 收到完整、可交付的请求一次 |
| 0x110 | MEMORY_COMMITTED | 实际存储完成/可见事件一次 |
| 0x118 | APP_RESPONSE_CONSUMED | 应用消费完整响应一次 |
| 0x120 | TX_PAYLOAD_BYTES | 发送的有效业务 payload，重放不重复加 |
| 0x128 | RX_PAYLOAD_BYTES | 上交的有效业务 payload，损坏/重复不加 |
| 0x130 | REPLAY_UNITS | 真正重发的单元数 |
| 0x138 | INTEGRITY_ERRORS | 被实际完整性检查拒绝的单元；FEC 与 CRC 需分项时扩展 |
| 0x140 | ADMISSION_STALL_CYCLES | 存在有效请求但资源不足的周期数 |
| 0x148 | RESPONSE_STALL_CYCLES | 存在完成但应用不接收的周期数 |
| 0x150 | LINK_FAULTS | link-ready→fault 事件数 |
| 0x158 | UNRESOLVED_ON_RESET | 因复位而没有可靠完整结果的事务数 |

0x200 起保留各 class/VC 的 free/allocated/high-water 快照；对应正式配置后分配，当前不把 Python 单 pool 的两个计数直接映射为完整 TL 信用实现。

管理接口测试进入 P2：非法地址/写使能、忙时写配置、脉冲重复触发、快照跨域、计数溢出、首错与清除同周期、复位后的可观测状态。P1 模型没有寄存器仿真，不将这些定义写成已测试功能。
