# C30：HIFM上的真实光口控制平台

本批输入 main 699276a8818b51762299f526a3975bf3f9b65556（已push/核对）。本报告按控制增量范围记录功能和物理证据；不代表完整Core、DDR闭环、CDC/RDC或板级验收。

## 实现范围

[平台合同](../../docs/interfaces/OPTICAL_PLATFORM_BINDING.md)、[review记录](../../docs/reviews/optical-platform-20261202/REVIEW.md)和[地址/profile](../../fpga/targets/ma_x3/optical_platform_binding.json)。新增UOPT本地银行、实际MRMAC/GTM两个原生管理窗口、真实PHY/C27会话组合、板卡GT/ref/GPIO约束。C28实际HIFM平台继续复用；原HIFM源模块、C26生成器、C27及C29源模块均不改。

PHY由原exdes经C26生成器及C30 locked导出派生。导入ClockWizard副本新增USE_LOCKED=true，LOW/频率/自由运行保持；初始实际锁定后连续400管理周期允许GT释放，真实GT done稳定400周期后再给MAC APB/user reset一个400周期脉冲，最终完成POR，运行中的锁定/链路丢失只故障隔离，无自动reset/重放。控制银行GT reset默认assert、模块输出LPMODE=00/Fiber_RST=11，START是一次请求，不代表实际ready。

控制BD显式TX valid=0/RX ready=0；DDR frame engine、capture writer、host初始化runner和标准2.0 Core尚未实现。控制构建可能剪枝payload逻辑，不能据此签核接上DDR引擎后的全部buffer。GT原生窗口有效寄存器访问尚未测试；结构连接及实际GTM数据模型按各自范围报告。

## 发现、修正与验证过程

OP01—21记录建议复核/清单及修改。除最初LR0/driver_value、原生整字桥、实际频率和引用持有要求外，工具发现并修正接口local保留字、嵌套NoC子IP误生成、仿真供体文件路径误筛。真实native-r2/r3的MAC操作返回SLVERR，增加post-GT等待未解决，因此引入并重新验证实际locked/POR资格，不将早期猜测当成已证实根因。

当前控制银行通过真实XPM/HIFM测试（2项测试、4种变异）；posted原生管理错误可锁存并单独阻止START。最终本地回归130项：120通过、10因环境/工具跳过；新增2项已在A7048执行，不把skip当通过。

native-r7官方SIM_SPEED_UP真实MRMAC/GTM功能联仿通过，109340ns结束：MAC原生配置/回读、两帧TX/RX均good、C27第一次warmup尾丢弃1次，独立检查实际60B帧；RX反压保持，实际MAC soft reset后partial frame引用仍占用，清除MAC reset及重试START/GT reset均不释放引用/重开会话。只有原厂16条GTM整数串行桥force；独立reset实验不计入此PASS，正常日志与主控制台的PASS/结束时间相符。该组合验证只有60B，1514B/全槽原生端到端仍留给DDR引擎集成，不能由分开C26/C27结果外推。机器可读状态明确为REAL_NATIVE_IP_FAST_SIM_PASS；full-AM native-r6独立运行中，尚不作通过证据。较早且被OP16取代的native-r5已停止，不作验收。

board-r7真实BD/地址/时钟审计通过，逻辑build指纹fd5ca73b337d3ab9，实际管理钟99999001Hz。新BD名ualink_hifm_optical消除叶子重名。整机综合0 error/0 critical；真实板脚下GTM_QUAD_X0Y9、MRMAC_X0Y3及ref18完成放置，82492/82492网络全部路由。r7 setup +0.009ns、hold -0.065ns/2962失败，未满足时序验收。2961个同Slice RAMD32→FF按当前DCP新提取映射，1个固定SRL按原HIFM方法转换，4个外部异步GPIO仅切首级捕获；paired-r9最终83636/83636网络全路由，setup 0.000ns、hold +0.010ns，setup/hold失败端点均0；全部2961个固定配对保持。中间路由setup负值并非最终报告，最终工具物理综合后满足约束。setup余量为0，不能外推生产参数或主动数据路径的时序稳定性。独立只读checkpoint审计通过：全部26根光口管脚/电平标准及GTM9/ref18/MRMAC3位置准确，固定配对前级setup +0.510ns、后级 +0.951ns，bus skew报告8组均MET；原始r7失败/修复日志均保留。保持原RTL、时钟、不确定度和原厂IP配置。A7048运行根为`/home/a7048/ualink-c30-20261202-r1`。

综合告警逐类审查：原C27已有的payload未复位/浅三项队列映射、HIFM FIFO未消费idle输出、source declaration次序、IP内部未用口保留；Build HI十进制有符号溢出警告不改变32bit packed参数的位型（fd5ca73b）。用户未新增DRC/CDC waiver，原厂IP自带waiver/空匹配警告仍载入。r7 CDC为5 CDC-10、11 CDC-11、48 CDC-15；112 constant-clock端点与4个外部异步输入覆盖分别报告，未宣称完整CDC/RDC签核。读DMA两条COMMON-BRAM碰撞DRC须在映射原语后仿中核对，RTL功能通过不能替代。

未运行/未完成：完整活动数据路径STA、整系统CDC/RDC签核、后仿、真板参考时钟测量/光模块/双端互通、DDR光口闭环、正式DL/PL2.0 Core。2.0正文依赖按ADR-0004继续保留，不混用1.0码流。

paired-r9 routed DCP（远端保存，非release）：`72367556a9111f5a704f107b182cf07963006180cc80d60eb218a77ee67c58ec`；本次chosen.tsv SHA=`0ee596b030e4c657b19d4950f1dd33adb7f5a93054ec2988a1f0de78927acc6b`。HIFM配对算法本体SHA和适配范围见归档method-receipt；固定SRL转换保留原周期/CE/INIT，不改源RTL。后续正式后仿应先提交main并打远端tag，从该版本构建，重新记录DCP/netlist/每corner SDF，不能将本次候选DCP当release。

OP21基于中间setup估计启动了原HIFM Default物理优化比较；r9最终通过后已停止此自有候选，r10不作PASS/失败证据、不纳入交付物理结果，避免继续无必要重跑。

修改后fullreview：26根板脚/电平与厂家记录、三组原生XCI fingerprint、双CPM地址和真实管理时钟已逐项核对；源快照27文件在Mac/A7048一致。功能测试/4种变异、正常native快仿与隔离负向、完整控制候选setup/hold和只读审计均在上述范围通过。CDC-10/11、112 constant-clock端点、4个原始异步GPIO、COMMON-BRAM DRC均保留具体报告，没有据此宣称全系统签核；HIFM原模块和历史C26—29源文件保持不变。下一批为DDR帧引擎/捕获写者及host初始化，不以本批的静态流代替。

C33期间补充收到先前持续运行的`native-r6`结果：[标准AM间隔原始记录](optical_dma_2026-12-02/c30-full-followup/receipt.json)。执行的是清除SIM_SPEED_UP的原始三参数full-only脚本（命令在原始console中），并非当前fast/full选择器字节版本；功能源码/hash完成后与当前核对一致。1531530ns仿真完成、XSim CPU 14778510ms，60B payload及真实MAC计数、反压/reset隔离PASS；仍不含C33/DDR/NoC或真板。此补充不改写原C30已封存confirmation和fast证据，不扩大其物理签核范围。
