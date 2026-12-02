# HIFM 基座上的 UALink 新增子系统总体设计

| 文档字段 | 值 |
|---|---|
| Document ID / Version | UALINK_SYSTEM_DESIGN / 0.1.0-draft.12 |
| Status / Date | Draft / 2026-12-02 |
| Project / Authority | ualink / ualink |
| Design Level | system |
| Structure Reference | HIFM ACU-FPGA docs：总体设计、十二章模块、接口、验证、运维、评审、图稿 |
| Canonical Path | docs/architecture/UALINK_SYSTEM_DESIGN.md |

## 1. 范围与继承设计

本文描述HIFM基座上的新增UALink子系统。验证构建暂不实例化原业务，接入独立Core和测试业务；原业务源码及原模块设计保留。既有管理通道、寄存器访问/分发、PCIe/DMA、DDRMC/NoC、驱动及基础时钟复位全部引用 [HIFM复用索引 HF-01—06](../interfaces/hifm/HIFM_REFERENCE_INDEX.md)，不在此重新设计。

当前不计划修改原模块内部设计；允许的增量是顶层连接、资源/地址分配、构建配置、新模块/IP/约束。若原接口不够，相关功能保持未开放，单列影响，不静默改原模块。设计目标与验收分配见 [UR-01—15](../requirements/UALINK_REQUIREMENTS.md)。

## 2. 系统架构与新增模块

![HIFM基座与UALink增量](../assets/03_System_Architecture.png)

[OmniGraffle原图](UALink_System_Architecture_and_Flows.graffle)：画布03系统、04硬件、05主机、09逐级开放、10 buffer/光口；模块详图11—17。琥珀色为既有基座或物理资源，蓝色为新增平台/测试逻辑，绿色为独立Core，紫色为主机控制/测试；图中HIFM框仅作为被引用服务。

| 组成 | 详细设计 | 归属 |
|---|---|---|
| 本地准入/组装/响应、UPLI适配 | [应用边界](../modules/endpoint/UALINK_APP_ADMISSION_DESIGN.md) | Core内部新增 |
| TL关联/信用/排序/codec | [TL](../modules/endpoint/UALINK_TL_DESIGN.md) | Core内部新增 |
| DL完整性/序号/控制/重放 | [DL/replay](../modules/endpoint/UALINK_DL_REPLAY_DESIGN.md) | Core内部新增 |
| target/staged预取与范围/完成适配 | [DDR buffer](../modules/platform/UALINK_DDR_BUFFER_DESIGN.md) | Core外新增，调用HIFM服务 |
| 光口控制器/IP、CDC/承载、专用初始化与状态 | [光口](../modules/platform/UALINK_OPTICAL_DESIGN.md) | Core外新增，HIFM当前无该功能 |
| CSR字段、命令/结果、快照 | [管理增量](../modules/platform/UALINK_MANAGEMENT_DESIGN.md) | 只新增字段和状态，不重写原访问机制 |
| 有限发生/校验/注入 | [测试引擎](../modules/test/UALINK_TEST_ENGINE_DESIGN.md) | Core外新增验证业务 |
| libualtest、ualctl、runner | [软件设计](../modules/host/UALINK_HOST_TEST_DESIGN.md) | 复用HIFM驱动/API之上的新增软件 |

## 3. 控制、数据与完成的连接

管理路径：既有HIFM访问服务接UALink寄存器字段，准备/读取DDR仍走原有内存访问服务。Core不接PCIe BAR，不通过管理寄存器复制持续payload。

本地发起：模式发生器或staged预取完整冻结数据后，经应用准入进入TL/DL，Core外承载/光口发送。返回响应经Core到在线校验器。首版READ不隐式完整回存本地DDR。

远端访问：光口/承载暂存接DL/TL/Completer，完整合法请求进入新增target适配，通过既有HIFM存储服务执行；取得真正完成/可见性后才响应。prefetch与target各自是既有业务口的客户端，不新增DDR控制器。

app_accept、TL信用释放、DL ACK、DDR可见性、app_consume和管理读回是不同事件。完成/停止不能混成一个全局done，更不能等待全设备所有DMA归零。

## 4. Buffer与资源分配

DDR是静态业务区：staged/expected、peer-target和可选预留区互不重叠。实际CSR/DDR基址和长度由HIFM资源表绑定，当前不猜地址。Core的接收/响应/replay及CDC存储在片内独立计账，不因DDR空闲就增加信用。

所有权按PREPARE/ARM/RUN/DRAIN/READBACK交接；本地发起与本地接收target分别收束。每个buffer的写者、读者、可见/回收事件和容量见 [buffer/光口合同](../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)。详细存储表的未定深度/映射须在生产参数小样中冻结，不能当作已经完成资源估算。

## 5. 接口、字段和ABI权威源

首期协议核按用户决定固定为Common2.0及其配套DL/PL2.0，见[ADR-0004](decisions/ADR_0004_PROTOCOL_BASELINE_2_0.md)。缺少DL/PL2.0正文的协议实现等待，不以1.0代替；不依赖该正文的HIFM/光口绑定继续。

- [接口目录](../interfaces/UALINK_INTERFACE_CATALOG.json)记录工程通道与未冻结边界；[P1工程接口](../interfaces/P1_INTERNAL_INTERFACES.md)提供现有逻辑合同。它们不是正式UPLI/线上端口表。
- [私有ABI v0.4](../interfaces/SHELL_HW_SW_ABI.md)及唯一 [JSON](../../sw/abi/shell_abi_v0_4.json)定义64B描述符、128B结果和8KiB相对窗口。光口扩展字段尚未分配，不占用未定义地址冒充已支持。
- Core只导出逻辑状态，[核心诊断视图](../interfaces/P1_DEBUG_REGISTERS.md)由管理增量映射。HIFM自己的ABI仍归原项目。

## 6. 时钟、复位与时序

基础时钟复位引用HF-01/04；只设计新增域及连接。Core、光口TX/RX、管理、DDR业务接口是否同源由实际IP决定，不能假定250MHz或等频同步。新增光口域分别初始化/释放，既有HIFM复位不改。

[时序合同T01—08](../interfaces/INTERFACE_TIMING_CONTRACT.md)覆盖长ready/地址/CE、高扇出、RAM读出/EN、短路径hold、CDC/RDC。实际采用 [HIFM逐级开放方法](../../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/INCREMENTAL_TIMING_BRINGUP.md) 的U0—U6，基座验证仍由HIFM负责；不等完整Core做完才运行首次物理检查。

## 7. 错误、停止及恢复

每个新增模块报告自己的硬件事实，统一首错/快照由管理增量导出。超时或失联不能推断远端未执行，WRITE/ADD64不自动重试。abort不取消已接受DDR访问；迟到返回/旧帧隔离完成前不能复用tag、响应槽或DDR区。协议恢复由已冻结标准规则完成，通用系统恢复由软件负责。

## 8. 设计未决项与冻结出口

| ID | 未决项 | 责任/依赖 | 阻塞范围 |
|---|---|---|---|
| OI-01 | Common2.0等四份正文已取得；200G DL/PL2.0尚只收到申请确认，mandatory/完整profile仍需本项目映射 | 本项目规范研究，见C19合同 | 完整标准codec/原生DLPL与符合性结论；不阻塞有独立条款的UPLI计账叶子 |
| OI-02 | codec/opcode/CRC/序号/信用/VC规则、独立向量 | Core设计与目标规范 | 标准位级RTL、标准互通 |
| OI-03 | 光口端口/模块、控制器IP/许可、暴露边界、速率/位宽/时钟/MTU | 本项目光口设计 | 光口RTL/IP、精确FIFO/CDC与承载选择 |
| OI-04 | 已交付HIFM服务版本、端口/完成/保护/软件API签名 | 消费HIFM接口交付，本项目接线 | 真正绑定管理/DDR与主机，不重做基座设计 |
| OI-05 | CSR/DDR实际地址、权限与静态子区/容量 | HIFM统一资源分配与本项目绑定 | ARM和真板访问 |
| OI-06 | 生产参数映射、时钟/最坏暂停/RTT和物理证据 | 新增模块实现 | 高并发/线速/时序签核 |

“有章节/有端口组”不表示上述选择已冻结。可先实现已定工程业务与独立模型；不能把对象序列化私有编码标为UALink。

## 9. 验证与交付

[设计验证矩阵](../verification/UALINK_DESIGN_VERIFICATION_MATRIX.md)映射UR/OI/模块/U阶段。既有21项仅为事务/预算模型；当前已有C01—18工程叶子、C11/C12真实XPM帧buffer、C15内部物理夹具、C16真实MRMAC/GTM加速联仿及C17/C18 HIFM访问薄绑定，详见[实现状态](../operations/REMAINING_IMPLEMENTATION.md)与各报告；这些不是完整Core/壳/实板光口或标准互通通过。静态文档检查单独记录，不冒充硬件通过。

合入HIFM交付Core、光口子系统、业务/管理/测试适配、资源定义、IP生成配置/约束、软件命令/测试和同版本证据。原模块内部设计不随此文档改写。

## 10. 文档权威与历史材料

本文件为系统增量入口，七份十二章模块文档拥有新增模块细节；工程接口、ABI和资源绑定拥有各自字段合同。原P1/壳设计保留为专题依据，冲突先登记修订，不建立第二套标准或驱动。历史reports和hash保持原含义，目录迁移见 [映射](../operations/document-structure-migration-20261201.json)。


Fullreview修订：工程操作/紧凑字节/tag见P1接口§7；ABI候选v0.4增加独立target命令/状态/pending，完整配置冻结含描述符外span/peer/timeout。正常双端先停源、服务在途，再关闭target回收；job完成与target生命周期分离。WRITE job只确认完成，完整数据结论由独立读回验证；信用账本显式包含未花费授信。FR-01—09及复核证据见 [fullreview](../reviews/fullreview-20261201/01-findings.md)。


第二轮编码准入见 [开工合同](../operations/CODING_READINESS.md)：6类工程叶子可先实现；完整Core/光口/HIFM绑定继续受OI门禁。畸形流/响应规则见工程接口§9，计时、UNKNOWN后隔离与结果定义见ABI§10。文档结构补齐与本轮静态检查均不代表U阶段或硬件通过。

## C19规范正文复核（2026-12-02）

Common2.0的相关UPLI/TL条款作为本轮研究及叶子实现依据；200G1.0的DL/PL仅版本限定研究，不与Common2.0直接拼接成完整2.0。私有valid/ready、紧凑字节、tag/length与标准UPLI之间存在信用、同拍/连续数据、自然字节lane/对齐、响应去交织和身份映射，不能直接接线。两级信用与Core存储保护详见[标准边界合同](../interfaces/UPLI_STANDARD_BOUNDARY.md)。模块/host/RAS角色分配在同一合同中统一，既有HIFM基座和上层恢复边界保持。

本轮[fullreview](../reviews/normative-design-20261202/01-findings.md)修订设计，下一批只实现[单port单通道UPLI发送信用叶子](../interfaces/UPLI_TX_CREDIT_CONTRACT.md)，不等待厂家新资料；完整连接FSM、跨通道发射、codec、保护及DL/PL仍单独闭合。原图册为逻辑模块分解，不能把其线条当标准信号/时序图，本轮未新画或改变连线。

C28实际管理/DDR构建采用[资源表](../../fpga/targets/ma_x3/hifm_control_binding.json)与[诊断绑定](../interfaces/HIFM_CONTROL_BINDING.md)：诊断银行+0x4000、完整job ABI窗口仅预留+0x2000；C28不公布完整shell身份。分区为c2最后64MiB，host/PL地址分开，capture尚未写入。此构建不实例化原业务，生产Core/光口绑定仍按门禁逐级开放。

C30在同一HIFM基座新增[实际光口平台控制绑定](../interfaces/OPTICAL_PLATFORM_BINDING.md)：UOPT +0x5000、原生MRMAC +0x10000、GTM +0x40000，复用C29管理桥与C27整帧引用/会话。真实PHY由C26供体派生，模块默认LPMODE=0/Fiber_RST=1；新增本地资格/故障监测与实际GT/ref/GPIO约束，不修改HIFM原业务或服务。当前控制构建显式TX valid=0/RX ready=0，后续DDR frame engine/捕获写者和主机初始化runner仍须完成，不能将光口控制接线作为DDR数据闭环或正式2.0 Core完成。实际验证状态见[C30记录](../../reports/implementation/C30_OPTICAL_PLATFORM_2026-12-02.md)。

C31新增[DDR工程帧发送器](../interfaces/OPTICAL_DDR_TX_ENGINE.md)，复用C25真实HIFM读DMA，用96B固定整理缓冲将512b读取转换为384b app帧。仅将C27接管帧尾报告为QUEUED；中途故障不撤回已提出的app word、不清partial帧/源引用。该独立模块尚未替换C30控制BD的静态流，捕获写者与host闭环继续分批实现。

C32新增[工程RX捕获/写回](../interfaces/OPTICAL_DDR_RX_ENGINE.md)，完整合法帧在1.5KiB逻辑scratch冻结后复用原HIFM写者/fence，只有实际写响应退休及顺序readback完成才向host交接局部VISIBLE。源PHY随后失链不取消已捕获数据的本地写回；总体链路结果另由C30/runner判断。当前TX/RX helper均未接入C30静态BD，控制与实际NoC/host闭环继续逐批集成。

C33新增[TX/RX调试管理银行](../interfaces/OPTICAL_DMA_DEBUG_CONTROL.md)，组合C31/C32、逐引擎配置冻结、真实helper GO握手、结果/UNKNOWN所有权和APP帧尾计数。复用原HIFM AXI-Lite/DMA/writer/fence，不新增payload缓存或驱动；尚未接入实际NoC/光口顶层，独立APP环回模型不能充当原生光口/真板证据。

C34完成[实际活动数据薄绑定](../interfaces/OPTICAL_DMA_SYSTEM_BINDING.md)的工程生成/地址接线验收：真实c2三路NoC源、C33↔C30 APP双向、UDMA BAR2+0x6000及XPM同步reset；三个bank指纹98c7a59a4a39b58d。此版本实际频率99999001Hz、逐帧工程profile，非100G持续RX；原生MAC+DDR整体联仿、host设备访问及新整机物理/CDC/RDC/SDF仍待完成，不沿用C30静态构建的时序结论。

C35[真实原生组合快仿](../../reports/implementation/C35_OPTICAL_DMA_NATIVE_2026-12-02.md)已验证MAC/GTM+C33/C34/HIFM客户端及明确DDR模型：4个好帧、1634B及padding、blocked writer后的下一帧保持与真实MAC reset UNKNOWN引用。不是实际NoC/DDRMC/PCIe事务或新整机STA/SDF。W/B计数按原writer start清零，capture ARM前后可能仍是上个writer的raw值，不能跨tag归因。
