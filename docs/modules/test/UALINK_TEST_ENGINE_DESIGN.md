<!-- STD_DOCUMENT_COVER_BEGIN -->
# UALink 测试发生、校验与运行控制设计

日期：2026-12-01。状态：Draft / 部分叶子已实现，完整测试引擎未实现或签核。沿用 HIFM FPGA 模块设计的十二章结构，按本项目范围裁剪；未声明 STD 全项合规或独立批准。

| 文档字段 | 值 |
|---|---|
| Document ID | UALINK_TEST_ENGINE_DESIGN |
| Document Version | 0.1.0-draft.8 |
| Status | Draft |
| Project / Authority | ualink / ualink |
| Document Owner | UALink 项目设计维护者 |
| Authors | corezilla, OpenAI Codex |
| Created / Last Modified | 2026-12-01 / 2026-12-02 |
| Template ID / Version | design.fpga.module / 0.1.0 |
| Template Conformance | tailored |
| Tailoring Reference | UALINK_DOCUMENT_TAILORING |
| Design Level / Parent | module / UALINK_SYSTEM_DESIGN |
| Canonical Path | docs/modules/test/UALINK_TEST_ENGINE_DESIGN.md |
| STD / Template checks | 未作完整合规批准；本轮结构与一致性检查见评审记录 |
<!-- STD_DOCUMENT_COVER_END -->

父设计：[总体设计](../../architecture/UALINK_SYSTEM_DESIGN.md)。公共约束：[工程接口](../../interfaces/P1_INTERNAL_INTERFACES.md)、[buffer/光口](../../interfaces/BUFFER_AND_OPTICAL_CONTRACT.md)、[时序合同](../../interfaces/INTERFACE_TIMING_CONTRACT.md)。架构/流程只使用 [OmniGraffle 原图](../../architecture/UALink_System_Architecture_and_Flows.graffle)，不以本文表格替代标准报文位图。

## 1. 模块功能和边界

承接 UR-04/07/12/13。运行一个有限测试任务，准备确定输入、按真实准入发请求、独立核对返回并发布一次结果。run_id只在壳/软件内，不进入UALink报文；不建立通用系统任务恢复框架。LOCAL_RAM_BIST明确绕过协议。


## 2. 内部结构与选定实现

![新增模块内部结构](../../assets/17_Test_Engine.png)

图 M-17：[OmniGraffle 可编辑源](../../architecture/UALink_System_Architecture_and_Flows.graffle)，画布 17；琥珀框仅表示引用依赖，不重写其内部设计。

run_ctrl、staged/mode源、有限traffic_gen、tag对应期望、scoreboard、错误/结果保持各自推进；snapshot/有限fault_hook不阻塞主数据。WRITE/READ/ADD64覆盖按ABI能力，正式强制操作由profile补齐。图册04/06/07/08给出结构与流程。


## 3. 全部端口定义

| 端口组 | 方向 / 域 / 字段 | 合同 |
|---|---|---|
| job_in / result_out | I/O / core / ABI64B/128B | mailbox一次接受；结果保持到ack |
| prefetch_req/rsp | O/I / core / offset64、len16、数据512、done/error | 完整冻结才开始事务 |
| app_req/wdata/rdata/wrsp | O/O/I/I / core / IF-APP-* | 按fire计发出/消费，不按valid周期计 |
| scoped_pending/target_idle | I / core / 本测试引用事实 | 不是全设备DMA计数；来源服务完成事实 |
| link/core_event、fault_hook | I/O / core / 有限事件 | 不支持的注入直接拒绝，不能模拟已注入 |


## 4. 数据格式与存储结构

descriptor/result按ABI。staged最大256 B；READ verify与WRITE重复同块；模式生成不读DDR。每在途tag记录逻辑事务序号、预期地址/长度/状态；独立oracle根据配置计算，不能以接收数据反向生成期望。ADD64首版operand=1、count<=4096且不回绕，用4096位bitmap检测返回旧值集合。完整READ回存未实现。


## 5. 内部状态与寄存器

run_seq唯一控制状态与活动配置；gen_seq维护issued与下一事务；score_seq维护completed、首错和ADD64 bitmap。issued只在app_req真实接受后增加，completed只在完整响应经校验器消费后增加；不能因DL ACK增加completed。已发未完成差额与具体tag一致。


## 6. 控制状态机与逐拍动作

IDLE→VALIDATE→PREPARED→RUNNING→DRAINING→RESULT_HELD，异常进入FAULT后保留事实并收束。预取/target授权/版本与能力满足才能PREPARED。达到count或abort关新准入；已公布valid不能撤销。job DRAIN只统计本job本地发起、响应/校验和相关搬运；独立target租用不因本地job完成关闭。资源回收另需target CLOSE/LOCAL_IDLE及该区所有引用清空，双向运行不能互相等对方target先停。


## 7. 数据通路、算术与流水级

地址准备、模式生成、请求保持、返回比较分段；宽data比较先按beat/字节并行产生局部差异，再登记首错。计数/bitmap更新不能组合反馈全局app_ready。tag、pattern地址与响应身份同时保持，停止/重放期间不得改预期。实际core_clk与II由实现决定。


## 8. 并发、反压与冲突裁决

max_outstanding<=实际能力，先单在途再逐次开放；响应空间在发起前预留。原子返回可乱序，bitmap按旧值索引判定；重复/越界立即记错，不按完成顺序推断原子顺序。第一次首错后若stop_on_first_error关闭新请求，但在途仍必须收束/归类。


## 9. enable、初始化、停止及错误

timeout_us是工程watchdog，不是DL规范超时。已接受请求未有可靠结果时TIMEOUT_UNKNOWN优先于ABORTED；不自动重试WRITE/ADD64。结果锁存/停止解除有限注入。复位与ack均不能取消已发生远端副作用或尚存DDR返回。


## 10. 代表事务的周期展开

例：WRITE count=2、要求最终verify、单在途。prepare完成→沿n请求0被接收→发数据并等远端可见性响应→成功完成响应经状态检查消费后completed=1，才发请求1；此时没有返回payload，verified_bytes仍为0。完成两笔后进入DRAIN，满足本测试引用收束才发布结果。READ-back/最终原子值检查由runner另发有序阶段，不能把WRITE成功当作独立读回比对已完成。


## 11. 局部资源与吞吐推导

ADD64 bitmap最多4096 bit=512 B；staged256 B与tag期望表另计。理论应用带宽512×f/1e9 Gbit/s乘以真实握手利用率；只在valid&&ready计有效字节。软件定时吞吐与硬件tick测量窗口分别记录，不给未测性能承诺。


## 12. 可编码性复核与交付

拟编码 ualink_test_run_ctrl、ualink_traffic_gen、ualink_scoreboard、ualink_fault_hook。U3/U4/U5/U6分阶段验收；BO01—BO10保留。软件mock、抽象模型、RTL联合仿真、实际光口分别报告，现有21项仅前期模型。测试能力随构建明确，不支持返回NOT_SUPPORTED。


READ请求不发wdata；ADD64由atomic_operand生成一拍低8B/低8BE有效操作数。caller自己选择并保留空闲tag，预先建立期望，再向Core公布req_valid。错误READ/ADD64是零有效数据字节的终止响应，不按transfer_bytes虚增verified_bytes。

job PASS与完整工作流数据PASS分开：WRITE只确认完成，runner必须独立读取实际目标字节并比较；ADD64旧值bitmap通过后还需读最终值；未verify的测量只声明completion/measurement范围。内存被故意破坏却返回WRITE成功的负例必须让最终工作流FAIL，不能仅检查job状态。


编码补充：计时/状态优先级、mismatch_count事务单位、首错字节窗口及error_code见ABI§10。原子集合校验失败使用ATOMIC_VERIFY，不增加普通字节mismatch_count；缺失集合在全部实际完成/收束时判定，不能用超时伪造缺失响应。未握手offer禁止静默撤销。返回整响应tag锁定、结构错误隔离遵循工程接口§9；完整run_ctrl受真实计时域/owner绑定门禁，叶子可先做。

C05已实现 [单事务READ校验叶子](../../../reports/implementation/C05_READ_CHECKER_2026-12-01.md)。完整ualink_scoreboard的多tag关联、staged预取和运行控制仍未实现；独立模式源/ADD64集合叶子分别由C09/C08实现；数据比较与首错结果不是完整job结果。

C08已实现 [ADD64旧值集合校验](../../../reports/implementation/C08_ADD64_CHECKER_2026-12-01.md)，不是标准原子实现或最终内存值验证；多tag payload关联/完整job控制仍未实现。

C09已实现 [三种模式硬件源](../../../reports/implementation/C09_PATTERN_SOURCE_2026-12-01.md)；尚未实现完整traffic_gen调度、staged预取、job管理或正式协议。

C10已实现 [准备算术/watchdog事实](../../../reports/implementation/C10_PREPARE_WATCHDOG_2026-12-01.md)，未绑定真实计时域，不代替完整run_ctrl/CDC/命令owner或停止收束。

## C19规范正文复核修订（2026-12-02）

本地READ/WRITE/ADD64及ABI验证不构成标准opcode/完整mandatory覆盖。staged只在每job放行前预取一次并冻结，各事务重复引用；UPLI适配必须覆盖信用初始化、Req与首数据同拍、连续beat、自然字节lane和Single-Beat乱offset/交织返回。正式Core还须验证payload/control保护与poison，不以调试注入标志代替真实检错；每个测试结果继续保留实际scope。 完整条款及边界引用[标准UPLI/工程适配合同](../../interfaces/UPLI_STANDARD_BOUNDARY.md)，发现与建议复核见[本轮评审](../../reviews/normative-design-20261202/01-findings.md)。
