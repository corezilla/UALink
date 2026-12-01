# Buffer 与光口设计 Review

日期：2026-12-01。审查对象为工作区当前设计，修改前摘要见 [manifest](buffer_optical_review_2026-12-01/source_manifest.json)。无 Git 元数据。未审查/修改 HIFM 源码，不重复基础工程验证；UALink RTL、真实光口适配尚未实现。

后续用户纠正：HIFM 当前未使用光口，光口子系统在本项目实现并一起合入。下文最初审查中“由 HIFM 提供现成光口接口”的假设已撤销；当前职责以 [ADR-0003](../../docs/architecture/decisions/ADR_0003_OPTICAL_SUBSYSTEM_OWNERSHIP.md) 为准。原始审查记录保留。

结论：HIFM 基座复用方向成立，但原稿不足以直接连接核心、DDR 与光口。以下是设计合同缺口，不是已复现的 RTL 故障。

## 初始发现

| ID / 优先级 | 修改前位置 | 证据、后果与建议 |
|---|---|---|
| B01 / P1 | RESOURCE_BINDING.md §3；P1 详细设计 §7 | DDR 测试区与片内协议存储分别出现，却没有统一归属。若把大 DDR 区当成信用/replay buffer，会遗漏 DDR 停顿与协议时限。明确 DDR 为业务数据区；片内独立接收、响应、重放与 CDC 容量，分别预留/释放。 |
| B02 / P1 | RESOURCE_BINDING.md §3—5；SHELL_HW_SW_ABI.md §2、§3 | “管理可读写”与 RUNNING 拒绝准备操作没有落实到所有 DDR 入口；本机 run_id 也不能阻止对端写入期望区。明确每个区域的访问者、活动期访问限制与双端交接，保护远端可访问范围。 |
| B03 / P1 | SHELL_HW_SW_ABI.md §3；图册 04 | staged payload 规定重复 local_offset 数据，却没有发生器到 DDR 的取数通路，也没说明 READ 返回是否落 DDR。补充经 HIFM 的本地取数和片内冻结；首版 READ 在线校验，完整落盘暂不承诺。 |
| B04 / P1 | P1_INTERNAL_INTERFACES.md §4；RESOURCE_BINDING.md §5 | “链路适配→光口”未定义不可暂停 RX、最大传输单元、恢复和控制流进展。若直接反压 SerDes 或把 MAC 当原生接口，会丢数据/死锁。先冻结实际承载边界，规定整单元预留和信用回路，标准/开发承载分开。 |
| B05 / P1 | P1_INTERNAL_INTERFACES.md §1、§3；ABI §6 | 有写可见性原则，但缺少多 outstanding 读返回路由及停止后迟到响应的具体交接合同。不能在本地 abort 后复用路由槽/DDR 区。保留关联直至 HIFM 完成或确定取消；原子与管理访问互斥。 |
| B06 / P2 | models/buffer_budget.py；P1 详细设计 §7 | 161.375 KiB 示例未计承载整包/CDC、停止响应尾流与共享 DDR 带宽。128 Gbit/s 内部候选接口也不能证明可持续承接 400G 端口。补充逐方向速率、暂停尾流容量与 DDR 工作量预算；实际尺寸待参数。 |

上述位置以修改前章节为准，来源文件 hash 已保存。没有发现已实现的新驱动/PIO 引擎；当前风险来自缺失设计，不应按已有硬件能力验收。

## 建议复核与变更清单（编辑前冻结）

| 发现 → 建议 | 复核决定 | 本次修改与验证 |
|---|---|---|
| B01 → 分离 buffer 类型和回收条件 | 接受；保留既有 core FIFO/replay 机制，不把它们移到 DDR | 新增统一合同的 buffer 表；核对 TL 信用、DL ACK、应用消费与 DDR 完成不混用 |
| B02 → 分区和有限运行所有权 | 接受；采用现有 HIFM 资源保护/同步，缺少能力则作为集成门槛，不伪称软件锁能阻止硬件写 | 定义 PREPARE/ARM/RUN/DRAIN/READBACK 和双端授予；验收非法写入及远端越界 |
| B03 → 接通 staged fetch 并限制首版回存承诺 | 接受；单笔最多 256 B 可用既有业务侧读口取数并冻结；无新 DDR 控制器/DMA | 明确预取完成才发流；READ 在线校验，不新增 ABI 字段或隐式 capture 模式 |
| B04 → 冻结光口合同和背压 | 接受合同；具体 Ethernet/raw/native 选择推迟到 HIFM 提供现有端口接口；不增加默认隧道实现 | 规定 RX 整单元容量、控制消息进展、错误与重连门槛；新增 OmniGraffle 专页 |
| B05 → 完成路由与迟到事务收束 | 接受；只保留本地硬件正确性，不建立通用任务恢复机制 | 明确读路由、写可见性、原子串行和 reset 门槛；异步响应/迟到场景入验收 |
| B06 → 扩展参数预算 | 接受公式与门槛；暂不修改旧估算模型以制造虚假的完整预算 | 给出方向、尾流和 DDR 带宽公式；保留旧模型为局部估算，不声称量化完成 |

不接受“所有 buffer 统一放板上 DDR”“直接把光口 ready 接核心”“重做驱动/DDR 通路”。这些做法不能解决上述根因，且偏离 HIFM 复用范围。

## 待集成门槛与责任

- HIFM 提供已有寄存器/DDR 访问服务的完成、仲裁、访问保护和读返回关联语义，以及原光口的业务接口描述。这里只消费该接口信息，不重复基础工程核对。
- UALink 集成侧给出承载最大单元、可用吞吐、尾流/CDC 容量、控制消息进展证明、双端 ownership 和错误恢复用例。
- 标准协议侧取得目标 Common 2.0 / 200G DLPL 2.0 正文并冻结 codec/PHY profile。官网仍列这些规范；旧版说明不能替代 2.0 接口冻结。

公共依据：联盟 [规范列表](https://ualinkconsortium.org/specification/) 与 [1.0 技术说明](https://ualinkconsortium.org/blog/ualink-200g-1-0-specification-overview-802/)；后者说明基于 Ethernet PHY 并需适配，不能推断完整 MAC/PCS 原样可接。本次未取得 2.0 正文，不形成标准符合性结论。

## 修改后复核

B01—B06 的合同修订完成：新增 [Buffer/光口合同](../../docs/interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)，同步 P1/ABI 文字、资源绑定、主计划和 BO01—BO10 验收场景。ABI v0.3 JSON 未改变，无新增寄存器/驱动/协议字段。静态子区绑定先于 ARM，当前 ABI 不提供动态分区能力。

OmniGraffle 新增画布 10，原生应用打开/保存/导出完成；新图已目视检查，文本尺寸检查无溢出，画布 03—10 的连线端点引用均有效。涉及文档的本地链接、代码围栏检查通过；前后 hash 和检查结果在 manifest 中。

文档一致性修订完成，硬件验收仍开放。光口用户接口、保护机制、DDR 完成/返回语义、容量/时延参数及标准 2.0 条文仍是实施门槛。未运行 RTL/板上/性能测试，未重跑不能覆盖本问题的旧 Python 测试，未修改 HIFM 源码。文档检查不等于 RTL、时序或板上测试通过。
