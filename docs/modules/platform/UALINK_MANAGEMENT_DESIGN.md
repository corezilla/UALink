<!-- STD_DOCUMENT_COVER_BEGIN -->
# UALink 寄存器、管理与快照设计

日期：2026-12-01。状态：Draft / 设计补齐，未实现或签核。沿用 HIFM FPGA 模块设计的十二章结构，按本项目范围裁剪；未声明 STD 全项合规或独立批准。

| 文档字段 | 值 |
|---|---|
| Document ID | UALINK_MANAGEMENT_DESIGN |
| Document Version | 0.1.0-draft.4 |
| Status | Draft |
| Project / Authority | ualink / ualink |
| Document Owner | UALink 项目设计维护者 |
| Authors | corezilla, OpenAI Codex |
| Created / Last Modified | 2026-12-01 / 2026-12-02 |
| Template ID / Version | design.fpga.module / 0.1.0 |
| Template Conformance | tailored |
| Tailoring Reference | UALINK_DOCUMENT_TAILORING |
| Design Level / Parent | module / UALINK_SYSTEM_DESIGN |
| Canonical Path | docs/modules/platform/UALINK_MANAGEMENT_DESIGN.md |
| STD / Template checks | 未作完整合规批准；本轮结构与一致性检查见评审记录 |
<!-- STD_DOCUMENT_COVER_END -->

父设计：[总体设计](../../architecture/UALINK_SYSTEM_DESIGN.md)。公共约束：[工程接口](../../interfaces/P1_INTERNAL_INTERFACES.md)、[buffer/光口](../../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)、[时序合同](../../interfaces/INTERFACE_TIMING_CONTRACT.md)。架构/流程只使用 [OmniGraffle 原图](../../architecture/UALink_System_Architecture_and_Flows.graffle)，不以本文表格替代标准报文位图。

## 1. 模块功能和边界

承接 UR-02/06/07/12。只新增 UALink/光口字段、mailbox、运行/结果和诊断映射，寄存器访问/分发及主机驱动复用HIFM。Core只导出配置/状态/事件，不实例化BAR。管理可读写寄存器和已授权DDR buffer，不负责持续光口payload。


## 2. 内部结构与选定实现

![新增模块内部结构](../../assets/16_Management.png)

图 M-16：[OmniGraffle 可编辑源](../../architecture/UALink_System_Architecture_and_Flows.graffle)，画布 16；琥珀框仅表示引用依赖，不重写其内部设计。

字段/shadow、命令处理、活动任务保持、结果锁存和低频跨域快照分开；各状态唯一写者。先U1最小本地字段，后U6逐组诊断。完整8 KiB只是地址预算，不能综合成一个8 KiB-wide读选择器。架构图05/08对应软件访问和任务状态，不新增独立PIO。


## 3. 全部端口定义

| 端口组 | 方向 / 域 / 字段 | 合同 |
|---|---|---|
| hifm_reg_req/rsp | I/O / management / 实际HIFM地址、32-bit数据、strobe、状态 | 既有访问时延/返回规则待绑定，不发明AXI桥 |
| job_submit/abort/ack、target_open/close | O / core/管理绑定 / 完整有效配置元组及命令 | 单命令一次处理；源保持到目的owner应答；不以bus ack当生效 |
| result_publish/consume | I/O / 同步域 / 128B结果 | 发布后不可变，到ack后才可覆盖 |
| core/optical_cfg_apply/status | 双向 / 各本地域 | 低频控制与快照，源保持到确认 |
| hifm_buffer_access | 现有独立路径 | 范围/所有权限制必须覆盖真实入口，不通过CSR复制payload |


## 4. 数据格式与存储结构

唯一寄存器/描述符源 sw/abi/shell_abi_v0_4.json（现由scripts/generate_shell_abi.py生成常量/布局，不实现设备访问）：相对CSR窗口8 KiB，0x1000核心视图；描述符64 B、结果128 B，格式小端，非法地址拒绝。核心诊断表另见P1_DEBUG_REGISTERS.md。新增光口详细字段尚未分配，先列语义清单；不能把未冻结字段塞入保留地址或不升版本就扩展二进制ABI。


## 5. 内部状态与寄存器

reg_fields_seq只改shadow和写有效掩码；job_seq处理命令序号/接受/拒绝；result_seq锁存结果和sequence；snapshot_seq管理跨域请求与完整快照。shadow64个byte的有效掩码是描述符完整性需求，不因“只改busy位”删掉。首错new_fault优先clear，计数饱和并置overflow。


## 6. 控制状态机与逐拍动作

写mailbox各byte按strobe计有效；SUBMIT只在IDLE且全写齐时占用待处理槽，锁存64B描述符以及REMOTE_SPAN/PEER_HANDLE/DRAIN_TIMEOUT_US/静态资源绑定，验证失败不发业务。每次被处理SUBMIT清写有效掩码。有效任务先VALIDATE/PREPARE再RUN；停止后DRAIN，再形成RESULT_HELD。result_sequence更新后软件前后读序号获得一致结果，显式ACK_RESULT回IDLE。忙时拒绝覆盖。


## 7. 数据通路、算术与流水级

按本地字段组译码、局部状态采样、分层返回。跨域用源保持到owner应答的完整邮箱/冻结快照；管理shadow、核心active和target状态各有唯一写者，不跨域组合读取配置。低频复制只保留必要保持级，不重复一套已有HIFM入口缓冲。诊断写使能/清零扇出单列T01/T08，不能组合驱动高速CE。


## 8. 并发、反压与冲突裁决

同一测试命令事务用HIFM既有设备/资源同步保护，短锁覆盖检查、写shadow、doorbell和接受读回；等待时释放短锁。BUSY/RESULT_HELD保护硬件槽，软件锁不冒充DDR硬件访问互斥。快照忙拒绝新快照，IRQ只是提示，必须读状态确认。


## 9. enable、初始化、停止及错误

enable/RESET只是UALink业务请求，不复位HIFM PCIe/DDR。活动任务与远端target独立收束；失联或未确认副作用返回UNKNOWN。未取结果不得启动新任务。硬件掉电丢失片上记录时只报告失联/未知，不自动补写成功。管理域应在业务停钟/光口故障下保持状态访问。


## 10. 代表事务的周期展开

n：HIFM写请求接受只更新管理域shadow；d：完整配置进入单槽命令保持，期间拒绝覆盖；目的owner完成处理后才发布COMMAND_SEQUENCE/LAST_COMMAND_STATUS；后续验证/预取可变延迟。结果发布沿r锁存全部128 B并递增sequence；软件在r之后稳定读，ACK沿a释放结果。d/r/a是独立事件；固定管理返回延迟取HIFM合同，不从上述顺序猜周期。


## 11. 局部资源与吞吐推导

shadow/active各64 B、结果128 B、快照区256 B为地址/逻辑内容预算；存储与CDC保持级按实际实例另计，禁止把同一快照算多套全表副本。CSR窗口8 KiB不等于需8 KiB触发器。精确read mux级数和管理时钟待真实绑定，不能从100MHz FC4直接继承通过结论。


## 12. 可编码性复核与交付

拟编码 ualink_csr_fields、ualink_job_mailbox、ualink_result_hold、ualink_snapshot_bridge。U1/后续U6验收非法地址/部分写、脉冲重复、同拍故障清错、快照一致、进程接管和业务停钟。OI-04为HIFM访问/同步实际合同；光口新寄存器布局在OI-03关闭后另冻结ABI，当前以v0.4候选为准。


target通过0x128/12C/130独立控制/观察；本地JOB完成/ACK不关闭或重开target。SUBMIT pending/VALIDATE/PREPARED也处于配置写保护期；目的域停钟导致命令未确认时，管理只读仍可用，调用方报告未确认并查询，不自动重发。结果先完整复制到管理域保持槽再发布RESULT_SEQUENCE，ACK经owner确认才能回收。

v0.4核心域计数在core时钟同一沿冻结；跨域快照只提供各域一致样本，不提供同时刻语义。未定义样本区间/时间戳及有效性的FEC计数保持valid-mask=0；必要时以后扩展ABI，而不是用单core tick计算跨域误码率。


编码补充：ABI§10定义watchdog换算/起点、FAULT中未撤出offer与结果发布门禁、ACK后旧引用隔离。JOB回IDLE不自动允许SUBMIT；RESOURCE拒绝需检查本地offer/UNKNOWN/旧引用。result发布后迟到事实不改128B结果；完整配置和描述符归档支持首错窗口解码。

## C19规范正文复核修订（2026-12-02）

私有8KiB ABI只承载本项目测试/诊断，不等同Manageability1.0的外部NMA/Pod接口。依其§2.5（PDFp19），NMA到加速器内部接口由实现定义，继续复用HIFM；Node/Pod的软件/固件负责外部标准数据模型和管理协议。FPGA提供真实链路/错误/能力及必要硬件隔离，不能把UPLI/链路reset当作已接受DDR访问取消。 完整条款及边界引用[标准UPLI/工程适配合同](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，发现与建议复核见[本轮评审](../../reviews/normative-design-20261202/01-findings.md)。

C28实际诊断增量：独立UDBG银行、真实HIFM AXI-Lite/DMA及结果保持语义见[管理/DDR绑定合同](../../interfaces/HIFM_CONTROL_BINDING.md)。该银行位于BAR2+0x4000，完整job ABI仅预留+0x2000/8KiB，不把诊断ID当作完整shell ID。直接复用Mmio，旧GroupWindow不用于当前HIFM板级scanner。门禁、实际工具结果与完整系统未运行项按C28报告记录。
