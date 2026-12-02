# C26 光口生产连接 fullreview

输入UALink main 100783c76d49c239f510c82a6370b83207f93993；C23-r4真实MRMAC3.2/GTM、Narrow、384b Non-Segmented例程。C25已提交push且远端一致，继续本批。

OP01 P1：C16只是force内部数据的TB联仿，工程里没有可实例化的真实384b PHY用户边界。接受从新生成例程的底层MAC/GTM/时钟wrapper作供体，移除四个traffic generator及示例stream mux，新增显式端口；保留原MAC/GT/clock/reset实现，不带第二套CIPS。生成器必须结构匹配失败即拒绝，保留原文件及前后hash。

OP02 P1：不能用仿真force或常量ready替代硬IP连接。接受新的自检TB通过新增端口直接接实际C12+独立字节oracle；MAC/GT、用户时钟/复位和RX/TX ready/valid全部来自真实IP，回读MAC模式/统计。配置仍为100G开发调试数据面，不生成自创UALink wire帧。

OP03 P1：PHY reset或丢链不能自动清掉C12/DDR owner。接受生产wrapper仅导出真实native时钟/复位/状态；协调frame-store reset和运行中丢链隔离必须在后续系统owner完成，不在wrapper偷偷以PHY reset重置所有buffer。本批TB共享reset只属初始化/测试，不冒充整板恢复。

清单：新生成源码变换工具及端口合同；本地结构失配/覆写拒绝测试；实际Narrow MAC/GTM与C12串行环回联仿；review实际代码/日志，记录fast模型范围与未运行项；提交push后才能下一批。板卡GT9/ref18合法place/route、HIFM管理/DDR集成及标准Core承载仍须继续，例程defaultGT位置不得当实际板卡绑定。

OP04 P2（实际失败与建议修订）：原厂TB模块头是空括号形式，初版只认无括号，按预期拒绝。接受匹配两种等价的空端口头并加回归，仍拒绝带未知端口的头。r1原日志保留A7048。

OP05 P1（实际工具事实）：原厂GTM串行模型通过16条integer TX→RX loopback force连接。修订“无force”建议：生产wrapper和MAC数据/ready/status仍禁止force；仿真只白名单保留原厂四lane、P/N各两条串行桥，不能把它说成普通pin级电气仿真。r2因旧宽泛检查拒绝，r3使用精确白名单重跑；本地加入MAC ready强制驱动的拒绝用例。

OP06 P1（实际联仿发现）：r3用AXI用户resetn释放C12，但原厂TB将pl_resetn初始置1，GTM仍处于Core reset。C12出现XPM wr_en未知，已停止本批xsim PID2259584，未计通过。接受额外导出实际GT/Core TX/RX reset，初始化同时考虑用户与Core reset，生产仍不自动清frame-store占用。r4在相同原生模型/独立克隆project内增量重编译，生成新目录/保留r3失败日志；不覆盖原供体。后续验证必须拒绝XPM未知wr_en，不能仅检查进程exit0。

OP07 P2：原厂axis clock wizard模型报fractional mode下BANDWIDTH=LOW警告；它来自原例程配置，未静默降级或替换时钟。完整物理集成必须核对该IP合法参数/输出频率及generated clocks，不能把本批functional fast模型当时钟签核。

OP08 P1：继承的C16 readback预期属于Wide（0x40000A64），原厂Narrow配置写入0x40000A24，r4准确检出模式预期不符。接受按已冻结Narrow配置显式检查原TB的写值并使用0x40000A24预期；不从读回值推导预期、不放宽为只检查非零。另加FEC配置0的实际回读及错误值报告。r4同时证明复位修正后未知wr_en为0，不能将其模式断言失败说成全部通过。

修改后验证r5：原生MAC/GTM+C12、通过新增显式端口连接；fast模式117us内完成（实际结束116810ns），TX/RX各52、good各51，C12交付50个预期帧/5629字节独立校验，坏FCS指示采样3次；MODE/FEC精确回读通过，零未知wr_en。4项本地结构/漂移/覆写/错误force拒绝测试通过。原始GT整数模型桥保留16条，MAC数据/ready/status无force。原供体源SHA未变化，新增generator和实际上传源码SHA一致。

r5为本批同模型/相同克隆project的增量重编译，保留当前源、生成源/hash、脚本及前次失败；不是完整主线tag构建或板级证据。CLK Wizard fractional BANDWIDTH警告仍保留，full间隔/物理route/整HIFM/Core协议连接NOT_RUN；OP03运行中loss/owner处理留后续系统实现，不宣称本wrapper已经完成该控制。
