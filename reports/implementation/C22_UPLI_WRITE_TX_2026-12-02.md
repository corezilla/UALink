# C22 单port WRITE/Atomic准备与发射控制

2026-12-02；基线e28dbd03892335b8c523d6db6ee68b4923e6e644。按fullreview、建议复核、清单、修正、修改后验证交付。规范依据与输入hash见[评审](../../docs/reviews/upli-write-20261202/REVIEW.md)和[合同](../../docs/interfaces/UPLI_WRITE_TX_CONTRACT.md)。只上传本项目设计结论和引用，规范原件不入Git。

## 行为及buffer

新增[RTL](../../rtl/endpoint/ualink_upli_write_tx.sv)，真实实例化C20 Request/Data两个独占信用银行，消费C21方向信用/双向beat许可；N1/Port0、自然位置WRITE1..4 beat、预定义Atomic1 beat。Req/OrigData VC同源，数据Pool选择可逐beat不同。不解释默认128bit prepared request_fields、不实现标准opcode/地址/长度验证或Atomics执行，不能接私有ADD64/紧凑数据直接冒充标准。

单槽4×586bit=2344bit（data512/BE64/poison1/data parity8/BE+poison保护1），无payload reset；合法COLLECT单写、唯一同步读地址+预取寄存，先收全再发。Request/Data全部信用、InitDone资格、真实response_reserved及连接许可满足后，Req与首Data同拍、后续每物理周期连续。仅N1适用；多port TDM未实现。

enable下降不切断已启动burst；SENT背压下不复用buffer。sent只表示数据已离开本叶子，应用tag/响应context仍等真实响应/隔离，不等于Atomic执行、Write Response或DDR/对端可见性。控制/连接/信用fatal故障后不自动恢复/重发，已发保持uncertain，buffer与引用保留到既有协调隔离/reset。

局部data64bit分组parity错误传poison，BE/poison控制保护错误隔离；标准OrigData八组even parity、BE/字段/valid parity分别生成。此局部保护不是完整Core RAS；request/credit/state保护及标准Request字段parity仍OPEN。

## 验证与实际修正

[单元日志](upli_write_2026-12-02/unit.txt)：MAX7/255 × REQUEST_W32/128，4组真实C20+C21+C22联仿，每组271笔正常序列，另有隔离负例。独立payload字节pattern与事件信用账本逐拍核对，非从DUT接收值反推期望。包括所有WRITE1..4 beat Pool mask、4 VC/请求Pool两选择、Atomic1 beat与非法多beat、整数据/两类信用/初始化/半连接/响应资源等待、同时返回/发射、enable中途下降、SENT保持、data/BE位翻转、部分发射后连接丢失及uncertain。

12项受控变异均被捕获：跳过初始化、多beat Atomic、缺响应预留、数据只够首拍、漏Req、enable断流、早释放、旧预取、忽略控制保护、掩盖data poison、首拍前撤销预留仍发出。变异先验证同版基线成功；早期错误基线导致的失败不算有效变异证明。

实际修正：首轮注入比同步读晚一拍，修夹具注入时机，保留原失败；r1综合RAM属性被忽略、4个对象展开FF，改成单一同步read表达式后r2证实RAM32M16映射；夹具漏接两ready已补齐。复核再加入真实响应owner预留门禁，最终物理必须重跑同版r4，不借r1/r2/r3调查结果交付；WT-10首拍前预留撤销的真实失败也已复现修复。详见评审WT-07—09。

## 物理边界

[可复现Tcl](../../scripts/ma_x3_upli_write_ooc.tcl)、[默认参数注册夹具](../../verification/physical/upli_write_probe.sv)，真实VP1502 Vivado2025.2，显式BUFG、4ns。全部接口含两ready均注册并观察，五项物理源码本地/远端hash核对；真实资源/时序见[确认记录](upli_write_2026-12-02/confirmation.json)。外部OOC IO无板级约束、非全Core/多port/实际协议频率或整板签核，不用假定时钟/false_path掩盖反馈路径。

128bit仅为测量旁带宽度，不是完整标准Request字段预算；实际codec位宽确定后须重新映射/时序。完整回归[日志](upli_write_2026-12-02/suite.txt)：106项，104通过、2项本机工具不可用SKIP；未修改的MRMAC原生联仿未重跑，不将SKIP作为新PASS。

本地事务RAM和586bit预取寄存需分别预算，不替代上游job源区。没有新增DDR访问，不改变staged每job一次预取；不直接编码光口帧或释放C11/C12/DL replay资源。

最终r4实际结果：250MHz setup +0.167ns、hold +0.035ns；C22含两C20银行909 LUT（573逻辑+336 LUTRAM）/915 FF；完整注册夹具944 LUT/2498 FF，无BRAM/URAM/DSP。payload映射42个RAM32M16；2185个可路由net全布通、routing errors0，内部no_clock/未约束端点0。综合0警告；OOC driverless输入/无IO delay及RTSTAT-10输出无routable loads警告按外部边界保留，不称完整板级DRC。

最紧setup为read_word_reg[546]/C→data_bank/initial_capacity_reg[1][4]/CE（14逻辑级，data3.601ns，其中route2.492ns）；不是只检查D路径。最紧hold是payload RAMD32 CLK→read_word_reg[153]/D（data0.127ns）。当前虽通过但裕量小，后续增加位宽/端口/仲裁或改变物理集成必须重新收敛；不加false_path/multicycle豁免、不将本结果外推生产。

WT-11已澄清：本地隔离保留信用所有权，仍接收合法Request/Data返信用；新增真实返回账本测试及屏蔽返回变异均验证通过。只有bank自身fault才冻结该bank。最终12项变异、全回归106项（104通过2跳过），仅合同/测试变化，已通过r4物理源码未改。
