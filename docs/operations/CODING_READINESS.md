# UALink 编码准入与首批实现合同

日期：2026-12-01。结论：**允许启动已冻结工程叶子单元；不具备完整Core、光口或HIFM真板集成的编码冻结条件。** 这是设计开工边界，不是实现验收通过，也不是额外审批流程。机器清单见 [coding_start_matrix.json](coding_start_matrix.json)。评审基线与发现见 [本轮fullreview](../reviews/coding-readiness-20261201/README.md)。

## 1. 可以开始的首批单元

下表保留开工时的实现分配；当前C01/C02已实现主机叶子、C03已实现局部RTL，详见 [首批编码报告](../../reports/implementation/C01_C03_FIRST_CODE_2026-12-01.md)。C04也已完成单槽请求/响应暂存叶子，见 [C04报告](../../reports/implementation/C04_STAGING_2026-12-01.md)。C05新增 [单事务READ校验叶子](../../reports/implementation/C05_READ_CHECKER_2026-12-01.md)，完整scoreboard尚未完成。C06新增 [访问规划RTL与主机oracle](../../reports/implementation/C06_BYTE_PLAN_2026-12-01.md)，真实HIFM数据/端口/完成适配仍未实现。其余完整模块仍为拟实现位置。先固定单在途候选做功能闭环，再在同一实现上扩大参数，不新建简化协议分支。纯工程单元可先独立仿真，不受标准codec缺失阻塞；涉及标准接口的外壳继续保持OPEN。

| 工作包 | 拟编码单元/位置 | 冻结输入与本批交付 | 退出条件 |
|---|---|---|---|
| C01 | scripts生成常量；sw/lib/ABI编解码 | shell_abi_v0_4.json；显式LE/offset/保留位、精确版本检查；无设备访问 | 固定64B/128B手工字节向量、错误版本/大小/flags拒绝；生成物重生成无差异 |
| C02 | 测试模式/地址/合法性叶子；rtl/common及sw/lib | ABI§3/10：三种pattern、span轮转、u64溢出、watchdog阈值计算；不包含实际计时域绑定 | 同一独立向量在软件与RTL逐字节/边界一致；地址除法在prepare阶段求槽数，不串回本拍ready |
| C03 | ualink_tl_credit计账叶子 | 工程接口四项账本、旧值准入、单一更新者；capacity为显式正参数，单位由调用者提供 | 容量1/2及候选生产容量，满空/并发事件/越界、计数宽度断言；无标准信用消息/VC实例化 |
| C04 | app请求数据收集/响应保持叶子 | 固定512bit数据、tag8、长度包络和工程接口§7/9；元数据不解释并保持随事务，attrs/路由外壳未开放 | READ零wdata；WRITE/ADD64精确拍数；畸形流隔离；响应阻塞/乱序事务但不交织beat；无TL wire编码 |
| C05 | ualink_scoreboard叶子 | caller-tag期望、完整响应、ABI§10首错/计数；ADD64已有固定包络 | 手工期望而非接收数据反推；短尾/多错/原子乱序/重复/缺失；不宣称完整run_ctrl已可集成 |
| C06 | DDR紧凑字节拆分/返回重组叶子 | app逻辑字节合同；原生字宽为显式参数，64B仅算例；不生成HIFM端口 | 非对齐最大5字算例、稀疏BE/跨4KiB/完整响应后交付；服务不支持的能力必须拒绝；绑定后重测真实粒度 |

每包同时交付最小自检testbench/独立oracle/失败复现、参数与资源表。状态INIT/FAULT/隔离和计数不能因“先做最小功能”省略。C04不意味着整个ualink_app_admission或UPLI已冻结；C06的抽象子访问计划也不是新的HIFM总线或软件fallback。

## 2. 当前不能自行填空的部分

| 对象 | 当前阻塞 / 需要交付 | 关闭责任与可观察出口 |
|---|---|---|
| 标准UPLI/TL/DL codec/训练/恢复 | OI-01/02；attrs/身份宽度、opcode/VC/信用/CRC/序号/packing、正式必选功能和独立向量 | Core规范研究/设计：取得适用正文/勘误、条款到字段表、标准黄金向量和强制能力表，不能以工程对象序列化替代 |
| 完整app/TL/DL外壳 | 上项及存储端口/仲裁/排序/进展资源未量化 | Core设计：参数/端口逐字段冻结；响应/控制不被数据耗尽的有界进展与资源证明；仅“独立队列”不足 |
| 光口IP/wrapper/CDC/整单元承载 | OI-03；实际IP模式/用户口/时钟/MTU、错误与暂停界限未选定 | 本项目光口设计：在HIFM现有可构建基座上新增一套选定配置、IP生成/光口XDC、真实TX/RX合同、双端模式；不默认Ethernet隧道或标准PHY |
| HIFM CSR/DDR/host薄绑定 | OI-04/05；原服务准确版本、签名、完成/BE/权限/同步及资源表 | 消费HIFM交付：记录版本/端口/访问时延/可见性/同步入口；本项目接线；不重跑基座核对或修改原模块 |
| 完整run_ctrl/mailbox/target租用 | 实际持续计时域、owner命令CDC、上述资源/保护能力 | 新增管理/测试设计：owner应答、业务停钟/未握手offer/旧引用隔离可观察；控制命令不得仅bus ack成功 |
| 真板CLI/runner与JSON设备报告 | 实际HIFM API/锁与结果绑定，双端拓扑；报告schema未冻结 | 本项目软件：在已有API上冻结签名、schema与mock/RTL/真板分层；不能从候选命令名猜底层函数 |
| 高并发/物理签核 | OI-06；生产深度、位宽、端口数、最坏暂停、RTT与目标约束 | 各新增模块实现：同版参数/源码/IP/XDC下映射小样和逐级实现证据，不把单tag/低频通过外推 |

现有OI责任与主表仍见 [总体设计§8](../architecture/UALINK_SYSTEM_DESIGN.md#8-设计未决项与冻结出口)。外部依赖未交付时，可继续本表首批叶子及测试，不能宣布整个U1/U2/U3通过。

## 3. Buffer和时序必须随首次RTL交付的表

沿用现有时序/逐级开放方法，不在本项目复制HIFM方法文档。每个实际实例必须列：参数值、存储项数×每项位数（含BE/tag/error）、写者/读者、保留与释放事件、读延迟/端口数/同址策略、物理映射；每条边界列前向与反压延迟、额外尾流、时钟/复位所有者、约束来源。初版参数与目标参数分开，未定填OPEN且禁用相应能力。

不得直接使用旧128×640B replay/2×640B staging算例当生产深度。光口必须先得到M_UNIT和不可暂停RX最大承诺量/反应尾流，分别算TX/RX、CDC、DL staging和控制保留容量，明确是否重叠计算。若核心长期慢于光口，只能按合法授信/承载调度限流；FIFO不能吸收无界速率差。

生产位宽/深度大量复制前，消费实际器件/约束完成RAM/浅队列/抽头链映射小样，检查D及CE/EN、setup和hold。依赖尚缺时小样标NOT_RUN，不编造时钟来变成集成通过。各U阶段先当前增量收敛再加下一个；新功能不得静默改变之前通过组。完整要求引用 [接口时序合同](../interfaces/INTERFACE_TIMING_CONTRACT.md) 与 [HIFM逐级开放](../../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/INCREMENTAL_TIMING_BRINGUP.md)。

## 4. 可复现检查与状态

仓库根运行 `python3 scripts/check_design_contracts.py`。仅检查ABI布局、声明一致性、本轮工程边界向量、原生图稿ID及PNG hash、仓库内相对链接。缺少HIFM/STD兄弟仓库的引用列为外部依赖，不伪称已验证；本机专属OmniGraffle字体测量/导出不由此脚本替代。

CRV-01—06是下一步RTL/软件实现验收要求；本轮状态全部NOT_RUN。静态检查通过仅表示所列工程合同自洽。历史fullreview的快照/hash不随本轮改写，不再依赖/tmp脚本证明当前候选版本。

基座复用确认：MA-X3顶层、构建入口及基础约束已存在于HIFM，直接消费，不再列为要求用户补交/重新验证的阻塞项。新增光口的连接与IP模式、UALink资源和服务绑定仍须完成。

100G光口增量：用户已选择先用MRMAC，正式免费许可及独立OOC已通过，完整AMD MRMAC+GTM示例已生成；实际接口见[100G调试增量](../interfaces/MRMAC_100G_BRINGUP_CONTRACT.md)。这不解除完整B03的板级GT/时钟映射、生产buffer和Core承载门禁，也不要求DCMAC许可作为当前100G阶段输入。

2026-12-02新增C11开工范围：[独立100G帧buffer合同](../interfaces/FRAME_CDC_DEBUG_PROFILE.md)冻结384bit、60～1514B、16槽及共享复位协议。允许实现/验证此工程叶子；不据此解除完整B03、Core承载、512bit应用封装或HIFM/真实GT绑定门禁。

C12只开放[C12合同](../interfaces/MRMAC_DEBUG_DATAPATH.md)规定的双向MRMAC用户口组合：复用C11，RX入口寄存，无MAC/GT/Core/HIFM绑定，不解除B03。

## C19规范复核后的下一批范围（2026-12-02）

不再以Common正文未取得阻塞所有标准相关叶子。Common2.0相关条款已映射，[C20单port单通道UPLI发送信用合同](../interfaces/UPLI_TX_CREDIT_CONTRACT.md)冻结五bank、Num+1、同步reset零、InitDone连续资格、独立返信用与旧值发射规则，允许下一批单独编码、仿真与综合/内部时序验证。C19只修设计；C20已实现并单独验证，当前状态见[C20报告](../../reports/implementation/C20_UPLI_TX_CREDIT_2026-12-02.md)及机器清单。完整B01—B07门禁不因该叶子开放而关闭，尤其不把UPLI计数器当连接FSM、TL credit或标准链路。

C21按[连接控制合同](../interfaces/UPLI_CONNECTION_CONTRACT.md)开放同域控制叶子实现与验证：两个方向信用许可和双向beat许可分别处理，无PHY/时钟门控/生产RAS，不关闭B01—B07。

C22按[WRITE/Atomic发射合同](../interfaces/UPLI_WRITE_TX_CONTRACT.md)开放N1/Port0单槽准备、同步预取和独占C20双信用银行的连续发射叶子；上游标准语义/响应sink准备、完整codec、多port TDM与生产RAS仍OPEN。

C25按[HIFM DDR预取绑定](../interfaces/HIFM_DDR_PREFETCH.md)开放实际HIFM 0.1.4读DMA的512bit同域薄适配：1..256B、完整准备、固定ID0串行burst、lease身份保持、fault隔离和显式done消费。只消费已核对的真实源hash，不修改原DMA，不解除完整顶层/管理入口保护、光口或标准codec门禁。

C26按[MRMAC原生wrapper合同](../interfaces/MRMAC_NATIVE_PHY_WRAPPER.md)开放实际Narrow MAC/GTM的可实例化384b用户端口生成和native模型联仿；保留原始供体/hash，不保留第二套CIPS或例程发生器。fast功能证据不解除完整B03、时钟/板卡物理或标准Core承载门禁。

用户已按[ADR-0004](../architecture/decisions/ADR_0004_PROTOCOL_BASELINE_2_0.md)选定2.0；DL/PL2.0正文未齐的协议部分等待，禁止实现1.0后冒称2.0。HIFM/光口/通用buffer和已冻结独立Common2.0模块的绑定继续推进。

C27按[光口会话/buffer合同](../interfaces/OPTICAL_SESSION_OWNERSHIP.md)开放carrier局部隔离：复用HIFM FIFO和C12、PHY loss停止新接管、保持已承诺引用/offer、真实用户reset取消后的unknown不自动重放；协调reset由系统owner负责。本批同时修订C11复位到普通使能路径。整系统地址/DDR保护、管理快照/时钟监测和正式协议仍为独立门禁。

C28按[实际管理/DDR合同](../interfaces/HIFM_CONTROL_BINDING.md)开放独立diagnostic CSR、静态staged范围、真实HIFM服务和NoC读绑定；扩BAR仅限UALink构建配置。当前100MHz名义功能bringup并继承IP实际频率，XPM reset同步普通控制。该诊断身份不是完整job ABI，capture/光口/标准Core均未开放；host原始DMA入口保护由实际上层owner负责。

C29开放[光口管理前置合同](../interfaces/OPTICAL_CONTROL_BINDING.md)：16/18bit原生整字桥、HIFM注册边界、默认65536管理周期的上游错误/原生引用保留隔离，以及真实Clocking Wizard最小核查。局部桥/clock模型通过不解除实际MAC/GTM/光口窗口和板卡绑定门禁；迟到原生写可能执行，quarantine不得自动清理。

C30按[实际光口平台合同](../interfaces/OPTICAL_PLATFORM_BINDING.md)开放原生MAC/GTM管理、局部资格/一次性POR及C27会话组合、实际HIFM新增窗口/板级引脚绑定。只冻结100G四lane NRZ/FEC off控制增量；控制BD应用流显式空闲，DDR frame engine/捕获/host初始化runner和标准2.0 Core不因此完成。实际工具结果与失败过程见[C30报告](../../reports/implementation/C30_OPTICAL_PLATFORM_2026-12-02.md)，不得用NoC内部编译替代FPGA布线。

C31按[DDR工程帧发送器合同](../interfaces/OPTICAL_DDR_TX_ENGINE.md)开放真实C25/HIFM读取到384b app口的单帧整理、源租用/held-offer保持及QUEUED结果。该模块尚未接入C30静态控制BD，不开放capture写者、host runner、正式Core或整机活动数据时序验收；局部RTL/物理结果见[C31报告](../../reports/implementation/C31_OPTICAL_DDR_TX_2026-12-02.md)。

C32按[RX捕获合同](../interfaces/OPTICAL_DDR_RX_ENGINE.md)开放完整帧scratch/64B物理足迹、原HIFM写者和fence、响应ID路由及UNKNOWN引用保持。局部RTL/注册边界物理/映射原语功能通过不开放实际NoC/光口/host/完整Core及整机后仿；见[C32报告](../../reports/implementation/C32_OPTICAL_DDR_RX_2026-12-02.md)。

C33按[调试银行合同](../interfaces/OPTICAL_DMA_DEBUG_CONTROL.md)开放C31/C32与原HIFM AXI-Lite register的同域组合，逐引擎冻结配置、保留UNKNOWN与饱和本地APP计数。实际NoC/光口/host尚未由本批绑定，不改变B01—B07。

C34按[实际NoC/光口数据薄绑定](../interfaces/OPTICAL_DMA_SYSTEM_BINDING.md)实现C33 reset/元数据wrapper与真实三路NoC/APP接线；实际BD生成/编译/地址审计及XPM组合通过，不关闭完整原生活动数据、host、STA/CDC/RDC/SDF或B01—B07。

C35按[原生MAC/GTM与DDR组合合同](../interfaces/OPTICAL_DMA_NATIVE_COSIM.md)完成显式fast联仿：真实IP/客户端、明确DDR模型及独立黄金参考/反压/故障检查，不改变功能RTL；不关闭实际NoC/host/新整机物理与正式Core门禁。

C36按[主机工程闭环合同](../interfaces/OPTICAL_HOST_CONTROL.md)实现既有HIFM服务上的只读本地状态、受限外部自环编排与UNKNOWN保持。软件fixture/真实服务文件测试通过；不解除实际设备、完整系统STA/SDF或标准Core门禁。

C44/C45按[光口PL时序结果](../../reports/implementation/C45_OPTICAL_REMAPPED_TIMING_2026-12-03.md)完成六个新增状态FF的HIFM方法作用域适配、完整工程重新布线及DMA父级PL两角定向回放。仅更新该工程profile的证据，不解除正式Core、C27/CDC/RDC、未约束项、真实硬核事务或实板门禁。生产RTL、原HIFM模块、寄存器/DDR空间和时钟约束不改。
