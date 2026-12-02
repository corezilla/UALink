# C30真实光口平台绑定

基线699276a8818b51762299f526a3975bf3f9b65556（已push/核对），复用C28 HIFM构建、C26真实PHY、C27会话和C29原生管理桥。C28源码不改，不复写HIFM基础模块。正式Core继续等DL/PL2.0正文。

## 连接与地址

在C28实际BD上新增光口实例，host_access新增MI连接：+0x5000/4KiB本地UOPT银行、+0x10000/64KiB真实MRMAC、+0x40000/256KiB真实GTM AXI-Lite。原C28诊断+0x4000保持。所有管理接口/原生AXI-Lite使用同一真实HIFM管理钟，继承实际频率，不固定成名义100MHz。

真实PHY从同版原始exdes经C26生成器再作C30锁定信号导出派生，原MRMAC3.2/GTM1.0/ClockingWizard1.0 XCI导入新项目副本后再生成，Clocking Wizard副本仅新增USE_LOCKED=true输出；LOW、输入/输出频率及自由运行配置保持。无第二套CIPS、traffic发生器、MAC数据/ready/status force。当前profile GT LR0=25.78125Gb/s、156.25MHz ref，LR1/LR2=NA；因此gt_line_rate=0，不照抄旧例程注释的rate=2。maincursor=77、pre/post=0来自该GT XCI实际driver_value，非板级电气校准结果。

C27 app TX/RX为384b/48keep/last的100MHz名义AXIS接口；此批控制构建暂不接DDR frame engine，TX valid=0/RX ready=0显式空闲，无数据闭环能力声明。下一阶段在同一实例上接实际DDR读写；不能把这次绑定宣称为标准Core已接线。

## 本地银行（相对+0x5000）

0x00 ID=0x554f5054(UOPT)，0x04版本1，0x08能力0xf（MAC/GT窗口、模块原始状态及本地session控制；无DDR闭环/标准Core）。0x0c状态bits：0 GT reset_done[0]、1/2 TX/RX用户resetn、3/4 TX/RX Core reset、5 RX aligned、6 RX status、7 C27 ready、8 C27 fault、9 TX boundary pending（同步电平）、10/11/12采样观察到的badFCS/RX overflow/TX underflow sticky、13/14 MAC/GT guard quarantine、15 native管理pending、16 started、17 link_fault、18 app-qualified-ready、19 GT最小reset保持已满足、20 post-GT配置等待已满足、21真实axis Clocking Wizard锁定已同步、22初始PHY POR已完成、23/24分别为真实MAC/GT原生管理响应非OK事件sticky。跨域原始flag独立同步，非全域同时快照；短error脉冲可能漏采样，不用观察值0证明无错误或替代逐帧检查。

0x10 GT_RESET，默认1，对应四lane gt_reset_all，非光模块Fiber_RST。START前允许整字写0/1；每次assert至少保持400管理周期后才允许release，基于当前同版例程工作初始化时序，actual100MHz名义约4us。重复assert重新计保持时间，重复release不产生脉冲。0x14 START仅允许写1且尚未started、GT已release、真实PHY资格满足、无guard/C27故障；只接受请求，之后仍须轮询真正C27/app-ready。START在本epoch内不撤回，PHY重来/请求重试不清buffer或fault，只能系统协调reset恢复。

0x18/1c为PRESENT/LOS两bit同步原始值；不猜有效极性。0x20为静态模块输出值（LPMODE=00、Fiber_RST=11，余工上电要求），不主动脉冲。0x24 GT rate=0，0x28 maincursor=77，0x2c loopback=0；0x30/34为显式非零build指纹。同一系统镜像的C28/C30诊断银行使用同一构建指纹。

配置支持仅4B对齐，控制写须WSTRB=f，零WSTRB无副作用；未知地址DECERR、RO/非法状态/不支持值SLVERR。上游错误不自动取消任何原生事务。link_fault在START后真实资格丢失或guard/C27故障时sticky，关闭新增应用准入但不复位C27数据引用；不会把瞬时ready当远端完成或无reset停钟检测，数据进展watchdog由测试owner实现。

## 管脚、复位与验收

100G目标bank111/GTM_QUAD_X0Y9、refclk X0Y18及板级N/P顺序、GPIO bank712/LVCMOS12均用厂家原图和已有器件查询结果；实际放置/路由必须验证。原GT核心XDC没有固定quad LOC，不将例程GUI默认GT8/无效枚举写成板卡事实。MRMAC实际LOC X0Y3保留，是否能与GT9组合以真实工具结果为准。156.25MHz为本profile配置，Si5341板上实际频率尚未测量。

真实native联仿必须经C29桥完成MAC配置/回读，再经本地银行START，覆盖C27共享引用及至少warmup+实际数据的独立校验；仅官方GTM整数串行loopback force白名单。实际HIFM BD验证、NoC编译、完整控制构建物理结果、模型联仿和真板互通分别报告。原生clock warning按C29已定位原因保留，不改合法LOW或模型来消警。

原生MAC/GT窗口保持诊断能力，并不因本地START自动成为配置权限防火墙。实际上层card owner必须在配置阶段独占设备、回读配置后冻结原生配置；运行中直接改写模式/soft reset会产生已承诺数据的未知结果，必须按故障处理并保留buffer，禁止重放。本批真实reset注入仅验证此隔离语义，不是允许自动在线重配置的接口。CPU写返回不能替代原生回读与本地quarantine/pending检查；本批尚未交付host初始化命令。

实际初始化补充：0x0c bit20为post-GT配置等待资格。GT reset解除、GT done[0]和两user resetn均有效、两个Core reset均解除后连续400管理周期计满；资格丢失重新计数。上层先轮询bit20，再读真实MAC version、配置并回读、等待RX aligned/status、START；START也要求bit20，不能凭GT done直接配置/开始数据。此等待沿用该同版例程，既不替代实际AXI响应检查，也不是器件通用训练完成或标准链路就绪。

sticky link_fault同时进入C27既有Core-loss watcher，仅作为会话准入抑制，不驱动物理Core reset；使C27最终停止新buffer接管/新native offer。已提出的AXIS word继续遵守既有握手，未发布partial frame及已承诺引用不因本地故障清空。CSR的raw Core reset bits仍只反映真实PHY。短故障/停钟仍按C27合同与上层watchdog范围解释。

## 存储与时序分配

新增本地银行无payload RAM/DDR副本：两9bit保持计数器、3bit已观察错误、START/GT reset/link_fault各1bit，另有MAC/GT各1bit已观察原生管理错误，共26bit功能控制；B/R保持为2bit valid、4bit response、32bit rdata，共38bit。HIFM五通道TYPE2 skid的数据位为AW 2×15、W 2×36、B 2×2、AR 2×15、R 2×34=204bit（另有valid/ready状态）；XPM独立flag同步45bit、reset同步3bit。上述为优化前逻辑分配，非映射FF结果。每个响应只有管理域写者/读者，B/R反压期间保持，无读清、无日志/快照RAM。

两个原生桥的存储、独立响应/未完成引用和65536周期超时复用C29，整帧TX/RX槽/descriptor/release/native保持字复用C27，默认16槽、1514B上限，不重复制计容量。释放仍按各原合同，link_fault不释放引用。应用/管理为同一实际HIFM管理钟；真正MAC TX/RX clock、reset来源C26；flag与故障watch跨域走XPM，没有新增直接跨域ready链。管理到业务存在注册/同步延迟，不把本地B成功等价于配置完成或光口就绪。实际映射/时序以本批报告范围为准；控制构建的静态空闲端口可能使payload逻辑被剪枝，不能作为接上DDR引擎后完整buffer资源/时序证据。

上电复位补充：新增PHY Clocking Wizard直接输出实际locked。管理域三级同步后，连续400周期保持锁定才允许初始GT释放，期间真实GTM管理及reset_all保持复位。随后同步真实GT done，连续400周期资格满足后主动assert MAC APB/user reset 400周期，再release并置bit22；START在最终POR完成前始终拒绝。bit20还需实际MAC user/Core资格连续400周期。这个次序复用同版原例程在GT就绪后重新复位MAC的要求，初始ClockWizard锁定不等价于MRMAC已正常配置。初始化阶段MAC先随clock释放、再作这次复位脉冲，期间C27尚未START，没有数据接管。

DONE后locked/GT/link丢失不触发POR或引用清理，只进入link_fault与既有C27故障watcher。全局协调reset才重新执行POR。平台POR增量为两个9bit计数器、clock/PHY done与MAC release各1bit、2bit状态，以及lock/GT done/reset三组三级同步，共32bit控制存储，不新增payload副本。HIFM initializer只对原PL ClockWizard锁定负责，不把它等价于新增光口时钟就绪。

真实原生管理B/R握手的非OK事件在管理域锁存bit23/24（合并读/写，每bank一bit）。本地partial/unaligned拒绝未送到原生，不计此事件。已观察到原生错误或同拍发生错误时，app_fault成立，START/GT reset拒绝；若已START，进入既有link_fault/C27 watcher。错误不因读回成功清除，也不自动重试、取消已承诺native引用或复位PHY；仅协调全局reset恢复epoch。C29超时隔离继续独立保留。该状态用于弥补PCIe posted写不能由CPU返回直接观察B错误的限制，实际owner仍须配置回读/状态检查；原生诊断窗口不是权限防火墙，错误后不允许owner擅自重放写。
