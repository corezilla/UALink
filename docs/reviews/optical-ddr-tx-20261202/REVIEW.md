# C31 fullreview：DDR帧发送器

输入冻结21c6f8c9d78c3868334c4ac6929d18ae237f2a4a，C30已push并核远端。原HIFM、C25/C27/C30源码不改；新增工程framer，不伪造标准码流/NoC绑定。

建议复核与修改清单（编码前接受）：
- TX01 P1：512b读取与384b app口不整除。使用96B固定追加/48B固定移出reservoir，明确占用0/16/32B追加及全帧计数；独立字节oracle覆盖64/256/48边界，不能把块last接帧last。
- TX02 P1：最后一块错误不得发布不完整帧；整帧范围先检查，C25每块prepared成功才接data，最终done后才发LAST；错误保留C27 partial和源引用，无自动重放。
- TX03 P1：fault不能撤回已提出的app offer。offer独立于FSM故障状态，payload/keep/last保持到真实握手；故障后无新offer，consume不释放quarantine。
- TX04 P1：本地queued不代表链路完成。结果明确仅C27接管帧尾，C30原控制构建不冒称整机活动数据通路；真实NoC/原生MAC/host闭环另验证。
- TX05 P1：源lease不得中途变化，不能只校验首个256B。冻结整帧参数，先核整个range/溢出，覆盖末块越界、租用失效及app资格丢失。

验证清单：真实HIFM DMA源码SHA核对、RTL边界/负向和关键变异、局部100MHz物理样本（若工具可用）、合同/源hash/范围核对；必要检查通过后提交push核远端，才进入捕获写者批次。

验证建议复核：独立oracle由真实AR地址生成DDR字节，不从DUT内部数据/预期指针取答案；14种长度×14种偏移之外增加最终app尾反压、已queued后源lease释放、描述符输入接受后立即改写、晚块DDR错误、held app及held AR故障、quarantine结果consume。首轮原DUT197帧通过，但两种变异的预期报错字符串过窄（实际更早被keep/QUEUED oracle检出），修正测试诊断预期，保留原失败日志；不修改DUT去迁就测试。新增consume清fault的变异应被拒绝。

物理清单：按实际100MHz名义管理/app域测局部注册边界，setup和hold不确定度均0.100ns，不因已知C25 RAM短路径而省略hold预算。该夹具不是协议兼容的顶层绑定；若有违例须分类、修正后重验，不将其冒称NoC/MAC整机通过。

TX06 P2（文档索引，接受）：remaining表仍将C28/C30已交付的管理/光口控制列为全缺，且建议重新选择目标版本。更新当前表和C30/C31进展，明确2.0决定、活动通路缺口，不改历史报告。
TX07 P2（oracle/语义复核，接受）：byte oracle增加高32/48bit地址混合，并独立检查每个实际AR全64bit范围；准备tag异常而C25 error=0仍为UNKNOWN/2，文档明确source_error=0不表示正常。60—1514B是完整pre-FCS app帧，调用者提供帧头，C31不悄悄新增以太封装。

TX08 P1（实际物理失败，待分类）：C31 registered-boundary r1为fully routed，setup +3.592ns，hold -0.065ns。保持100MHz/0.100ns setup/hold预算；不能将RTL PASS当物理通过，也不能以HIFM复用为理由忽略。接受先引用未改C30只读census helper，严格只将fixture root改为dut/prefetch，原helper SHA固定；依据真实失败原语/map/前后级预算决定HIFM配对修复。失败DCP routed SHA=4b80959789eff3f94a7b92345b8d1c84d5f6eb93c5662724b7cc58599fdf19b4，placed SHA=bb2b145427c354928fe3f6d9cb9f0066befd4ed6155ffcdea7d399904f151f2d。原RTL不改、不预先接受未分类端点、不复制旧LOC。

TX08分类结果/建议复核：641个失败均为同Slice RAMD32→FDRE/D，其中C25 payload/read_word 577、HIFM读DMA keep 64，无其他未分类路径，47组；前级setup +6.281ns、后级 +4.092ns。接受引用冻结HIFM fc4_r11_qdma_pair_route.tcl原算法，仅适配本次641/47 census与明确端点白名单，输入map SHA=705d19e9942bb743f8653546366eee55478203181c4e54347389303fecb584e6；不套用C30 LOC，不改源RTL/时钟/0.100ns预算，无需SRL转换。结果须全局setup/hold非负、全route、641位置保留并复查前后级setup。

TX09 P1（修改后响应/租用复核，接受最小修正）：当前实现将pre_fault不分状态转换为新UNKNOWN，若在已QUEUED且结果被反压时收到此诊断，会重写已提出结果，并由QUARANTINE状态重新声称拥有已释放源租用。正常C25合法完成不要求出现此时序，故不能宣称真实DMA已复现；用显式C25故障指示注入单独验证状态边界，不能混作实际DDR响应测试。接受仅在active传输生成UNKNOWN；已完成结果保持，空闲故障只隔离通道不伪造job结果。source_owned由现有UNKNOWN标记区分活动故障和已结束事务，无新生命周期/自动恢复机制。修正后重新运行RTL与物理，r2 setup +3.910/hold +0.010仅是旧RTL历史结果，不冒用于新源码。另修复测试计数遗漏：lease-release用例的60B完整帧此前未加completed，应为199个完整帧。

TX09后物理重验/复核：r3 routed SHA=d52a8e1a9e9eef4a894520348bc809ec29422325f58d723d2cdf6f3ad01e6a70，实际setup +3.912、hold -0.065；新census仍641/47（577 payload、64 keep，无未分类），前级 +6.347、后级 +3.959。接受只更新本批配对适配器的输入白名单指纹/预算：placed SHA=5c6e185626034c449f3c1cbee453f5ac8b96f95663e34363a530c606dd6fc666，map SHA=5190fdb0cb9df9ea95885474bd7d7b8d494f99c1ebe4daaf56ce3f735b4e3ffa；原算法、641/47范围、RTL和0.100ns预算不变。r1/r2旧RTL和适配器另存历史，不冒用到最终证明。

最终修改后复核：TX01—09清单均按有限范围关闭。TX09后的正常RTL199帧/8变异通过，完整132项为122通过10环境跳过；明确两处C25故障指示force仅用于诊断状态边界，不冒称源DMA迟到响应。最新pair-r4 global setup +4.041ns、hold +0.010ns，7942/7942全路由，641个固定配对保留，前级 +6.314ns/后级 +4.335ns。原HIFM/C25/C27/C30模块未改，配对算法SHA及原0.100ns预算保持。模块级DDR/光口文档按既有结构只补新增实现及引用，同步元数据版本，不重写HIFM设计。

范围/交付检查：实际NoC绑定、原生MAC组合、RX写回/host、整机活动STA/CDC/RDC、后仿和真板仍未运行/未完成；正式DL/PL2.0 Core依ADR等待。手写源码/配置/文档diff空白及静态合同通过，原工具artifact的空白不改写以保留SHA。源/证据manifest逐项核对后按授权main提交push，确认远端一致才进入下一批。
