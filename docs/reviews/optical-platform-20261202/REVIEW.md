# C30 fullreview：真实光口平台

冻结699276a，C29已交付并核对远端。HIFM/C28原模块不改；在实际C28 BD上增量接光口，不能将零流量控制构建说成DDR闭环/标准Core。

- OP01 P1：例程注释rate=2与实际GTM XCI LR0/已通过TB rate=0不同。接受按真实LR0=25.78125Gb/s、LR1/2=NA固定0；driver_value maincursor77/pre/post0，不能照抄旧注释或把未接cursor留Z。实际模型和IP配置receipt验证。
- OP02 P1：不能用GT/Core reset清C27引用。接受全局协调reset唯一清epoch，START显式且一次，真实PHY资格/失效监测只关闭新准入与上报；无软件强制清未知引用。
- OP03 P1：nominal100MHz不等于实际99999001Hz，复用C28教训，外层接口只关联真实clock，不固定freq；native时钟保持真实ClockingWizard/GT来源。
- OP04 P1：原生MAC/GT无WSTRB，管理接口必须经过C29桥并暴露quarantine/pending，不丢WSTRB或假完成；post-write检查状态/实际配置回读。
- OP05 P1：GT9/ref18和MAC3能否物理组合仍未证明。接受真实N/P与GPIO约束和实际工具物理验证；不强塞无效EXDES GUI值，不waive placement/clock错误。
- OP06 P1：raw status跨域/事件计数不能猜。接受独立XPM flag同步、仅sticky观察到的error level，无全事件/无错误证明；C27的reset捕获和上层进展watchdog保留。PRESENT/LOS不猜极性，模块默认输出按余工0/1。

清单：新增本地银行/PHY与C27接线/管理桥→真实XPM接口测试→真实IP模型初始化/数据字节oracle→在C28 BD新增真实三个管理窗口/顶层引脚→真实工具连接/物理验证→修改后review/提交/push。后续DDR frame engine不提前假接、标准2.0字段不自行填空。

OP07（控制准入复核）：START/GT reset均不得越过已存在的管理quarantine/pending或C27故障。接受本地银行拒绝此类控制写，保留只读诊断；原生posted写必须由上层检查本地状态与寄存器回读，不能把CPU返回当B成功。GT reset不是光模块Fiber_RST，也不是清C27引用的reset。

OP08（验证脚本修正）：native-r1在准备阶段失败，未进入仿真。`get_files *ualink*`会匹配完整输出路径中的ualink而移除vendor源；修正只匹配`file tail`的ualink_* HDL。原工程只读克隆，失败目录保留，新目录native-r2重试。不是RTL通过证据。

OP09（实际BD发现）：board-r1真实NoC编译完成，但BD 41-1367提示接口名local是HDL保留字。接受仅将接口元数据名改uopt，保留local_* RTL端口/银行地址/状态语义；更新实际BD和审计消费者，在全新board-r2构建，不waive此critical warning。native-r2用于先发现功能问题；最终runtime必须对应更新后源码或重跑。

OP10（生成脚本）：board-r1在生成阶段把嵌套NoC子IP也传给generate_target，Vivado 12-3563拒绝；改为只生成新导入的三个原生IP，BD由其父target生成。保留失败日志，不能将此前NoC成功升级为完整IP生成/综合通过。

OP11（真实native-r2失败，待验证）：GT done后立即写真实MRMAC RESET收到原生SLVERR（32926ns），不是C29 65536周期超时。原始vendor TB在GT done后还等待400管理周期并先读版本；先在native-r3按真实例程顺序复现/读版本，不把GT done等价于全部MAC管理配置就绪，也不自动重试未知写。最终控制合同应记录实际资格/等待条件及证据。

OP12（状态与实际准入复核）：仅输出app_ready=0不能保证C27自身不继续接管buffer。接受将本地sticky link_fault送入现有C27 Core-loss watcher（不驱动物理MAC reset，不改C27源码）；C27跨域故障路径停止新接管/新offer，同时保持已承诺word及partial frame。真实soft-reset注入必须检查最终C27 fault和引用仍保留。另将vendor post-GT 400周期等待做成可观察bit20，在GT done、两user resetn有效、Core reset均解除后计数；任一资格丢失重新计数，START前需计满。原生窗口仍由上层owner按bit20→读版本→配置/回读顺序访问，不自动重试。

OP13（初始化复核/建议接受）：native-r3增加400周期等待后，真实MAC version读仍SLVERR，故不能将OP11初猜写成已确认根因。C26例程在时钟运行后再assert 400周期reset；HIFM initializer仅在其自身PLL lock后3拍release，不能证明新光口ClockWizard已经lock或MRMAC经历有效复位。接受只在C30导入ClockWizard副本开启locked输出（LOW、频率及自由运行输入不变），C30派生PHY显式导出此信号，新增单次POR：管理域同步lock后连续400周期再release真实MAC/GTM/user reset。之后lock loss只进入已有fault watcher，绝不自动重置引用/重启PHY。全局协调reset才重开POR。C26生成器/供体/既有证据不改。bit21/22分别公开已同步axis锁定和POR已release，bit20/START依赖它们。验证短全局reset后真实POR顺序、原生version/config访问与故障引用保持；实际SLVERR根因仍由新联仿判定，不宣称仅延时已解决。

OP14（trace确认/继续定位）：native-r4仍失败；重跑同一已编译模型、只记录真实信号的VCD显示AR addr=0，真实APB PSEL/PENABLE确已发出；PREADY持续0、PSLVERR保持0，16个管理周期后AXI-to-APB桥超时返回SLVERR。因此不是本地WSTRB/地址拒绝，也不是C29隔离超时。OP13实际lock/POR资格已通过单元/结构检查，但不宣称其解决了APB失败。下一步单独做GT done之后的MAC APB reset实验，实验中只强制reset而非MAC数据/ready/status，严格不计入正常联仿通过；确认有效后用真实RTL reset顺序替代并重新运行只有16条GTM串行桥force的最终test。

OP15（真实综合失败，修正建议接受）：C28 BD设计名ualink_hifm_control与同名本项目RTL控制模块冲突，实际top synthesis将BD实例错绑定到叶子（Synth 8-11365）。C28历史仅BD/叶子OOC通过，未有完整top综合，本批首次发现。只在C30构建中导出C28 BD Tcl、显式改设计名ualink_hifm_optical后重新创建，所有原C28/HIFM源文件不改；最终wrapper/hierarchy/审计/约束消费者统一采用新名。原失败run保留，不把NoC编译当综合通过。

OP14实验结果：同一native-r4已编译模型在33us（真实GT done之后）重新assert MAC APB reset、36us解除，随后真实version读返回00000001（40270ns），此前相同请求超时。实验不是正常PASS证据。接受真实RTL按原例程顺序实现：先实际axis锁定/初始GT reset资格，允许GT启动；GT done同步且稳定400周期后主动assert MAC/user/APB reset 400周期，再release；在此最终POR完成前START被拒绝。中间初始release/后续reset脉冲仅发生未START且无C27数据接管的初始化阶段；DONE后任何PHY/lock loss均只故障，不自动reset。最终联仿回到仅16条GTM串行桥force，重新读版本/配置/流量/故障引用。

OP16（posted管理错误可见性，P1，接受修正）：原生SLVERR虽经C29向上游传播，但PCIe posted写的CPU返回不能保证软件观察到B错误。本地银行需锁存真实原生B/R握手的非OK事件（MAC/GT各1bit），在bit23/24只读呈现，禁止START/GT reset并关闭新增准入；不清C29引用、不伪造peripheral completion、不自动重试。读回配置继续必要。新增同管理域两bit sticky，单元中注入事件验证错误独立于PHY loss也会阻止START且只能协调reset恢复；真实正向联仿检查无原生错误，实际早期APB错误原始trace保留（此前失败不冒充新监测器负向模型测试）。

验证范围复核：C26既有证据为官方SIM_SPEED_UP真实IP功能仿真，full AM间隔另列未完成。C30 native-r5/r6采用full且仍在等待PCS/AM，不能把运行中当失败或完成。脚本增加同C26的显式full|fast参数（默认full），用同一RTL/初始化/字节oracle运行fast功能验收，保留full运行独立报告；不改数据、ready、状态、模型或硬件IP模式来凑PASS。

OP17（调用/输入校验，P2）：board-r6调用误填供体文件路径，已在早期仅停止本次自有Vivado PID 2427017，无其他HIFM任务被终止；目录/日志保留，未作结果证据。构建入口增加供体文件/IP目录存在性检查，避免无效路径消耗完整基座生成时间；在board-r7使用正确供体重新构建。

OP18（真实整机hold，P1）：r7 routed DCP SHA=73da824520526c6c84bce553e1de8d17cf2e5a7c90936bbd84e066674b5ccae1，82492/82492网络全路由、setup +0.009ns，但hold -0.065ns/2962端点。分类为CPM 2320、C25 payload/read_word 577、原HIFM读DMA keep 64（均RAMD32→同Slice FDRE/D），以及SmartConnect复位过滤器固定SRL 1。接受按原语分组处理，不能把它们一概归因CPM，或因OOC已过而关闭。

建议复核/清单：引用冻结HIFM的`fc4_r11_qdma_pair_route.tcl`物理配对算法及`fc4_static_shift_opt.tcl`固定SRL转换；不复制R11 chosen.tsv、不改原HIFM RTL、不放宽0.100ns不确定度、不加宽泛false path。由本次DCP重新导出2961个已核对RAM/FF配对，对CPM/本项目prefetch/其消费的DMA keep严格限定范围；适配只扩展算法的端点白名单与本次实际census计数，算法留在HIFM源文件并核SHA。旧R11 map helper的0.335ns是其历史输入预算，本次CPM实测输入0.325ns、输出1.397ns，不冒称满足旧预算；这次为有风险的局部物理实验，最终必须全局setup/hold非负、全路由及前后级复验，失败继续修，不降低验收门槛。固定SRL由原HIFM转换器保持周期/CE/INIT语义；可变抽头不动。

覆盖补充：4个无input-delay端口为异步PRESENT/LOS。接受只对每个实际输入到已验证ASYNC_REG/首级XPM同步器D脚施加精确false path，二/三级及其他数据/控制继续计时；此为外部异步电平的时序定义，不用于hold修复。112个constant-clock端点与vendor CDC waiver单独保留/审查，不宣称全CDC/RDC通过。原IP自带约束/waiver会载入；“无waiver”仅表示没有新增用户DRC/CDC waiver，修正文案避免混淆。

OP19（适配器校验错误，P2）：paired-r8已完成4个异步GPIO首级约束、固定SRL 1→0和准备布局；随后在HIFM算法首条输入校验退出，尚未进行定点配对。原因是适配后`dict exists`遗漏字典变量的`$`，误把变量名当字典值。修正引用，HIFM原源不变；增加显式可选prepared输入，仅接受本次已完成准备检查点SHA=c6ab56a85b5adab4e482c1129168d2e82ae0a1f1c4e2ce9fa2c70a9b76f5df45，避免重复准备。失败日志保留，不能计入物理通过。完整从r7重建路径仍保留，prepared分支只复用同一方法/同一约束的已核对中间产物。

OP20（验收标签，P2，接受）：C30组合运行使用官方SIM_SPEED_UP，与full AM间隔是不同证据。将机器可读runtime状态明确为REAL_NATIVE_IP_FAST_SIM_PASS，保留60B范围、full-AM未完成及所有未运行项，避免泛称native通过。当前RTL的native-r6 full保留运行；已核对/proc/cwd后停止被OP16取代的native-r5自有进程，原目录/日志不删，不把停止记成失败或PASS。

OP21（物理候选复核，P1，接受有限实验）：paired-r9中间路由hold已为+0.010ns，但setup仍约-0.450ns，尚非最终结论，不能宣称收敛。原HIFM标准stage driver在route前执行phys_opt_design -directive Default，pair工具本身未执行该步。接受在同一r9已合法布局上单独调用冻结HIFM/fc4_iterate.tcl的route阶段（SHA=3ef9c39ef316a01751b3dc9b97febfe51c48531635c5e5a040ec796af4557f40）；输入place.dcp SHA=9afda4e0ddf7b3d8c70d6bee32cf10bc62d948a297c8ed0840941fca9c85a4a3。保持原RTL/约束及2961个固定配对，输出放HIFM DATA，原模块不改。只作同批候选；之后必须核对全路由、setup/hold、固定位置及原光口管脚/时钟，不能凭stage.complete通过。r9原候选保留至最终报告。

物理验收清单补充（OP18/21）：新增只读C30 checkpoint审计，分别核对2961个目标固定FF位置、真实GTM/ref/MRMAC位置和全部26根光口管脚，并导出配对前/后级setup、全局min/max、clock/exception/check_timing报告。它不施加约束或物理变换；只有完整route与setup/hold均通过才标记对应范围，保留CDC/RDC/后仿/真板未签核。HIFM优化方法仍只引用原仓库源。

OP18/21结果复核：paired-r9最终完整报告setup=0.000ns、hold=+0.010ns，0失败端点，83636/83636 routable nets全路由，2961固定配对全部保持。中间估计setup为负，最终router物理综合使其满足约束；不能据中间值判失败或提前宣称通过。基于中间值启动的r10比较已核对自有PID并停止，不作验收，原HIFM源不变。r9为控制/APP静态候选，setup余量0，CDC和映射BRAM碰撞仍需后续活动数据路径/后仿复核。最终只读审计与可复核artifact SHA单独归档。

最终修改后验证：实际只读审计通过26根光口管脚/电平、GTM9/ref18/MRMAC3及2961固定配对；前级setup +0.510ns，后级 +0.951ns，bus skew 8组MET。最终control-tests6为2项/4变异通过，native-r7正常快仿仅官方16条串行桥force、60B字节oracle/反压/真实MAC reset引用保持通过；本地130项120通过10跳过，新增Vivado项另在A7048执行。静态合同/链接/OmniGraffle原文件导出哈希及手写源码/文档diff检查通过。范围/未运行项见C30报告与confirmation；未新增需要本批修正的RTL问题。完整活动路径、CDC/RDC、真板、后仿、GT有效寄存器访问和正式DL/PL2.0 Core仍开放，不影响本批控制增量的有限验收。交付按授权main提交/push/核远端，下一批必须在核对后开始。

交付检查范围：原样Vivado日志/报告包含工具生成的尾随空格和EOF空行，因此全路径git diff --check会报告这些原始证据格式。保留原始字节及SHA，不为消除格式提示改写工具证据；排除该原始artifact目录后的所有手写代码/配置/文档staged diff --check通过。此例外仅为证据格式，不忽略源码空白问题。
