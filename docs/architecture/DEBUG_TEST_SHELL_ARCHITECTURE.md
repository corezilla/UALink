# 独立 IP Core 与调试测试壳：软硬件架构

现行新增模块入口见 [总体设计](UALINK_SYSTEM_DESIGN.md)和[模块索引](../modules/README.md)。本文保留已有专题合同，复用HIFM的设计只引用原文，不定义原模块内部改动。

日期：2026-12-01。版本：工程设计 v0.4，待实现。本文补齐 P1 的板上测试及主机软件设计，不代表驱动、CLI 或测试壳已可运行。

Buffer 与光口细化以 [协作合同](../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md) 为准：DDR 业务区与片内协议缓冲分开；明确管理/远端所有权、staged 预取、完成路由与不可暂停 RX 的容量边界。

图示：[OmniGraffle 统一图册](UALink_System_Architecture_and_Flows.graffle)，画布 03 为总体架构、04 为 FPGA 壳、05 为主机软件；运行/异常/状态/验证路线见 06—09。对应 [PNG 索引](../assets/README.md)。

## 1. 交付边界

工程以 HIFM 为唯一基座。UALink 验证构建暂不实例化原业务模块，接入独立 UALink IP Core 和测试业务逻辑；原业务源码保留。PCIe/DMA、寄存器读写/分发、DDR/NoC、主机驱动及访问库全部复用 HIFM。决定见 [ADR-0002](decisions/ADR_0002_HIFM_BASE_BUSINESS_REPLACEMENT.md)。

最小调试闭环：管理通道读写 UALink 寄存器和独立 DDR buffer；UALink 核心通过原有光口收发板间数据。光口业务连接必须打通并验收，具体顺序见 [资源绑定与光口闭环](../interfaces/hifm/RESOURCE_BINDING.md#5-最小调试闭环与原有光口)。

| 层次 | 本项目职责 | 边界 |
|---|---|---|
| 独立 IP Core | UPLI/TL/DL、协议流控/重放、协议错误与本地接口 | 不依赖 PCIe BAR、Linux、CLI、测试描述符或 MA-X3 管脚 |
| UALink 验证业务/测试壳 | 独立寄存器字段、发生/校验、计时、注入和结果 | 使用 HIFM 现有读写与 DDR 服务；不新建平台 |
| HIFM 基座（复用） | 时钟/复位、PCIe/DMA、寄存器读写、DDR/NoC、JTAG 等已有平台服务 | 保持同一平台和构建机制，仅替换验证业务连接 |
| 光口子系统（本项目新增） | 控制器/IP 集成、SerDes、PCS/FEC 对接、专用时钟/复位、CDC/收发暂存、状态与错误统计 | 利用板上端口硬件；与 UALink 一起合入 HIFM，不假定 HIFM 已有光口通路 |
| 主机资源绑定（薄层） | 选择 HIFM 设备、UALink CSR/DDR 区，换算偏移 | 调用 HIFM 现有访问库/驱动，不实现新 MMIO/DMA 读写引擎 |
| 主机控制库 | ABI 检查、配置、提交/等待/停止、快照、错误与结果 | 统一供 CLI 和测试程序调用 |
| CLI 与测试框架 | 单项调试、自动化回归、压力/性能、报告和失败复现 | 同一条控制路径，不各自实现寄存器读写逻辑 |

独立核心的验收、壳的验收、软硬件端到端验收分别建立证据。当前已有 21 项测试只覆盖 P1 抽象事务/预算模型，不能作为驱动、CLI 或壳 RTL 已通过的证明。

## 2. 总体连接

```text
人工调试：ualctl              自动测试：ualtest / Python runner
               └──────────┬──────────┘
                  libualtest 控制库
               ABI / 状态 / 运行与结果
                          ↕
             HIFM 现有访问库（选择 UALink 资源）
                          ↕
            HIFM PCIe MMIO / DMA / 通知服务
                          ↕
                 HIFM 基座中的 UALink 验证业务
       ┌──────────────────┼─────────────────┐
  HIFM 寄存器字段      流量发生器与校验器      HIFM DDR 独立区
       └──────────────────┼─────────────────┘
                    核心应用接口
                          ↕
                  独立 UALink Core
                          ↕
              链路适配 / 有限故障注入 hook
                          ↕
         片内另一核心 / 现有光口对端 / 标准 UALink 对端
```

寄存器地址、任务和结果格式以 [壳 HW/SW ABI](../interfaces/SHELL_HW_SW_ABI.md) 为准；核心内部语义继续使用 [P1 核心接口合同](../interfaces/P1_INTERNAL_INTERFACES.md)。两者是不同接口。

## 3. FPGA 壳的模块

| 模块 | 输入/输出 | 行为与验收重点 |
|---|---|---|
| ualink_csr_fields | HIFM 现有寄存器分发 ↔ UALink 配置/状态 | 仅增加字段/mailbox 和业务状态连接，不重做读写总线/桥 |
| shell_run_ctrl | 固定描述符、submit/abort ↔ 状态/结果 | 单个活动测试；接受时原子锁存参数；新运行不得覆盖未取走结果 |
| shell_traffic_gen | 测试配置 ↔ 核心应用请求/数据 | 按 credit/ready 准入；受 outstanding 限制；用实际握手计数 |
| shell_scoreboard | 核心响应 ↔ 校验/首错 | 依据预先确定的期望值校验 tag、数据、长度和状态；首错锁存 |
| shell_memory_target | 核心 Completer ↔ HIFM 现有 DDR 读写口 | 仅业务请求/完成适配与独立区范围检查，不新建 DDR 控制器 |
| shell_snapshot | 计数/时钟域状态 ↔ 一致性快照 | 跨域握手、快照完成序号、饱和/溢出、清除竞态 |
| shell_fault_hook | 有限注入规则 ↔ 指定接口 | 域/位置/次数明确；缺少 hook 时不支持；停止/复位自动解除 |
| shell_transport_select | 核心链路边界 ↔ 已构建通道 | 选择能力由构建决定；仅 quiesced 时允许适用切换 |

这些模块名是拟实现边界，不表示已有源代码。核心只导出必要配置/状态/事件，寄存器字段接入 HIFM 已有读写/分发机制，不要求核心实例自带 AXI-Lite 或 PCIe。

### 测试执行顺序

`IDLE → VALIDATE → PREPARED → RUNNING → DRAINING → RESULT_HELD → IDLE`，另有 `FAULT`。

1. 软件填入描述符和测试窗口配置。
2. SUBMIT锁存完整有效配置（含span/peer/timeout）；不合法时返回明确拒绝码且不发事务。
3. RUNNING 由发生器发出固定数量的事务；硬件校验器接收/校验响应。
4. 达到数量或停止请求后进入 DRAINING，停止新请求，等待本job已接受请求与相关搬运收束；独立target由两端协调后另行关闭。
5. 形成不可变结果，置 RESULT_HELD 并通知主机；软件消费/确认结果后才允许下一次 SUBMIT。

TEST run_id 只用于这一个测试的记录与结果关联，不加入线上 UALink 报文，也不建立 FPGA 内通用业务任务恢复框架。

### 数据模式与正确性

首版支持固定字节、递增字节、地址相关模式；精确公式及 byte order 必须生成手工向量，不能只写“PRBS”名称。ADD64 使用已知初值和固定操作数，检查旧值与最终值；不能拿接收到的数据反过来当期望值。

具体公式和首个手工例、ADD64 有限并发 bitmap 校验范围在壳 ABI 中固定。它们不替代标准协议向量；其他原子操作和测试范围由能力明确声明。

WRITE→READ 校验由库/runner 组织成有明确完成边界的多个有限任务。读校验前必须准备目标已知内容，并记录 seed、地址/长度、目标初始化结果。禁止读未初始化窗口后将“无错误返回”当作数据正确。

### 错误注入位置

- 默认在核心外侧可访问的链路数据边界注入，保留 IP Core 独立性。
- 测 CRC 检测时应在生成 CRC 之后、检查 CRC 之前改位；在普通 Ethernet 承载中由接收 MAC 提前丢帧不能替代此测试。
- 原子重复/重放测试需要真实交付和去重；不通过重复调用存储适配伪造链路重放。
- 某些标准 ACK/PCS/FEC 注入依赖正式接口，未实现时能力位为 0，命令返回不支持。
- PHY 注入可能先被 FEC 纠正，报告必须区分原始错误、纠错、CRC 和事务错误，不能只检查一个总计数。

## 4. 三类拓扑

| 拓扑 | 硬件路径 | 可以证明 |
|---|---|---|
| local_pair | 壳内两个独立核心实例，经开发链路连接；两端有各自存储和统计 | 核心+壳的真实 RTL 路径和背压，未证明外部通道 |
| board_pair | 两块板各有壳和核心，通过现有接口承载 | 跨设备功能、独立时钟/启动；自定义承载不代表标准 PHY |
| native_peer | 壳+核心接标准 PHY 和已知独立设备 | 在已确认 profile 下的真实互通，另做符合性验收 |

软件模拟设备或 RTL BFM 是测试 backend，必须与上述实际构建模式分别标记。硬件打开失败不得自动改用模拟设备并输出 PASS。

## 5. 驱动与主机库

### 既有 HIFM API 资源绑定

寄存器读写、DDR 上下传、PCIe/DMA 和设备管理直接调用 HIFM 现有访问库/驱动。UALink 仅选择独立 CSR 子窗口和 DDR 区，校验范围、换算基址/偏移并组织测试；不新增 PCIe Endpoint、BAR、设备节点、内核驱动、mmap/ioctl 或新的数据搬运引擎。

HIFM 驱动提供基本访问不等于 UALink 软件完成；本项目仍需实现壳 ABI 探测、命令状态、结果处理、错误分类及测试控制。接口连接需求归入 HIFM 现有机制，不在本项目并行实现底层平台。

已有 HIFM DMA 服务负责保持 CPU 地址、DMA 地址和设备本地偏移的区别，管理 mapping/同步和缓冲生命期；描述符写入与 doorbell、完成可见性之间需要正确的设备访问顺序。实现依据为 [Linux DMA 指南](https://docs.kernel.org/core-api/dma-api-howto.html) 和 [设备访问/内存屏障说明](https://docs.kernel.org/core-api/wrappers/memory-barriers.html)，本轮未实现驱动。

### 控制库 API 草案

首版按 C 控制库 `libualtest` 设计，`ualctl` 是其薄命令行前端，自动化 runner 使用同一 API/命令输出。实现语言绑定可在软件阶段确定，不能另写一套不同的设备控制流程。

| API 语义 | 合同 |
|---|---|
| discover / open / close | 返回显式设备身份与实际 backend；关闭前处理活动运行/DMA |
| get_info / get_caps | 先验证 magic/ABI/窗口长度；不兼容时停止，不能继续按旧 offset 写寄存器 |
| configure / prepare_window | 只在允许状态修改；检查地址域、范围与能力；不接收任意裸主机物理地址 |
| submit / wait / get_result / ack_result | run_id 与锁存结果匹配；超时不自动再提交 |
| snapshot / get_first_error | 获取一致性快照和有效上下文，不先清错 |
| abort / drain / reset | 停止准入、等待/报告 outstanding；无法确认远端结果则 UNKNOWN |
| read_window / write_window | 优先用于初始化/校验；实际搬运与完成全部使用 HIFM 现有接口，不新做 PIO portal |

原子或写入响应丢失时，超时只表示缺少可靠结果，不等于未执行。库不得自动重试可能重复产生副作用的完整业务；DL 内规定的重放仍由核心负责。

首版同一设备只允许一个会修改状态的控制者；并行只读快照可共享。进程退出或设备失联必须留下可诊断运行状态，不能在 DMA 未确认停止时直接释放仍被设备引用的缓冲。

同步运行期间库持有设备控制权；异步提交后由壳的 BUSY/RESULT_HELD 保护任务和结果，后继命令必须带匹配 run_id。只有有界、仅引用板上存储的任务才允许异步脱离当前进程；具体退出合同见 ABI。

## 6. CLI 与自动测试接口

以下是计划命令，不是当前可执行工具：

```text
ualctl list
ualctl --device <id> info --json
ualctl --device <id> status --json
ualctl --device <id> snapshot --output <file.json>
ualctl --device <id> errors show --json
ualctl --device <id> test prepare --window <name> --pattern address --seed 7
ualctl --device <id> test run --op write --bytes 256 --count 4096 --outstanding 32
ualctl --device <id> test run --op read --verify --bytes 256 --count 4096 --outstanding 32
ualctl --device <id> test run --op add64 --operand 1 --count 128
ualctl --device <id> test wait --run-id <id> --timeout-ms 10000 --json
ualctl --device <id> test abort --run-id <id>
ualctl --device <id> test result --run-id <id> --json
ualctl --device <id> fault arm --domain <domain> --kind <kind> --after 100 --count 1
ualctl --device <id> fault disarm
ualtest run --topology <topology.json> --suite <suite> --output <directory>
```

这些为独立命令示例。默认 run 同步等待并返回结果；分开调用 wait/result 的流程先用受支持的 `run --async` 提交，不能在运行中再次提交另一任务。

调试命令默认只读。reset、清错、注入、写窗口均为显式子命令；没有额外日常确认流程。参数非法、不支持、设备失联、测试失败、结果未知使用不同退出码与机器可读 status。未知不能输出 PASS。

CLI 的 JSON stdout 保持单个可解析对象，日志写 stderr；输出含 schema、设备身份、backend、构建/profile、run_id、结果、原始计数/时间戳、有效数据量和首错。自动测试不解析人读表格。

两板测试由 runner 按 topology 明确准备双方目标窗口、配置、启动顺序和版本，保存双端结果。先支持本机可访问的设备；跨主机控制另显式配置入口，不新增常驻服务或默认连接任意主机。

## 7. 测试层级与报告

| 层级 | 内容 | 对应工具/判据 |
|---|---|---|
| 核心模型 | 已有事务语义、资源、抽象重放 | Python 参考模型；目前 21 项通过 |
| 核心 RTL | UPLI/TL/DL、合法/非法向量、码流和异常 | BFM、独立 scoreboard/VIP、断言 |
| 壳 RTL | CSR、描述符锁存、发生/校验、结果、停止/复位、注入点 | RTL testbench；不只跑协议核单测 |
| 软件单测 | ABI、HAL 错误、状态/超时、退出码、JSON | 注入式驱动 mock；不计作板测 |
| 软硬件联合仿真 | CLI/库→仿真管理总线→壳→核心→结果 | 同一 ABI、真实 RTL，模拟平台 backend 明示 |
| 单板/双板 | 准备→运行→取结果→比对→收束 | 同一 CLI/runner，原始双端证据 |
| 长时/性能 | 单向/双向、长度/并发、反压、故障恢复 | 硬件发生器、时间戳和校验；主机控制开销单列 |

缺失设备/能力记为 SKIP 或 NOT_SUPPORTED，测试失败为 FAIL，超时且提交不确定为 UNKNOWN；不能把跳过计入通过。每个结果记录 seed、配置、双方版本、拓扑、模块/线缆、时长/事务量，以及可复现命令。

首个端到端验收：`info → prepare → write → wait/result → read/verify → snapshot/errors → abort/drain/close`，双端数据/完成对账一致，错误注入能被定位；本测试相关搬运已完成/停止，不要求全 HIFM DMA 空闲。

## 8. 实施与目录

拟新增目录：`rtl/shell/`、`verification/tb/shell/`、`sw/abi/`、`sw/libualtest/`、`sw/platform/`、`sw/ualctl/`、`verification/tests/host/`、`verification/scenarios/`。当前只建立设计和 ABI 文件，不创建空壳实现来表示功能已完成。

| 步骤 | 硬件工作 | 同期软件/验证交付 |
|---|---|---|
| S1 | 冻结核心事件/ABI，将 UALink 字段接入 HIFM 寄存器分发 | HIFM 资源绑定、库/CLI 骨架及软件单测 |
| S2 | 单任务 mailbox、HIFM DDR 仿真服务、发生/校验与快照 | prepare/run/wait/result/snapshot；CLI→RTL 联合仿真 |
| S3 | local_pair，有限故障注入/停止恢复 | 单板逻辑回归、错误归档、未知结果验证 |
| S4 | 在同一 HIFM 基座上接 board_pair | HIFM 现有驱动调用、两板脚本、相关搬运/退出测试 |
| S5 | 标准 PHY/独立对端 | 正式协议/互通与压力矩阵；不由壳功能通过推导标准兼容 |

将这些工作并入原计划 P1—P5，而不是等 IP Core 全部完成后才开始写驱动和 CLI。
