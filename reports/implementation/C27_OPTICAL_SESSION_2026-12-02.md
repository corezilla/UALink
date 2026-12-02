# C27 光口会话隔离与buffer引用保持

输入 main 92d82e2a5ff03ee8cfbd94981bd9a2517c9963e1。正式协议目标按用户选择固定为[2.0](../../docs/architecture/decisions/ADR_0004_PROTOCOL_BASELINE_2_0.md)；本批只实现独立carrier/local-buffer增量，不能代替尚缺正文的2.0 DL/PL。完整HIFM系统综合/布线与后仿未完成。

## 实现和fullreview

新增[ualink_optical_session](../../rtl/platform/ualink_optical_session.sv)组合C12双向整帧存储及真实HIFM 0.1.4 axis_fifo（原模块未改），见[接口合同](../../docs/interfaces/OPTICAL_SESSION_OWNERSHIP.md)和[review记录](../../docs/reviews/optical-session-20261202/REVIEW.md)。app接管、native发送offer、RX交付分别保存已接管数据。PHY loss触发sticky fault、关闭新入口，不自动清buffer；已有发送offer在Core reset后保持到握手。真实用户reset可取消AXIS offer，但保守pending/unknown引用留存，解除后不自动重放。只有系统协调isolation_reset允许清理引用。

修正了真实测试发现的XPM reset有效极性遗漏，并对异步watch增加数据同步层。物理r3发现setup=-1.909ns，路径从共享reset经C11普通active到另一域的FIFO RAM WE；修正C11普通active/RAM使能为本域同步FIFO reset，异步reset保留控制寄存器reset用途。进一步将C27外部valid的异步组合门改为独立offer许可寄存器reset端。拒绝以全局clock group/false path掩盖问题。OS01..OS13的建议、复核、清单和失败证据索引保留在review中。

## 验证范围

实际XPM/HIFM FIFO仿真分别验证2/16 slots、正常TX/RX各60字节、背压下逐字节/keep/last稳定、停钟Core reset保持offer、用户reset取消但保留pending且不重放、停钟期间1ns RX reset脉冲、故障后已存RX显式drain、start重试不清fault以及协调reset恢复。额外错误极性变异应被同一停钟测试抓获。原C11双方向2/4/8/16 slots和C12双向2/4/8/16 slots真实XPM回归重跑。

该session测试使用用户接口激励，不包含真实MAC/GT；原生MRMAC/GTM的另一次fast联仿只回归C11修订与C26端口组合，不包含C27会话。两个验证范围不能拼称完整系统端到端通过。full AM间隔、100G持续吞吐、模块/光纤/板卡、完整CDC/RDC签核和DDR/管理入口保护未运行或仍待集成。

局部物理夹具包含实际C12+C27+HIFM FIFO，各域注册边界和BUFG；app=4ns、MAC TX/RX=2.56ns、控制=10ns。不含原生MAC/GTM/NoC/DDR/PCIe，时序值不代替HIFM真实300MHz基座或完整系统STA。只使用XPM自带CDC约束，不加全局异步clock group/false path。payload逻辑增量4348bit（不含C12/硬IP），实际利用率和CDC/DRC须以原始报告为准。

最终结果、源码及报告hash由[confirmation](optical_session_2026-12-02/confirmation.json)记录；任何局部通过不关闭完整HIFM顶层或标准Core门禁。

最终物理r6：setup +0.228ns、hold +0.029ns；DUT 2658 LUT（含528 LUTRAM）、8001 FF、10 RAMB36+2 RAMB18。CDC保留6条CDC-10 Critical、7条CDC-11 Critical、48条CDC-15 Warning；结构分类见review，无waiver、无完整CDC/RDC通过声明。DRC仅RTSTAT-10一项OOC输出无可布线负载warning。DCP只保留A7048，sha256=9841126db0cd2a8d4ed9b19c425762f929e6da644700b4a9f7d1575f6b5e1600。

最终真实XPM session仿真结束3.182001us，2/16 slots均通过；最终自动化正向/错误极性变异两项通过。C11/C12回归两项另通过。本地117项回归通过、4项缺Vivado跳过；这4项已分别在A7048执行，不将本机skip算作实际仿真。

C11修订后的原生MRMAC/GTM fast回归另通过：52TX/52RX、51good双向、5629字节、3次bad-FCS indicator样本，116810ns结束；原C26 receipt归档、当前receipt更新，未将C27 session加入该native测试。静态合同/链接/metadata/hash检查通过，17页OmniGraffle原图和预览hash不变。
