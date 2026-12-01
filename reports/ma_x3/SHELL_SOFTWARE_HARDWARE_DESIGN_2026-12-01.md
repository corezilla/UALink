# 独立核心与调试测试壳：设计补充


更新：当前平台方案按 [ADR-0002](../../docs/architecture/decisions/ADR_0002_HIFM_BASE_BUSINESS_REPLACEMENT.md) 收敛为 HIFM 基座上的业务替换；原 v0.2 PIO portal 等设计已撤销，使用 [v0.3 ABI](../../sw/abi/shell_abi_v0_3.json)。下文历史模型/布局结果不扩大为新接口已实现。

日期：2026-12-01。用户明确边界：IP Core 独立，外面套壳，让驱动、调试命令和测试能够运行。本轮补齐设计；没有把尚未实现的软件/壳声明为可运行。

## 交付

| 文档/定义 | 覆盖内容 |
|---|---|
| [软硬件总架构](../../docs/architecture/DEBUG_TEST_SHELL_ARCHITECTURE.md) | 独立核心、FPGA 壳、HIFM 平台、驱动适配、控制库、CLI、测试框架的边界 |
| [HW/SW ABI](../../docs/interfaces/SHELL_HW_SW_ABI.md) | 管理窗口、任务/结果格式、注入、快照、停止/复位/退出和错误码 |
| [机器可读 ABI](../../sw/abi/shell_abi_v0_3.json) | 生成 RTL/C/测试常量的单一输入草案 |
| [端到端测试计划](../../docs/verification/SHELL_END_TO_END_TEST_PLAN.md) | 壳 RTL、软件 mock、CLI→RTL、单板、双板及标准对端测试 |
| [更新后的实施计划](../../docs/operations/MA_X3_DESIGN_IMPLEMENTATION_DEBUG_PLAN.md) | 将驱动、库、CLI 和测试与 P1—P5 并行交付 |

核心不依赖 PCIe BAR、设备节点、CLI 或测试描述符。CSR bank、流量发生器、校验器、测试存储、运行控制、故障注入和平台服务都放在壳中；已有 P1 诊断地址作为壳中的核心逻辑视图映射，不把管理总线加进核心。

## 具体设计选择

- 首版一个有限活动任务和一个锁存结果，不预设复杂 DMA command ring。每个 mailbox 完整写齐后原子提交；结果未消费不允许覆盖。
- 主机用命令控制批量测试，FPGA 自己发流/校验/计时，不由 CLI 循环发每个协议请求来测满速。
- 8 KiB 管理窗口中，低 4 KiB 是壳，后 4 KiB 是核心状态适配视图；描述符 64 B、结果 128 B，不再建立 PIO portal，初始化/取样走 HIFM 已有 DDR 接口。
- 复用 HIFM 平台内核驱动，本项目仍负责 ABI 探测、UALink 测试控制库、CLI 和端到端测试。未预设 HIFM 已具备所有所需 MMIO/DMA/通知接口。
- 软件模拟、RTL 联合仿真、local_pair、board_pair 和 native_peer 分开报告；硬件不可用时不能自动换成模拟 PASS。
- 停止、DMA quiesce、结果未知和进程异常退出均有合同。写入或原子操作的超时不自动重发，不假定远端回滚。

## 当前状态

| 项目 | 状态 |
|---|---|
| 软硬件架构、接口/ABI、CLI 和测试范围 | 设计已写入资料 |
| ABI JSON、字段尺寸/地址重叠及手工模式例 | 静态检查结果见下方 |
| 协议事务 Python 参考模型 | 既有 21 项测试通过；本轮未改动/重跑 |
| 调试壳 RTL、真实驱动适配、libualtest、ualctl/ualtest | 待实现 |
| CLI→真实壳 RTL 联合仿真、单/双板及标准互通 | 待实现后执行 |

静态检查报告：[abi_layout_check.json](shell_architecture_2026-12-01/abi_layout_check.json)。该检查只证明定义内部布局一致，不证明硬件实现或设备协议已通过。

下一实现批次为 S1/S2：依据同一 ABI 把字段/mailbox 接入 HIFM 寄存器机制，接流量发生/校验与 HIFM DDR 业务口，同时绑定现有访问 API、公共库/CLI 与 mock/RTL 测试，优先完成 `info→prepare→run→result→snapshot` 的联合仿真闭环。基础平台仍由 HIFM 后续验证，不重新启动平台核对。
