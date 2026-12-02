# C22 修改后复核

单代理多维复核，不称独立同行批准。基线和输入合同hash见input-manifest；最终源码/真实物理证据另有confirmation校验，不将r1/r2/r3调查结果用于交付。

|清单|修改后结论/验收|
|---|---|
|WT-01/02 规范适用|N1/Port0；VC同源，预定义Atomic限制一beat；完整Request语义、地址/长度/BE权限和操作数布局由上游验证，不能直接套用C04或私有ADD64|
|WT-03/04 资源/时序|单槽COLLECT收全、同步预取，独占两C20银行且所有所需信用/初始化在首Req前满足；同拍首Req/Data、随后连续，enable下降不截断；SENT保持至真实本地交接，不退休远端响应/tag|
|WT-05 保护|data64bit组parity错加poison、BE/poison控制错隔离；已发故障保持uncertain/槽，未发故障unknown=0；不是完整控制RAS或ECC纠正|
|WT-06 验证独立性|真实C20+C21+C22联仿，字节pattern和事件账本独立核对，全部Pool mask与四VC；先证明基线通过再做变异；原有叶子源码未改，HIFM/ABI未改|
|WT-07 夹具缺陷|翻转发生在同步读之前，原失败保留；修后data poison、BE隔离及对应变异实际被验证，旧错误基线的变异结果不算通过|
|WT-08 实际综合|单地址/单read表达式、无payload reset；真实42个RAM32M16映射，不用ram_style注释替代事实；两ready已接入物理注册观察，不保留未连接端口警告|
|WT-09/10 响应资源|增加真实response_reserved事实，WAIT与最终Vld同时限制，FIRST边界撤销反例4配置均修复；SENT不改变独立响应owner生命周期；无新响应队列/管理总线|

最终RTL测试MAX7/255×REQUEST_W32/128共4组，每组271笔正常序列及多类隔离负例通过；12变异均捕获。完整回归106项，104通过、2因本机Vivado/XPM不可用SKIP；旧远端证据保留，不重跑未改MRMAC原生联仿。物理仅默认128bit旁带/四槽/255信用、250MHz注册组合，生产实际位宽/端口数/时钟仍需重测。

输入response_reserved及rx_prepared必须绑定对应真实资源owner，不能常量1冒充生产准备；测试夹具给定准备只在其自检范围成立。0..255默认信用是测量包络，不是标准规定接收容量。出现控制/连接/信用fatal后无自动重试/释放；UPLI reset不代表DDR副作用取消。

最终r4实际结果：250MHz setup +0.167ns、hold +0.035ns；C22含两C20银行909 LUT（573逻辑+336 LUTRAM）/915 FF；完整注册夹具944 LUT/2498 FF，无BRAM/URAM/DSP。payload映射42个RAM32M16；2185个可路由net全布通、routing errors0，内部no_clock/未约束端点0。综合0警告；OOC driverless输入/无IO delay及RTSTAT-10输出无routable loads警告按外部边界保留，不称完整板级DRC。

最紧setup为read_word_reg[546]/C→data_bank/initial_capacity_reg[1][4]/CE（14逻辑级，data3.601ns，其中route2.492ns）；不是只检查D路径。最紧hold是payload RAMD32 CLK→read_word_reg[153]/D（data0.127ns）。当前虽通过但裕量小，后续增加位宽/端口/仲裁或改变物理集成必须重新收敛；不加false_path/multicycle豁免、不将本结果外推生产。

WT-11已澄清：本地隔离保留信用所有权，仍接收合法Request/Data返信用；新增真实返回账本测试及屏蔽返回变异均验证通过。只有bank自身fault才冻结该bank。最终12项变异、全回归106项（104通过2跳过），仅合同/测试变化，已通过r4物理源码未改。
