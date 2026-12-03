# 完整编码交付的剩余项

2026-12-02；这是当前实现状态，不将独立叶子单元当作完整IP。用户要求所有编码完成，本目标尚未实现。逐批仍须fullreview/修正/验证/commit/push后才进入下一批。

## 本轮已实现

C07本地多tag拥有权/UNKNOWN隔离；C08 ADD64旧值集合；C09模式RTL；C10硬件准备算术/divider/watchdog。之前C01—06的编解码、资源计账、单槽组装/响应保持、READ校验和字节规划保持已有范围。每个实际文件/测试证据见对应reports/implementation与docs/reviews/code-batch-*，不是完整admission/scoreboard/DDR/协议/CLI。

C11已增加独立384bit整帧buffer、真实XPM双向CDC和Non-Segmented keep映射；真实XPM八配置通过，VP1502双方向内部夹具setup/hold通过。见[实施报告](../../reports/implementation/C11_FRAME_CDC_2026-12-02.md)。这只完成独立工程叶子，完整光口/正式Core/HIFM薄绑定仍OPEN。C12进一步组合双向MRMAC用户口数据通路，覆盖注册RX入口、TX反压和本地域诊断；仍无真实MAC/GT联接，见[C12报告](../../reports/implementation/C12_MRMAC_DATAPATH_2026-12-02.md)。

## 必须继续实现，不能标完成的部分

| 对象 | 尚缺实现 | 现在需要的输入/冻结出口 |
|---|---|---|
| 正式UPLI/TL/DL | 正式端口/attrs/路由、VC/pool/信用初始化、codec/opcode/packing、CRC/序号/ACK/重放/训练/恢复 | OI-01/02：目标已固定Common2.0及配套DL/PL2.0；继续取得DL/PL2.0正文并形成逐字段条款表与独立向量，下载状态见规范清单；200G1.0仅历史比较；不把对象序列化做成私有“UALink” |
| 完整多tag admission/scoreboard | 将tag拥有权、header/data队列、N槽payload/response、READ/WRITE/ADD64校验与公平调度连成整体 | 正式UPLI/排序与实际进展资源；生产深度/端口/映射小样；单tag/慢控制单元不直接外推128并发或线速 |
| 光口 | C35原生MAC/DDR客户端模型联仿后的真实NoC事务/host初始化、完整诊断、单板/双板闭环及正式Core承载 | OI-03：MRMAC3.2、免费正式许可、384bit Non-Segmented及C11调试帧合同已有证据；厂家已提供三张局部图、上电LPMODE/RST和LVCMOS12/FEC原则；C30已实现实际MAC/GTM/C27控制组合、NoC管理窗口及真实板脚物理路由；参考时钟板上测量/实际模块与对端仍待验证，PRESENT/LOS按raw呈现，正式Core承载仍需冻结；顶层直接复用HIFM，不能常量ready或自选隧道 |
| HIFM寄存器/DDR绑定 | C34实际顶层生成后的DDR事务验证与主机闭环、prefetch/target仲裁和完整job ABI；C28/C30已绑定诊断管理与静态DDR分区 | OI-04/05：从HIFM现有工程绑定版本/地址/保留ID、服务端口与保护/完成；AXI B/R返回不自行冒充全部可见性或取消 |
| 私有壳管理/任务控制 | CSR字段/mailbox/owner应答、完整descriptor合法性、运行/排空/结果、target租用、首错/快照/有限注入 | 实际HIFM管理合同、持续计时域/各owner CDC与资源/保护事实；C10只提供算术与计时，不代表run_ctrl已完成 |
| 软件控制库/CLI/双端runner | 真实设备资源发现、既有API绑定、全局同步、提交/状态/结果/恢复、测试编排/JSON报告 | HIFM可用API/设备同步/driver完成合同和已分配地址；不新增驱动/设备节点/PIO引擎，不用mock PASS替代设备结果 |
| 全量验证与物理交付 | CLI→真实RTL→真实光口/DDR链路、生产参数映射/综合/STA/CDC/RDC/板卡/独立标准对端 | 同版本RTL/IP/XDC/工具/器件及交付证据；当前单元仿真不是这一层完成 |

## 本轮核对所得的实际依赖

2026-12-02本地已保存四份官方完整规范：200G1.0（253页）、Common2.0（249页）、Chiplet1.01（51页）、Manageability1.0（71页）。原PDF只保存在references/specs/local；[规范下载清单](../../references/specs/download_manifest.json)记录来源/hash。用户确认评估协议后五个官方表单均已提交；128G DL/PL1.0及200G DL/PL2.0只返回已收到申请、稍后联系，尚无PDF链接，不伪称正文已取得。条款映射、目标版本/实现范围及独立验证向量仍由本项目落实，不能再把“完全没有规范正文”列为外部阻塞，也不能把1.0与2.0无依据混用。

已有HIFM源码可确认真实管理请求为group/instance/offset/count/data，fc4_axi_noc_port提供512bit AXI边界，已有fc4_replay.Mmio读写和DMA工具可复用。这是当前工作树的接口证据；MA-X3可构建顶层按用户确认直接复用HIFM，不再要求重新提供。新增地址/全局同步/可见性仍按实际使用处绑定；HIFM工具README本身仍标物理BAR/驱动/DDR地址待绑定。来源指纹见 [implementation_dependencies.json](implementation_dependencies.json)。未修改HIFM。

本项目继续落实的工作及必要平台输入：

1. 本项目按已固定2.0目标研读Common2.0，继续按官方渠道取得配套DL/PL2.0正文并形成条款/向量依据；200G1.0只作历史比较，不要求余工提供协议规范。
2. 本项目消费已归档的余工回复，核对完整光口pin/site/refclk/极性并集成上电控制；不再要求厂家例程或Si5341初始化程序。模块/对端互通留后续硬件验证，HIFM基座直接复用。
3. 本项目在既有HIFM版本上落实UALink管理分组/DDR子区/端口与ID分配、消费可见性/同步API合同；不要求重复交付或验证HIFM基础工程。

未得到这些输入时，以上对象保留OPEN/BLOCKED；没有占位实现、fake done、假定时钟或伪造互通/全部编码完成。纯工程子模块仍可独立演进，但不能因此关闭这些完整系统缺口。

用户确认修订：不得将“未收到厂家原始完整工程”当作“缺HIFM可构建基座”。本项目直接使用HIFM现有工程；仅新增光口连接/IP及UALink资源/接口适配属于增量。

C13已补纯主机有限job参数校验及离线validate-job入口（原C02范围），见[C13报告](../../reports/implementation/C13_JOB_VALIDATION_2026-12-02.md)。不访问设备；不是完整run_ctrl、设备报告schema、真实CLI或HIFM资源授权。

C14已补归档结果的离线语义检查，见[C14报告](../../reports/implementation/C14_RESULT_VALIDATION_2026-12-02.md)；UNKNOWN/首错窗口/验证范围保留真实含义。结果文件检查不代替设备一致读取或工作流完整性结论。

C15已补C12双向组合的三时钟内部夹具物理结果（setup/hold通过、CDC警告及复位审计留证），见[C15报告](../../reports/implementation/C15_MRMAC_DATAPATH_PHYSICAL_2026-12-02.md)。不关闭真实MAC/GT/板卡或整系统签核门禁。

C17/C18已增加复用原HIFM Mmio、group-window协议与bounded_dma的主机薄绑定，见[报告](../../reports/implementation/C17_C18_HIFM_THIN_BINDING_2026-12-02.md)。真实HIFM窗口RTL/文件子区测试通过；新增CSR硬件endpoint、实际资源分配/设备访问/可见性与完整CLI仍OPEN。

C16已完成真实AMD MRMAC/GTM串行环回与C12的显式fast联仿：52发、50好帧交付、5629字节独立校验、坏FCS隔离及恢复、真实MAC计数一致，见[C16报告](../../reports/implementation/C16_NATIVE_MRMAC_COSIM_2026-12-02.md)。标准AM间隔full模式、生产MAC控制器、板级光口和正式Core承载仍OPEN。

C19已按已下载Common2.0/200G1.0等正文完成相关设计维度fullreview，修订版本隔离、UPLI信用/发射/自然字节lane、两种读响应、TL独立信用、Core数据/控制保护及管理角色，并统一staged每job一次预取。见[发现与修订](../reviews/normative-design-20261202/01-findings.md)。下一批先实现有独立条款依据的单port单通道UPLI发送信用叶子，不把全部Core停在“缺正文”。

C20已实现单port单通道UPLI发送信用叶子（四VC+Pool），详见[C20报告](../../reports/implementation/C20_UPLI_TX_CREDIT_2026-12-02.md)。连接FSM、跨通道整事务发射预备、TL信用、数据/控制RAS和正式链路仍OPEN；不改变已有HIFM模块。

C21增加[UPLI连接控制](../../reports/implementation/C21_UPLI_CONNECTION_2026-12-02.md)，区分方向信用与双向beat许可；接收资源准备仍须绑定真实buffer owner，生产RAS/UPLI数据适配、发射调度及整体Core保持OPEN。

C22增加[N1/Port0准备/发射叶子](../../reports/implementation/C22_UPLI_WRITE_TX_2026-12-02.md)：本地单槽/自然位置/响应预留及双通道完整信用，不含多port TDM、标准Request语义codec或Atomic执行。生产control RAS、完整响应接收/关联及实际HIFM服务绑定仍须逐级实现，不将本地sent作为远端完成。

C25增加[真实HIFM读DMA预取适配](../../reports/implementation/C25_HIFM_DDR_PREFETCH_2026-12-02.md)，完整冻结和lease引用保持、AXI响应校验及故障隔离已有RTL/内部物理证据。不是管理保护入口、target或整板绑定，紧凑字节仍需UPLI自然lane适配。

C26增加[原生MRMAC/GTM wrapper](../../reports/implementation/C26_MRMAC_NATIVE_PHY_2026-12-02.md)：实际Narrow/384b端口与C12联仿通过，MODE/FEC回读及字节/硬IP统计留证；用户/Core reset分开暴露。运行中PHY loss/owner、实际HIFM全顶层/地址/BAR/DDR集成与完整协议仍OPEN，例程clock wizard fractional BANDWIDTH警告待物理集成关闭。

目标版本已按用户决定固定为[UALink2.0](../architecture/decisions/ADR_0004_PROTOCOL_BASELINE_2_0.md)。DL/PL2.0正文未取得时，依赖该格式的协议部分等待；200G1.0只供历史比较，不作为实现fallback。继续完成不依赖该选择的HIFM/光口/所有权绑定，完整标准Core/互通保持未完成。

C27增加[光口会话/局部buffer隔离](../../reports/implementation/C27_OPTICAL_SESSION_2026-12-02.md)：复用真实HIFM FIFO；reset指示的异常保留既有引用、保持Core reset下的发送offer，真实用户reset取消后的unknown不自动重放。修正C11/C27复位到普通使能路径后，当前组合夹具setup/hold通过；CDC/RDC完整签核、真实光链路状态/管理策略、HIFM顶层CSR/DDR资源绑定和完整协议仍OPEN。当前C11/C12独立夹具的旧物理证据标为历史，不冒用到新源码。

C28已完成[管理/DDR第一阶段实际绑定](../../reports/implementation/C28_HIFM_CONTROL_BINDING_2026-12-02.md)：独立UDBG CSR、BAR2扩大、staged/capture静态分区与双地址、真实HIFM AXI-Lite/读DMA和host服务、结果保持/不确定隔离。实际CIPS/CPM+NoC/双DDR控制构建validate/generate和NoC编译通过，独立控制叶子setup/hold通过；capture写入、真实光口、完整job ABI及标准Core未因此完成。下一批接真实MAC/GTM控制与状态，然后DDR光口闭环，最后完整系统物理构建。

C29完成[光口管理前置接口](../../reports/implementation/C29_OPTICAL_CONTROL_GUARD_2026-12-02.md)：真实HIFM/XPM的整字桥、保留原生引用的有界等待和局部时序；核查Clocking Wizard fractional warning为当前模型字符串/数值比较误触发，保留LOW和原始warning。实际光口platform/NoC窗口、状态/GPIO、GT9/ref18放置仍需下一批完成，第二阶段尚未全部交付。

C30完成[真实光口平台控制与静态整机物理](../../reports/implementation/C30_OPTICAL_PLATFORM_2026-12-02.md)：真实MAC/GTM/C27组合快仿、NoC管理窗口、板脚和硬IP位置、控制APP空闲构建setup/hold通过。DDR活动通路、完整CDC/RDC、后仿和真板未因此完成。

C31新增[DDR工程帧发送器](../../reports/implementation/C31_OPTICAL_DDR_TX_2026-12-02.md)：真实HIFM读取、512b到384b固定整理、whole-range检查与held app/AR故障保持；独立叶子尚未接入C30控制BD，仍需RX捕获写者、主机初始化和整机活动数据闭环。

C32实现[完整帧捕获/原HIFM写回与fence](../../reports/implementation/C32_OPTICAL_DDR_RX_2026-12-02.md)，RX scratch与padding、局部身份路由/结果保持和有限物理/实际映射原语功能通过。TX/RX仍为独立工程组件，下一批需管理控制/host初始化及实际顶层连通，未解除完整系统门禁。

C33新增[TX/RX调试管理银行](../../reports/implementation/C33_OPTICAL_DMA_2026-12-02.md)，复用真实HIFM AXI-Lite/DMA/writer/fence并组合C31/C32。本批APP直接环回模型及独立物理不等于实际MAC/NoC/host访问；下一批需真实板级薄绑定和软件编排。

C34完成[实际NoC/光口活动数据接线与生成](../../reports/implementation/C34_OPTICAL_DMA_BINDING_2026-12-02.md)：三源真实DDR映射、七个两PF slave目标、XPM reset及APP连通已由实际工具回读；修正了NoC带宽参数序列化导致的静默缺图路径。尚无原生MAC+DDR整体数据/host/新整机STA/CDC/RDC/SDF/板级结论，后续补软件与原生数据联仿，再完整构建。

C35完成[真实MAC/GTM + HIFM DDR客户端组合快仿](../../reports/implementation/C35_OPTICAL_DMA_NATIVE_2026-12-02.md)：实际4个原生好帧、1634B独立校验与padding、RX写/fence阻塞及真实MAC reset UNKNOWN保持；DDR为明确模型。主机编排、实际NoC/设备、新整机物理/SDF和完整2.0 Core仍未完成。

C36完成[主机状态/工程自环控制](../../reports/implementation/C36_OPTICAL_HOST_2026-12-02.md)：真实HIFM服务复用、按实际银行初始化/GO/结果/padding与原生计数校核、异常保留owner。软件fixture与文件服务已验证，真实设备/全局owner同步仍由实际平台提供，完整双端runner/正式Core尚未完成。下一步新整机活动DDR物理构建。

C38[完整活动工程首轮物理基线](../../reports/implementation/C38_WHOLE_OPTICAL_BASELINE_2026-12-03.md)已完成真实综合/place/route：106982 nets全部布线，setup +0.006ns、hold -0.065ns（4469端点），仍未收敛。新census4468 captures/324组与1条SRL已分类，下一批用HIFM既有方法修复；导出的PL网表/两角SDF尚未运行仿真，不构成完整系统或标准Core通过。

C39[完整活动工程setup/hold修复](../../reports/implementation/C39_WHOLE_OPTICAL_HOLD_2026-12-03.md)已通过：108561 nets全布线，setup0.000/hold+0.010ns，4468捕获位置及8项bus skew/26板脚核验；功能RTL/HIFM未改。新的PL网表/两角SDF已导出但尚无后仿结果；CDC/RDC/板卡/正式Core仍OPEN。

C40[最终布线PL功能回放](../../reports/implementation/C40_MAPPED_FUNCTIONAL_2026-12-03.md)已完成DMA父级6116B+padding/回卷/UNKNOWN及独立黄金参考负例。使用真实映射网表和明确DDR/APP模型；尚未标注SDF，不是NoC/MAC/设备整机后仿，下一阶段先处理相位与SDF命中门禁。
