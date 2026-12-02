# C27 光口会话/局部引用保持 fullreview

输入UALink main 92d82e2a5ff03ee8cfbd94981bd9a2517c9963e1，已push并核对；复用C12整帧buffer与HIFM 0.1.4 axis_fifo，不修改原模块。

OS01 P1：PHY reset不能作为C12共享reset，否则丢失已承诺帧/引用。接受独立的系统协调isolation_reset；PHY异常只触发sticky fault和关闭新入口/新MAC offer，不清frame-store和已经接管的数据。

OS02 P1：MAC已提出的valid在ready=0时不能因Core/PHY故障撤回。接受native TX一拍保持边界；Core reset/fault后保留当前offer到握手。只有真实MAC AXI用户reset可取消该offer，且载荷引用仍保持pending/unknown至系统协调reset，禁止恢复后重放旧beat。

OS03 P1：native时钟可能停止，不能依赖该域同步逻辑发现自己的停钟/复位。接受真实reset事件的XPM异步断言/同步释放watch，以及app域独立sticky监控；本地握手保持到时钟恢复，不声称检测任意无reset的clock loss（上层watchdog负责）。

OS04 P1：流转至边界FIFO不是对端或MAC包完成。接受复用HIFM axis_fifo处理已接受的app数据和RX交付；增加native TX/app RX实际tail handshake计数，保留C12本域计数，不以其中任何计数代替DL ACK/DDR可见性。

清单：冻结状态/容量/故障下offer语义；实现本模块和真实XPM/HIFM FIFO接口级测试，覆盖正常收发、停顿、短reset脉冲、native时钟停/恢复、用户reset取消offer但保留引用、拒绝start重试清fault及显式协调reset恢复。只用接口激励，不替代真实MAC/GTM；C26真实硬IP模型证据范围保留。完整系统/标准协议仍需继续。

OS05 P1：异步复位watch的异步断言输出不能直接串入另一reset类buffer的普通ready/valid/CE。接受额外3级数据同步后才用于状态/握手控制；真实MAC用户reset取消valid仍使用其对应reset watch，并以同步watch/取消保持态覆盖解除窗口，避免旧beat重放。reaction tail按额外同步延迟计，不声称瞬时关闭所有域。

OS06 P2（测试预期修订）：r1正常RX测试等待超时；只读snapshot核对TX完整、RX无交付。复核C11合同，reset后的首个RX frame用于重同步并有意丢弃，测试遗漏warmup。接受明确先送warmup并断言resync==1/pub==0，再验证后续数据；不修改C11行为或屏蔽丢帧计数。r1和诊断log保留A7048。

OS07 P1（真实失败）：r2停钟用户reset测试失败。只读snapshot确认用户resetn=0而MAC valid仍1，根因xpm_cdc_async_rst默认低有效，初版遗漏显式RST_ACTIVE_HIGH=1，导致assert需要时钟、release反而异步。接受全部8个watch/reset实例显式高有效，保持其余CDC数据同步层；再测停钟异步捕获/受控释放。Native取消后pending保守包含sticky unknown，不能由握手清掉该unknown或当作可重用事实。

OS08（用户约束）：用户在本批进行中明确选择协议目标2.0并等待DL/PL正文，已记录ADR-0004和编码门禁。本批C27只实现独立carrier会话/局部buffer，不创建1.0 fallback、不实现未知2.0字段。

OS09 P1（物理失败）：r3 setup=-1.909ns；真实路径从app域isolation_reset穿过C11异步reset输出及普通active/ready逻辑，到TX域release FIFO RAM WE。拒绝用跨域全局false_path掩盖。接受C11普通使能只使用该域同步FIFO reset，异步reset仅驱动控制寄存器复位端；保持协调reset合同和FIFO busy门禁。清单：修改active及payload RAM使能，重跑真实XPM正常/故障回归和物理实现，检查新增最差路径；既有C11证据不直接覆盖新源码。

OS10 P1（同根因扩展复核）：C27外部MAC valid也直接组合isolation_reset/异步user-reset watch，会形成reset到普通数据端路径。接受增加独立offer许可寄存器，以对应的用户/协调reset异步清许可，按本域同步watch及sticky取消/故障状态恢复许可；保留hold_word/hold_valid引用，Core reset不清已经提出的许可。验证继续要求停钟用户reset立即取消valid、解除后不重放、Core reset保持offer。该修订不把实际用户reset当作允许清payload引用。

OS11 P2（接口范围）：本模块只观察真实用户/Core reset，不直接观察LOS、MRMAC aligned或GT电气状态。接受明确“reset指示的异常”范围；session_ready只是本地reset/资源资格，不能宣称光链路已训练/对端已连接。生产MAC状态/管理控制器仍须绑定真实状态并建立系统策略，不在本批虚构link-up。

OS12 P1（r4复测扩展）：仅修C11后setup仍=-1.727ns，最差路径到C27 hold_word/CE；tx_allow/rx_allow还把异步全局reset当普通门，部分本域状态又仅以同步if使用该信号。接受去掉allow组合reset门，本域TX/RX控制使用该域异步断言/同步释放reset端；hold_word拆为无reset的独立同步写进程。C27许可寄存器的专用reset端保持OS10方案。r4/r5不是最终源的通过证据，最终必须重跑真实XPM和布线。

OS13（证据范围复核）：C11修改使旧C11/C12物理hash及C26原生联仿source receipt不再覆盖当前源码。接受将旧独立物理结果标为历史/当前NOT_RUN，C27使用固定最终源码重新做组合物理；C26当前原生联仿需重跑，并保留旧receipt，不改写原始日志冒充新结果。中间r5与编辑可能交叠，虽有正余量，不作为最终源码receipt；r6期间禁止修改冻结RTL。

CDC人工审计分类（最终计数以r6原始报告为准）：PHY用户/Core reset OR逻辑进入XPM async-reset同步器会触发CDC-10，属于故障断言合并、同步释放，不应转成普通数据gate；状态active由FIFO busy/reset组合后进入单bit同步器也可能报CDC-10，仅作为协调reset后本地资源资格，不用于相互依赖payload位的采样。共享隔离reset分送本域多个reset同步器触发CDC-11，caller必须持有协调reset并等所有域重新建立资格，不能把不同同步链当同周期事件。CDC-15为原生XPM分布式异步FIFO的数据存储/握手机制。以上为本批结构审计，未写waiver、不将Critical改级、不宣称完整CDC/RDC签核；真实系统时钟/复位/管理源还须再审计。

修改后结论：最终RTL冻结hash与A7048一致；r6真实XPM session正向/复位极性变异两项通过，C11/C12真实XPM回归两项通过，直接session日志验证2/16 slots和3.182001us结束。r6组合物理setup +0.228ns/hold +0.029ns通过，保留全部CDC Critical/Warning及唯一OOC RTSTAT-10。C11修订后的原生MRMAC/GTM fast联仿通过（52/52、5629字节）；它不含C27 session。117项本地回归通过、4项Vivado缺失skip，实际4项已在A7048分别执行。文档版本metadata、源/证据hash、链接和图册原hash检查通过。无未处理的本批必修项；完整HIFM绑定、真实status/controller、native运行中故障端到端、CDC/RDC/板卡/标准Core保持OPEN，不以本批结果代替。未修改HIFM原源、未生成标准2.0未知码流。
