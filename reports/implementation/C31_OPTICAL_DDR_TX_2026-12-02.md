# C31：真实HIFM DDR读取到光口APP帧发送器

基线21c6f8c9d78c3868334c4ac6929d18ae237f2a4a已push且远端一致；本批新增[发送器合同](../../docs/interfaces/OPTICAL_DDR_TX_ENGINE.md)，复用C25真实HIFM读DMA，将512b源字以96B固定整理buffer接成384b app帧。原HIFM/C25/C27/C30源码不改。C30控制BD仍为空闲流，尚未绑定此活动引擎；不是标准Core、原生MRMAC组合通过或DDR光口闭环。

局部RTL验证通过：14种长度×14种非对齐/4KiB跨界偏移，另加tail stall与连续新epoch用例，共199帧。独立oracle由实际DDR地址生成字节；接受后立即改写描述符输入，验证参数冻结。覆盖whole-frame range拒绝、app/AR/R反压、最终app尾未接受不得QUEUED、晚块DDR错误、held app/AR故障保持、未知结果consume后仍隔离、已QUEUED后源租用可释放。八种变异均被oracle拒绝；初次两种变异报错字符串过窄的测试失败单独保留，不算DUT失败或最终通过日志。

Verilator无本批模块警告，无Error/latch/combinational-loop/multidriver；复用HIFM DMA/C25已有宽度/未用信号等警告完整保留。工具结果不冒充RTL功能仿真。100MHz/0.100ns setup与hold不确定度的真实VP1502注册边界r1全路由，初始setup +3.592ns、hold -0.065ns，不满足物理验收，失败已分类归档；最终修复结果见下文，未降低时序要求。

[fullreview](../../docs/reviews/optical-ddr-tx-20261202/REVIEW.md)记录输入、建议复核/清单与修改后检查；机器可读confirmation只按具体测试/物理范围标记。未完成：实际NoC绑定、MRMAC/GTM活动组合、RX捕获写者/可见性、host runner、整机活动通路STA/CDC/RDC、后仿/真板及正式DL/PL2.0 Core。

TX09复核还发现已QUEUED结果反压期间，源组件故障诊断会重写结果并重新声称已释放租用。显式诊断指示注入在旧版复现，当前修正为只在active生成UNKNOWN；空闲故障不伪造job结果，已完成结果保持，源拥有权不重新获取。注入日志明确不是实际迟到AXI响应复现。旧版paired-r2 +3.910/+0.010只留作历史；修正版r3 +3.912/-0.065按新DCP重新分类，最终paired-r4 setup +4.041ns、hold +0.010ns通过。测试计数补上此前漏计的lease-release 60B帧，完整帧为199。

最终物理验收仅为100MHz/0.100ns setup/hold预算的注册边界叶子：7942/7942 routable nets全路由，641个固定配对全部保留，前级setup +6.314ns、后级 +4.335ns。routed DCP SHA=`0bf5a021136327fe70bfc44ec4eaff233d04b833341a56e62a754894857c4c2f`，远端`/home/a7048/ualink-c31-20261202-r2/physical-paired-r4`。方法本体仍留在冻结HIFM，仅适配实际端点白名单/census与输入SHA；未改源RTL/周期/不确定度，无新增时序例外。此夹具不具备真实NoC/光口顶层的时序边界，不能替代活动整机STA或映射原语后仿。

修改后fullreview与验证：最终RTL/8种变异通过，完整132项回归122通过10环境跳过；Mac/A7048的9个相关源码指纹一致，源代码/文档diff与静态合同检查通过。原样工具报告包含尾随空格/EOF空行，保留原字节与SHA，diff空白检查只排除该artifact目录。旧RTL/旧映射/失败和诊断注入证据均独立归档，未冒用旧时序。接下来实现RX捕获/原HIFM写者与fence，不将本批局部通过当作实际DDR光口闭环或全部编码完成。
