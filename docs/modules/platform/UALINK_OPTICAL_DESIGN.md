<!-- STD_DOCUMENT_COVER_BEGIN -->
# UALink 光口子系统与承载适配设计

日期：2026-12-02。状态：Draft / C30真实IP管理/会话局部已集成，活动DDR/Core未绑定或签核。沿用 HIFM FPGA 模块设计的十二章结构，按本项目范围裁剪；未声明 STD 全项合规或独立批准。

| 文档字段 | 值 |
|---|---|
| Document ID | UALINK_OPTICAL_DESIGN |
| Document Version | 0.1.0-draft.15 |
| Status | Draft |
| Project / Authority | ualink / ualink |
| Document Owner | UALink 项目设计维护者 |
| Authors | corezilla, OpenAI Codex |
| Created / Last Modified | 2026-12-01 / 2026-12-02 |
| Template ID / Version | design.fpga.module / 0.1.0 |
| Template Conformance | tailored |
| Tailoring Reference | UALINK_DOCUMENT_TAILORING |
| Design Level / Parent | module / UALINK_SYSTEM_DESIGN |
| Canonical Path | docs/modules/platform/UALINK_OPTICAL_DESIGN.md |
| STD / Template checks | 未作完整合规批准；本轮结构与一致性检查见评审记录 |
<!-- STD_DOCUMENT_COVER_END -->

父设计：[总体设计](../../architecture/UALINK_SYSTEM_DESIGN.md)。公共约束：[工程接口](../../interfaces/P1_INTERNAL_INTERFACES.md)、[buffer/光口](../../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)、[时序合同](../../interfaces/INTERFACE_TIMING_CONTRACT.md)。架构/流程只使用 [OmniGraffle 原图](../../architecture/UALink_System_Architecture_and_Flows.graffle)，不以本文表格替代标准报文位图。

## 1. 模块功能和边界

承接 UR-09/10/11；HIFM 当前没有使用光口。本项目新增控制器/IP 集成、SerDes/PCS/FEC 对接、光口专用时钟复位、CDC/整单元收发暂存、状态/错误和独立调试，后续与 Core 一起合入 HIFM。利用现板端口硬件，不假定已有光口 RTL。


## 2. 内部结构与选定实现

![新增模块内部结构](../../assets/15_Optical.png)

图 M-15：[OmniGraffle 可编辑源](../../architecture/UALink_System_Architecture_and_Flows.graffle)，画布 15；琥珀框仅表示引用依赖，不重写其内部设计。

分为控制器/IP wrapper、TX 单元适配、RX 单元接收、跨域暂存和初始化/故障控制。Core 外只有一个被选定承载配置；本轮未选择 Ethernet 隧道协议。原生目标 PHY 与开发承载的验收边界分开，不同时引入多套默认回退路径。图册 02/03/10 为当前结构；控制器/IP与MAC/PCS/PMA边界未定，物理设计仍为 OPEN。


候选IP已实测：100G使用MRMAC3.2、400G使用DCMAC3.1，均在精确VP1502器件上以GTM/156.25 MHz完成生成与IP独立综合。该结果未冻结实际板级GT位置、用户总线时钟或原生UALink承载；100G MRMAC免费许可已生效，重新生成后状态为Purchased，独立综合通过；400G DCMAC仍保留历史Design_Linking状态。本阶段按用户选择只做100G独立光口bring-up，DCMAC许可不是当前门禁；具体证据见[MRMAC许可生效报告](../../../reports/ma_x3/MRMAC_LICENSE_ACTIVATION_2026-12-01.md)。配置、证据及待确认项见[光口确认报告](../../../reports/ma_x3/OPTICAL_IP_CONFIRMATION_2026-12-01.md)。缓存仍按真实IP的不可停顿区间、完整单元与跨域速率确定，不能由400G端口名直接套用既定宽度/容量。

完整MRMAC+gtwiz_versal示例已生成，接口/初始化和移植边界见[100G调试增量合同](../../interfaces/MRMAC_100G_BRINGUP_CONTRACT.md)。示例不是HIFM替代基座，不合入其CIPS管理系统；其AXIS请求390.625 MHz，不代表板级时序签核。

## 3. 全部端口定义

| 端口组 | 方向 / 域 / 位宽 | 合同 |
|---|---|---|
| core_tx / core_rx | I/O / core / IF-LINK：W_LINK bit、keep W_LINK/8、sof/eof/error | 工程完整单元分拍，不代表 PCS 原生端口；metadata 随数据 |
| ctrl_ip_tx / ctrl_ip_rx | O/I / optical_tx/rx / W_PHY参数 | 100G候选生成口为6×64bit和专用11bit tkeep_user；TX有ready，RX无ready；编码/时钟/帧界限仍须冻结，不能直接按普通keep接线 |
| serial_tx/rx、refclk、module IO | O/I / GT参考和串行域 / 取板卡约束 | 仅平台层持有管脚，不进入协议核 |
| cfg_apply / status_snapshot | I/O / management↔optical | 完整配置握手、只读状态可达；不传持续 payload |
| link_ready / fault / corrected/uncorrected | O / 源域捕获后同步 | link_ready来自真实复位/锁定/训练，不能常量1 |


## 4. 数据格式与存储结构

分别登记 TX CDC FIFO、TX整单元暂存、RX整单元暂存、RX CDC FIFO及控制事件队列。N_TX/N_RX、W_PHY、M_UNIT、允许停顿点未定，容量不能写死为2×640 B。TX/RX可共用物理RAM仅在双口与同时性已证明时允许；不把板上 DDR 当即时 RX FIFO。FIFO存储实际BRAM/URAM/FF映射先小样验证。


## 5. 内部状态与寄存器

每域维护本地 reset_done、IP locked/ready、初始化状态、收发写/读/提交指针、水位与首错。data_path_active由真实状态组合/本地寄存产生，管理 ENABLE只是请求。各FIFO唯一写域/读域更新各自指针，完整单元commit与释放独立；不能逐位同步二进制指针或多bit状态。


## 6. 控制状态机与逐拍动作

DISABLED→RESET_WAIT→IP_INIT→LINK_WAIT→ACTIVE→DRAIN/FAULT 是工程状态，正式 training 状态由 IP/profile确定。TX 先预留不能中途暂停的完整单元，完整可发后提交给控制器。RX 持续吸收已承诺单元/尾流，检查控制器错误后发布完整单元；截断、坏帧不伪造成功ACK。


## 7. 数据通路、算术与流水级

Core边界使用确实切断 ready 的弹性级；光口 TX/RX 用户域分别通过所需CDC与core域连接。内部 W_LINK/时钟与控制器宽度/时钟的变换明确 keep/sof/eof 与末拍有效字节。高水位/控制请求不组合穿过CDC。选定IP后记录IP原生延迟、生成时钟和所有附带XDC，不用理想时钟替代。


## 8. 并发、反压与冲突裁决

串行RX不可直接ready暂停。B_rx覆盖已授信在途、反应尾流、不可暂停单元余量和CDC；各项不重复计。控制/ACK/响应须有界进展，数据满不能阻塞恢复。若承载会丢/截断单元，必须对DL可见并由已冻结协议恢复；MTU与分段方案未冻结前禁止上线业务流。


## 9. enable、初始化、停止及错误

各域复位分别释放；模块/时钟失效进入FAULT并通知Core UNKNOWN，保留计数与错误。业务停用要等在途与CDC/控制器实际排空。重连前隔离旧单元并重新完成必要初始化；不能用外部环回通过推导标准互通。带故障时管理状态仍应可读。


## 10. 代表事务的周期展开

TX例：沿n接受单元首beat时已预留M_UNIT；连续/可停顿接到eof，末写真实可见后发布到读侧；若控制器一旦起发不可停顿，则起发前确保完整单元或证明连续供给。RX例：串行数据到达期间core停顿k拍，RX FIFO容量必须覆盖k期间被承诺的到达量；只有可授信上界满足才允许发流。


## 11. 局部资源与吞吐推导

每方向可持续速率<=min(Core实际速率、适配有效速率、控制器有效速率)。512×250 MHz=128 Gbit/s仅候选理想总线容量，不能接满400G名义端口。新增CDC/流水延迟进入ACK RTT及replay预算。未选IP/模式前不发布线速、精确FIFO深度或LUT/BRAM估计。


## 12. 可编码性复核与交付

拟编码 ualink_optical_subsystem、ualink_bearer_adapter、ualink_optical_cdc、ualink_optical_control；厂商IP配置归fpga/ip。U2先独立模式/环回/双板与真实生产宽度物理验证，U5再接Core。OI-03：端口、模块、IP/许可、MAC/PCS/PMA模式、MTU、W_PHY/频率和错误合同待本项目冻结，不等待HIFM实现光口。


停止顺序由ABI v0.4和buffer合同约束：正常先停源并继续RX/ACK/响应，双方在途完成后才关target与排空承载；CLOSE不能仅让已授信请求卡在ready=0。故障下无法确定拒绝/隔离时保持UNKNOWN，禁止新授权。光口FEC跨域计数在没有样本区间合同前不支持用core快照tick测误码率。

## C11实现增量（2026-12-02）

完整接口/容量/复位冻结见[帧buffer合同](../../interfaces/FRAME_CDC_DEBUG_PROFILE.md)。新增[ualink_frame_cdc](../../../rtl/platform/ualink_frame_cdc.sv)为TX/RX共用叶子，差异仅在满时反压或持续消费/整帧丢弃；[keep codec](../../../rtl/platform/ualink_mrmac_keep_codec.sv)按选定Non-Segmented元数据映射。

每方向16×32×384bit=24 KiB payload、深32的长度/slot描述符与归还token XPM异步FIFO、读侧3项弹性队列。payload RAM不清零；数据/身份/末拍一起寄存。source首次接纳即占槽，最后输入沿n→n+1写RAM/解析→n+2长度/错误检查→n+3才允许描述符FIFO接受。异步宏完成发布后，读侧同步RAM读取再进入已计账队列；仅真正消费对应末拍才归还slot。没有从消费者ready到源ready的组合长链。

wr_published/wr_dropped与分类计数仅在写域，rd_delivered在读域；管理快照尚未绑定。RX公共复位后先排至首个帧尾；TX源同步放弃旧半帧。两时钟须满足公共reset/busy合同，单域flush与未知时钟恢复不在已验证范围。

真实XPM功能测试覆盖2/4/8/16槽、双方向、48种短尾、最大长度、100G wire节奏、满压/坏帧/超长、复位残留和停钟恢复。物理小样使用390.625/300MHz两个方向，结果见[实施报告](../../../reports/implementation/C11_FRAME_CDC_2026-12-02.md)。这不是完整光口wrapper、Core承载、DDR或板级通过；原§4/12的生产Core参数和集成门禁仍OPEN。

## C12用户口组合增量（2026-12-02）

新增`ualink_mrmac_debug_datapath`组合两个C11和keep codec，RX入口一拍寄存且没有ready，TX使用C11已寄存的弹性输出；三时钟域共用隔离reset，按各本地域导出状态/诊断。端口与域归属完整引用[C12合同](../../interfaces/MRMAC_DEBUG_DATAPATH.md)，不在此重复HIFM或C11内部设计。该组合仍未实例化真实MRMAC/GT或连接Core；功能、物理范围见[实施报告](../../../reports/implementation/C12_MRMAC_DATAPATH_2026-12-02.md)。

C15对C12默认16槽的三时钟注册边界组合完成VP1502布局布线，内部WNS/WHS为+0.342/+0.030ns；资源、复位拓扑和CDC警告解释见[C15报告](../../../reports/implementation/C15_MRMAC_DATAPATH_PHYSICAL_2026-12-02.md)。不外推真实MAC/GT、外部IO/reset或板级签核。

## C16真实MRMAC联仿增量（2026-12-02）

新增测试夹具接真实AMD MRMAC/GTM串行环回与已有C12，生产RTL不变；生成配置、错误注入、状态域及验收完整引用[联仿合同](../../interfaces/NATIVE_MRMAC_COSIM.md)。实际运行结论见[C16报告](../../../reports/implementation/C16_NATIVE_MRMAC_COSIM_2026-12-02.md)。联仿不代表板级光口、生产控制器、Core承载或STA通过。

## C19规范正文复核修订（2026-12-02）

MA-X3 100G 4×25G NRZ与400G 8×56G级PAM4是板级接口模式，不能据总带宽称为规范x1/x2/x4的106.25/212.5G串行native PHY。C16证实真实MRMAC/GTM开发帧路径，不等于标准DL CRC、TL packing或UALink PCS/FEC码字对齐。模块控制/FEC归此底层，对Core屏蔽；原生目标仍须取得适用DL/PL、核对实际暴露边界与独立向量。 完整条款及边界引用[标准UPLI/工程适配合同](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，发现与建议复核见[本轮评审](../../reviews/normative-design-20261202/01-findings.md)。

C30完成[实际光口控制平台](../../interfaces/OPTICAL_PLATFORM_BINDING.md)，复用C27会话/C29管理桥，新增真实PHY一次性POR与HIFM管理窗口，100G NRZ/FEC off、GTM9/ref18/MRMAC3板脚物理候选及真实快仿已有证据。控制BD应用流仍显式空闲，全CDC/RDC、full AM和真板不因此通过。C31 [DDR工程帧发送器](../../interfaces/OPTICAL_DDR_TX_ENGINE.md)已实现512b到384b单帧整理，尚未替换静态流；RX捕获与host初始化继续实现，工程Ethernet帧不是标准UALink DL/PL码流。

C32实现[工程帧捕获与HIFM写回合同](../../interfaces/OPTICAL_DDR_RX_ENGINE.md)：新建完整帧scratch及32bit固定回调，原HIFM写者/fence仅引用复用，物理padding授权与零填充、实际响应/引用保持详见合同。完整帧冻结后与源PHY解耦，本地VISIBLE不是链路成功；[有限验证](../../../reports/implementation/C32_OPTICAL_DDR_RX_2026-12-02.md)不代表实际NoC/光口/host绑定或标准Core。

C33新增[TX/RX调试管理银行](../../interfaces/OPTICAL_DMA_DEBUG_CONTROL.md)，组合C31/C32、逐引擎配置冻结、真实helper GO握手、结果/UNKNOWN所有权和APP帧尾计数。复用原HIFM AXI-Lite/DMA/writer/fence，不新增payload缓存或驱动；尚未接入实际NoC/光口顶层，独立APP环回模型不能充当原生光口/真板证据。

C34完成[实际活动数据薄绑定](../../interfaces/OPTICAL_DMA_SYSTEM_BINDING.md)的工程生成/地址接线验收：真实c2三路NoC源、C33↔C30 APP双向、UDMA BAR2+0x6000及XPM同步reset；三个bank指纹98c7a59a4a39b58d。此版本实际频率99999001Hz、逐帧工程profile，非100G持续RX；原生MAC+DDR整体联仿、host设备访问及新整机物理/CDC/RDC/SDF仍待完成，不沿用C30静态构建的时序结论。

C35[真实原生组合快仿](../../../reports/implementation/C35_OPTICAL_DMA_NATIVE_2026-12-02.md)已验证MAC/GTM+C33/C34/HIFM客户端及明确DDR模型：4个好帧、1634B及padding、blocked writer后的下一帧保持与真实MAC reset UNKNOWN引用。不是实际NoC/DDRMC/PCIe事务或新整机STA/SDF。W/B计数按原writer start清零，capture ARM前后可能仍是上个writer的raw值，不能跨tag归因。
