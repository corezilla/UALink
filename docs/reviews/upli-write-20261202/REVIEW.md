# C22 fullreview、建议复核与清单

基线e28dbd03892335b8c523d6db6ee68b4923e6e644；开始前worktree干净，单代理。Common2.0相关条款逐段核对，规范PDF本地保留。

|ID/级别|证据/风险|建议复核及实现/验收|
|---|---|---|
|WT-01 P1|§2.5 pp41—42 TDM使N>1每port有效每N周期出现，旧连续描述未写适用slot；§2.7.7 OrigDataVC必须匹配ReqVC|接受，本批冻结N1/Port0，VC同源；修文档范围，不发明多port调度；真实单port测试|
|WT-02 P1|§2.8 pp80—82标准单/双操作数Atomic都单OrigData，不能套WRITE四beat/私有ADD64|接受，is_atomic要求beat_count1、原样携带已验证操作旁带；非法多beat拒绝，不猜opcode或执行原子|
|WT-03 P1|§2.7.8 p71首Req/Data同时、完整信用且连续；上游/DDR数据可停顿|接受，先收全单槽，4×586bit，不reset payload，同步预取+每拍下一地址；独占C20 req/data银行，预先满足全部Pool/VC需求，无共享快照消费者|
|WT-04 P1|缺数据/信用或enable下降可使中途断流；slot早释放会覆盖/把sent当远端完成|接受，WAIT不借未来信用，burst忽略enable，SENT握手前不复用；sent只局部序列化事实，tag/响应context由owner保留|
|WT-05 P1|Common §3 RAS与§2.7.7 data poison；BE是控制，不能数据poison掩盖BE损坏|接受，局部data64bit分组parity、BE+poison保护，data错继续但poison、控制错隔离/uncertain；state/request/credit完整RAS仍OPEN|
|WT-06 P1|旧浅存储异步大选择/全reset/输入ready反馈会拖时序，软件oracle可能掩盖真实bank/连接问题|接受，同步读、唯一COLLECT写、payload无reset、注册物理边界显式BUFG；实际C20+C21 RTL联接、自检数据/信用及受控变异；默认宽度真实VP1502内部setup/hold，检查映射|

清单：合同冻结→新leaf/独立自检→失败原证据/修正→实际综合/布局布线→修改后复核+回归+静态门禁→提交push核对远端。本批不实现HIFM新驱动/总线、全UPLI codec、Read旁路、多port或全Core RAS；逻辑架构不新增顶级连线，图仍引用OmniGraffle。

WT-07 P2（实际测试夹具）：首次data/BE位翻转注入比同步预取晚一拍，参考期望修改但DUT已缓存旧数据，导致payload mismatch。接受在最后load任务返回的负沿、首次同步读之前注入；保留原失败。首轮两个parity变异也被该基线失败掩盖，不能算有效证明；修后先显式运行通过基线再做变异，最终9变异均在预期场景失败。

WT-08 P1（真实综合）：r1四个payload对象报Synth8-7186，ram_style被忽略，全部展开成FF；两处不同读表达式未形成规范单读口。另物理夹具遗漏hdr_ready/load_ready输出，Synth8-7071/7023报警，无法覆盖这两个接口时序。接受把同步读统一为一个地址mux/使能、一个数组read表达式；补接并注册两ready端口，最终r2重综合、检查实际RAM资源/警告/完整端口/时序，不用属性注释当RAM映射证据。旧r1只保留调查证据，停止本任务该旧构建，其他任务不动。

WT-09 P1（复核发现）：仅在合同要求上游已安装响应context，发射RTL没有显式资源事实输入；§2.7.8 p71要求发Request前能独立sink响应。接受增加私有response_reserved（真实响应owner的当前事务预留事实），WAIT必须为1、FIRST/BURST丢失则隔离；SENT不释放此预留，生命周期直到真实响应/隔离仍由owner负责。补充分配前禁止发射与本地sent后预留独立的反例；不新建响应队列或HIFM接口。r2已证实单读表达式映射42个RAM32M16且无综合警告，但增加资源门禁改变源码，最终须r3重跑物理，不借r2结果交付。

WT-10 P1（真实边界反例）：WT-09只在WAIT检查response_reserved，若预留在进入FIRST后、首个采样沿前撤销，ReqVld仍高，新增负例4配置均复现。接受最终Vld也受同一资源事实限定，立即禁止首笔并隔离未发槽（uncertain=0）；已发时仍保持uncertain。移除“断言输入未变”的无意义证明，改查真实输出/计账。原失败留证；此处是修正前批新加门禁的边界，不增加新的响应系统。最终r4重新物理，不使用r3。

WT-11 P2（修改后文档一致性）：合同“fault时信用保持”易理解为本地控制fault冻结全部bank，但合法返回必须继续接收，代码C20只有bank自身fault才冻结。接受澄清保留信用所有权、继续接收合法返回，不能清零；追加部分发射后本地控制fault期间返回Request/Data信用的真实账本测试，并用错误屏蔽返回变异验证。只改合同/测试，不改已通过r4物理源码。
