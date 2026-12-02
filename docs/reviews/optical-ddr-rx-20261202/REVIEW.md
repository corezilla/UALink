# C32 fullreview：RX完整帧捕获与HIFM写回

冻结main 4c41561ba28b9eaf1e45e0bf4b667a87e56efb6c，已push核远端。原HIFM/C25—31源码不改；只补工程捕获适配，实际NoC/原生光口/host闭环另绑定，正式2.0 Core继续等DL/PL正文。

编码前建议复核/清单（接受）：
- RX01 P1：完整帧范围和64B物理padding必须同时授权；scratch末字/padding归零，完整合法帧冻结前不得启动任何DDR写。独立DDR字节/哨兵oracle及keep/last负向验证。
- RX02 P1：复用实际HIFM写者和fence，依其真实32bit两周期RAM回调；顺序游标避免除12组合路径。已承诺回调不能被fault取消，不能隐藏原写者holding/queue存储。
- RX03 P1：原写者/原fence未检查所有ID，新增调用边界只路由BID/RID=0并保留未完成引用；错误/迟到/非OK不假完成，held AW/W/AR不撤回。
- RX04 P1：沿用原HIFM最后AW最后字地址的顺序readback fence，所有B退休后才读。B/W/帧尾不等于VISIBLE；真实可见性范围引用HIFM，不新增跨master承诺。
- RX05 P1：借鉴C31 TX09，已知result保持、移交buffer不重新获取、idle错误不伪造结果；active故障UNKNOWN/隔离，consume不能清fault或引用。实际B/R错误、反压和held-offer负向验证。

验证：真实四个HIFM模块SHA冻结→独立RAM/AXI/byte模型→边界/错误/变异→100MHz及0.100ns局部物理→修改后复核/提交/push/核远端，再开始下一批。不把局部通过当实际NoC/MRMAC或整系统签核。

RX06 P2（拥有权边界复核，建议修订并接受）：原RX05把源会话状态一直绑定到DDR写回结束，过于保守。帧已完整校验并复制到scratch后，后续PHY失链不再影响这份本地数据，应继续原HIFM写回/fence，供host诊断；总体链路失败仍由C30/runner报告，局部VISIBLE不是链路成功。仅CHECK/CAPTURE仍要求app资格；目标lease与AXI错误在整个写回期间继续隔离。调整对应合同和测试：已冻结帧在fence反压中失链仍等真实R后完成；held AW/W与回调在途故障改用真实目标lease失效触发。没有新增恢复状态或机制。

RX07 P1（实际映射证据补强，接受）：r1 setup +4.245ns、hold +0.004ns、fully routed；scratch实际为5×RAMB36E5及1×RAMB18E5。工具报告RAMB36E5→内部原语时WEBWE[8]不保留，不将其直接waive为无害。[AM007 byte write](https://docs.amd.com/r/en-US/am007-versal-memory/Byte-Wide-Write-Enable)与[属性](https://docs.amd.com/r/en-US/am007-versal-memory/Block-RAM-Attributes)说明该位作用依赖BWE_MODE_B，需读取本次真实属性。接受从实际routed DCP导出DUT cell功能网表，使用AMD原语模型及独立字节/padding oracle复核；不是SDF后仿/整系统验证。mapped模式仅排除依赖RTL内部别名的回调在途/内部RID退休观察，这些保留原RTL测试；其余公共接口检查不改，不能声称映射模式覆盖已跳项。方法依据[UG835 write_verilog](https://docs.amd.com/r/en-US/ug835-vivado-tcl-commands/write_verilog)，不修改原语模型或删除BRAM来凑PASS。

RX08 P2（工具查询，接受修正）：primitive-r1用scratch_reg_bram*名字同时匹配了BRAM的写使能LUT辅助单元，读到第一颗BRAM属性后按非RAM拒绝，尚未导出/仿真。过滤改为名称与实际RAMB36E5/RAMB18E5类型同时约束，仍须恰好5/1；36K单元额外断言实际BWE_MODE_B=PARITY_INTERLEAVED，其他模式不能忽略WEBWE8。失败输出保留，在fresh primitive-r2重试；不改变设计/约束/模型。

RX09 P2（实际抽取边界，接受受限适配）：primitive-r2导出成功，五颗36K均确认PARITY_INTERLEAVED；实际cell导出端口是优化后的父层网络名且常量/低位已折叠，不能手猜成原RTL端口。接受同时导出未改的完整注册夹具功能网表及DUT cell网表；派生测试wrapper仅旁路原夹具中明确的无条件输入/输出寄存器，保留真实父层组合/时钟原语并连接原导出的DUT。每个被旁路FF必须匹配原probe的端口_q_reg白名单、同一bclk、CE恒1/复位无效；其他时序单元或未知边界拒绝，不使用force、不修改原始网表/AMD模型，不复造PHY/NoC接口。wrapper是功能检查的显式切口，绝不声称包含这些边界寄存器的延迟或SDF时序。

RX10 P2（真实父层线网别名，接受）：第一次wrapper准备在awlen_q_reg[0]因Q连接实际\^awlen别名而拒绝，尚未调用仿真。父层原始assign表显示恰好三处同位序别名：awlen[2:0]、result_error[2:0]、w_accepted_bytes[31:6]，其余位由真实常量网驱动。增加只读解析并核对这三处实际assign，FF白名单/CE/R/clock/1390数量检查仍保留；未改网表、位序或常量，也不做泛化猜测兼容。原失败日志保留，fresh primitive-sim-r2重试。

最终修改后验证：134项本地回归124通过10环境跳过；87个完整帧/12种变异通过，CBCB在途故障、空闲异常B准入、源PHY在完整帧冻结后独立均覆盖。真实100MHz/0.100ns注册边界setup +4.245/hold +0.004ns，全路由；余量仅4ps，不外推完整系统。实际5×36K+1×18K、全部36K PARITY_INTERLEAVED核对，mapped cell+真实父层组合/时钟原语功能87帧通过。1390个显式无条件probe FF旁路清单/三处实际线网别名原样保留，原DUT和原始导出网表/AMD模型未改；两个内部别名观察只在RTL模式，不声称mapped覆盖。

源/交付检查：本批8源码在Mac/A7048一致，四个HIFM原模块均匹配冻结SHA，旧UALink模块未改；源/证据hash与静态合同链接检查通过。raw工具报告的尾随空格/EOF空行不改写，diff检查只排除artifact目录，其余全部检查。实际NoC/CPM/DDRMC/原生光口/host、全STA/CDC/RDC、SDF/真板/正式DLPL2.0 Core保持OPEN。按授权提交push/核远端后才进入下一批。
