<!-- STD_DOCUMENT_COVER_BEGIN -->
# UALink DL 完整性、序号与重放设计

日期：2026-12-01。状态：Draft / 设计补齐，未实现或签核。沿用 HIFM FPGA 模块设计的十二章结构，按本项目范围裁剪；未声明 STD 全项合规或独立批准。

| 文档字段 | 值 |
|---|---|
| Document ID | UALINK_DL_REPLAY_DESIGN |
| Document Version | 0.1.0-draft.3 |
| Status | Draft |
| Project / Authority | ualink / ualink |
| Document Owner | UALink 项目设计维护者 |
| Authors | corezilla, OpenAI Codex |
| Created / Last Modified | 2026-12-01 / 2026-12-02 |
| Template ID / Version | design.fpga.module / 0.1.0 |
| Template Conformance | tailored |
| Tailoring Reference | UALINK_DOCUMENT_TAILORING |
| Design Level / Parent | module / UALINK_SYSTEM_DESIGN |
| Canonical Path | docs/modules/endpoint/UALINK_DL_REPLAY_DESIGN.md |
| STD / Template checks | 未作完整合规批准；本轮结构与一致性检查见评审记录 |
<!-- STD_DOCUMENT_COVER_END -->

父设计：[总体设计](../../architecture/UALINK_SYSTEM_DESIGN.md)。公共约束：[工程接口](../../interfaces/P1_INTERNAL_INTERFACES.md)、[buffer/光口](../../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)、[时序合同](../../interfaces/INTERFACE_TIMING_CONTRACT.md)。架构/流程只使用 [OmniGraffle 原图](../../architecture/UALink_System_Architecture_and_Flows.graffle)，不以本文表格替代标准报文位图。

## 1. 模块功能和边界

承接 UR-03/05/08/10。DL 接受 TL 内容，按正式规则编码、保护、排序与重放；DL ACK 只释放重放副本，不代表 DDR 提交或应用事务完成。CRC 参数、序号宽度、ACK/训练/回绕格式及超时规则尚未冻结。


## 2. 内部结构与选定实现

![新增模块内部结构](../../assets/13_DL_Replay.png)

图 M-13：[OmniGraffle 可编辑源](../../architecture/UALink_System_Architecture_and_Flows.graffle)，画布 13；琥珀框仅表示引用依赖，不重写其内部设计。

分开 TX 可靠副本存储/窗口控制、RX 校验/去重/顺序、控制消息及物理承载边界。TX 发出前副本必须可靠持有；RX 只有校验和序号条件成立才上交 TL。完整控制消息保留必要进展资源，不和可能被数据塞满的队列共用无界等待。图册 01/04 的 DL 与 10 的 replay 对应本模块。


## 3. 全部端口定义

| 端口组 | 方向 / 域 | 接受和保持 |
|---|---|---|
| tl_tx / tl_rx | I/O / core / 正式编码段 | 采用 IF-LINK 工程分拍，真实标准 packing 由 codec 负责 |
| bearer_tx | O / core / data W_LINK、keep W_LINK/8、sof/eof、error | 承载接受整单元或已预留其完整容量；阻塞稳定 |
| bearer_rx | I / core / 同上 | 适配器已承担不可暂停物理 RX；不能用此 ready 回压串行线 |
| link_status / control | I/O / core | 实际训练/控制状态映射，不能伪造 link_ready |
| integrity/replay events | O / core | 检错、重发、确认、丢弃分别计数 |


## 4. 数据格式与存储结构

TX replay 每项保存受保护的完整线上单元和实际序号/长度。P1 例128×640 B=80 KiB是100 Gbit/s、2 μs、2倍余量场景，不是最终 profile。RX DL staging 与承载 CDC 另计，不用2×640 B替代全接收预算。W_LINK 和最大单元由承载描述决定；本表不定义 UALink 线上位图。


## 5. 内部状态与寄存器

维护窗口已保存、已发、已确认边界及每项状态，序号算法冻结前不任意选择模数。STORED→SENT→ACKED→FREE；重发读取同一副本。RX 最近有效序列与接收窗口只在正式接受事件更新，坏 CRC、重复单元不触发第二次 TL 交付。ACK 回绕/旧 ACK 的判定须有正式向量。


## 6. 控制状态机与逐拍动作

TX：预留副本→完整写副本→发布可发送→承载真实取走→等待 ACK；超时/重放请求进入正式恢复。RX：完整承载单元→真实 CRC/序号校验→有序上交或抑制重复→按规范发送控制。corrupt/drop_ack 只作为有限测试注入，不替代正常编码/检查电路。


## 7. 数据通路、算术与流水级

CRC、packing、RAM 输出、序号比较和队列选择分级。先以生产数据宽度验证 CRC 路径和 replay RAM 读/写并发；若多拍读取副本，开始发不可中断单元前准备完整容量或证明后续持续供给。不要把一个巨大组合 CRC 接到本拍接收 ready/写使能。


## 8. 并发、反压与冲突裁决

replay 满时停止接受新的受保护单元，已占副本不能借后续信用覆盖。RX/TX 与控制独立推进，ACK 丢失可以保持 replay 而应用已收到结果。重发不能重复执行 WRITE/ADD64，应用不自动重试已未知事务。正式优先级/公平性与死锁约束待规范确认。


## 9. enable、初始化、停止及错误

link-down 锁存首错并通知应用 UNKNOWN；不能独自清窗口后以旧序号继续。切换承载、重新授权 target 或复位前先完成 DL quiesce/正式恢复。与对端隔离旧帧的条件未满足则禁止新会话发流。业务 reset 不复位 HIFM PCIe/DDR。


## 10. 代表事务的周期展开

TX：n 为副本末写真实接受；副本可见性确认后才发布 SENT 候选。承载从某沿 m 接受首段，后续握手到 eof；ACK 在 a 才允许释放副本。若 a 未到而本地 app 在 c 已消费事务，仍保留副本。m/a/c 的先后约束由协议定义，不把等待 a 的拍数写成固定2 μs。


## 11. 局部资源与吞吐推导

replay_min_bytes=ceil(protected_byte_rate×ack_RTT×margin)，再按实际单元与物理 RAM 向上取整；ACK RTT 含新增流水/低速承载。保护字节率与有效 payload goodput 不同。CRC/序号元数据、双端口读重发、RX/CDC空间及 ECC 另列；最终配置尚未量化。


## 12. 可编码性复核与交付

拟编码 ualink_dl_tx_window、ualink_dl_rx_check、ualink_dl_control、ualink_dl_codec。OI-01/02/03 未关闭前不能实现正式位级映射。U3/U5 验收真实 CRC 黄金向量、坏帧、重复、ACK丢失/乱序/回绕、重放满、控制拥塞及 link-down；对象模型 ReplayChannel 不替代该验收。

## C19规范正文复核修订（2026-12-02）

已下载200G1.0 §6.3/7.1可供版本限定研究；640B DL包含头/segment/CRC，不能把十个64B TL直接拼入。Common2.0不替代尚未取得的200G DL/PL2.0，当前不冻结2.0线上DL/CRC/序号规则。MRMAC FCS不是DL CRC，开发帧buffer也不是标准replay副本；Core replay及控制关联须有独立数据/控制保护、poison/隔离与故障注入验收。DL ACK仍只回收其副本，不当成DDR或应用完成。 完整条款及边界引用[标准UPLI/工程适配合同](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，发现与建议复核见[本轮评审](../../reviews/normative-design-20261202/01-findings.md)。
