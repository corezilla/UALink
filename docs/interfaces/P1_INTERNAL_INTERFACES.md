# P1 内部接口与状态合同

日期：2026-12-01。项目工程接口草案 v0.1；不是 UPLI 标准端口表，不定义线上报文格式。基础工程连接由 HIFM 提供，本文只列协议核心消费的平台服务。

Buffer 与光口细化以 [协作合同](BUFFER_AND_OPTICAL_CONTRACT.md) 为准：DDR 业务区与片内协议缓冲分开；明确管理/远端所有权、staged 预取、完成路由与不可暂停 RX 的容量边界。

## 1. 时钟与平台服务

| 边界 | 服务/信号语义 | 合同 |
|---|---|---|
| 平台→核心 | core_clk、同步释放的 core_reset、clock_ready | 实际频率由平台给出，不能硬编码为 MA-X3 已有 250 MHz |
| 平台↔PHY 适配 | vendor 时钟、复位完成、锁定/故障、可用通道 | 跨域经异步 FIFO 或经审查握手；多 bit 状态不逐 bit 同步 |
| 平台↔管理 | 寄存器读写与错误返回 | 复用 HIFM 现有访问/分发，不新增桥或假定新的 BAR |
| Completer↔存储 | 请求/数据接受、读返回、写完成/错误 | 平台说明何时数据可见；总线接受不自动等于写完成 |

异步事件跨域后仅生成一次核心事件；清错、复位和统计快照需握手完成后返回状态。平台频率变化要求重新计算时间阈值，不能只保留旧 cycle count。

## 2. 应用侧四类工程通道

各通道采用项目内部 `valid/ready` 合同：只有同时为 1 时传递；阻塞期间 valid 与所有相关字段保持稳定。它们经过独立 UPLI adapter 映射到正式标准通道及 credit-return 信号，不能直接把 `ready` 接到 UPLI 充当信用。

| 通道 | 方向，相对本地应用 | 字段语义 |
|---|---|---|
| app_req | 应用→Originator；Completer→本地服务 | local_tag、项目操作类型、目的/路由上下文、地址、长度、属性 |
| app_wdata | 应用→Originator；Completer→本地服务 | local_tag/关联、beat_index、64 B data、byte_enable、last、error |
| app_rdata | Originator→应用；本地服务→Completer | local_tag、status、beat_index、64 B data、last、error |
| app_wrsp | Originator→应用；本地服务→Completer | local_tag、status |

64 B beat 是当前工程选择，并与公开通道示例对齐；正式 UPLI 元数据宽度、字段值、返回型/非返回型原子映射和 parity 仍需规范确认。

本地功能子集使用长度 1—256 B、64-bit 地址、8-bit local_tag，最多 128 个在途槽；caller选择0<=tag<N的空闲tag，receiver直接索引校验并预留，Originator与Completer分别拥有独立tag命名空间；local_tag 仅为项目应用侧身份，不能将其宽度直接当成规范 Transaction Tag 宽度。单对端测试窗口暂不做通用路由，目的端由配置确定；保留后续显式映射到标准 Source/Destination Accelerator ID 的适配边界。

### 请求与数据组装

接收一个有数据请求时，首先为命令、全部 payload、字节使能及必要响应容量预留空间。所有 beat 完整并通过合法性检查后才允许交付执行；禁止部分写数据到达即产生成功完成。

初版可限制同一数据通道在一笔事务 last 之前不交织其他事务 beat；这是应用侧简化合同。标准侧若允许/要求其他关联方式，由 adapter 正确组装，不将简化限制反向假定为标准要求。

缺失 last、重复/越界 beat、tag 错配和错误标记必须被定位到具体事务。Python模型仍以完整Request对象提交，不包含beat组装；新增C04单槽RTL及其局部测试见 [实现报告](../../reports/implementation/C04_STAGING_2026-12-01.md)，不代表多槽admission完成。

## 3. 资源与完成事件

| 事件 | 必须满足的条件 | 更新 |
|---|---|---|
| app_accept | ACTIVE、tag 空闲、命令/数据与本地响应容量足够 | 原子预留；任何一项失败则均不消费 |
| tl_resource_release | 对应真实接收缓冲已被释放或复制到另一个已计账缓冲 | 只返还对应 class/VC/pool 信用，不能重复返还 |
| replay_store | 已保留完整副本且窗口可用 | 允许发送；不能借后来的信用覆盖旧副本 |
| dl_ack | 按规范确认对应 DL 单元 | 允许回收 replay，不退休应用事务 |
| memory_commit | 目标存储按合同完成且数据可见，或返回确定错误 | 才允许生成相应成功/错误响应 |
| response_accept | 状态/数据/身份合法，Originator 已保留空间 | 暂存完成，保持 tag 占用 |
| app_consume | 应用握手取走完整结果 | 释放本地 tag/响应空间 |

信用计数同拍事件从旧值计算后一次更新。每个本地接收池满足 `capacity = free_unpromised + granted_unspent + local_reserved + occupied`：授信发出前由free转granted，到达时granted转occupied，实际释放才回free；本地只能预留free，不能借已授信容量。发送端持有的远端信用属于另一账本，不能再加进本地容量。

## 4. TL/DL 与 PHY 适配边界

TL 向 DL 交付的是按正式规则编码的 TL 内容及控制语义；公开资料中的 64 B TL flit 与 640 B DL flit **不能简单理解为固定拼接 10 个完整 TL flit**。真实 packing 包含控制与分段规则，codec 未冻结前不实施这种映射。

项目开发承载的候选接口包括 payload、长度/边界、valid/ready、link_ready、fault 和注入控制。将来若以完整 640 B 单元分拍运输，需独立说明 beat 位序和起止；这种运输分拍不是 PMA/PCS 原生接口。

标准 PHY adapter 必须单独处理真实 RS/PCS/FEC 接口的节拍、码字边界、故障状态及 lane 信息。正常传输不能使用 `corrupt` 模型标志代替 CRC 检测，或使用 `drop_ack` 私有标志代替真实控制消息。

## 5. 有限状态机草案

| 对象 | 工程状态 | 关键迁移 |
|---|---|---|
| 准入控制 | DISABLED、INITIALIZING、ACTIVE、DRAINING、FAULT | 必要初始化完成才 ACTIVE；FAULT 禁止新接受 |
| 请求组装 | EMPTY、COLLECTING、READY、EXECUTING、RESPONSE_PENDING | 收齐合法数据才 READY；响应被接走后回收 |
| 本地事务槽 | FREE、ADMITTED、WAIT_RESPONSE、RESPONSE_HELD、UNRESOLVED | 应用消费前保持 tag；失联不猜测未执行 |
| 重放存储槽 | FREE、STORED、SENT、ACKED | 按确认回收，不由事务完成推断 DL ACK |

具体 DL training/replay 请求、确认格式、序号比较/回绕、CRC 错误恢复与初始信用步骤不由上表定义，属于正式条款冻结任务。

## 6. 与参考模型的对应关系

| 设计实体 | 当前模型 | 尚未表达 |
|---|---|---|
| 项目 app 请求/响应 | Request、Completion | beat、parity、原生 UPLI 端口 |
| 准入/资源 | EndpointModel、CreditPool | 分布式线上 credit、四 VC/pool、授信延迟 |
| 有序可靠交付 | ReplayChannel | 真实 Flit、CRC、标准 ACK、序号回绕、真实 DL FSM |
| 存储服务 | MemoryTarget | AXI/DDR 时序、多个异步读响应和可见性信号 |
| 双向验证 | 两个 EndpointModel 分别指向对方存储 | 共享收发调度/端口仲裁及性能 |

模型 ACK 在对象被接收回调接受后生成，故受模型接收背压影响；不能据此估计真实 DL ACK 时延或直接照搬其调度算法到 RTL。模型的 tick 没有 ns 换算。

## HIFM 业务替换约束

本接口接在 HIFM 基座的业务侧：寄存器读写、PCIe/DMA 和 DDR 通路沿用 HIFM。仅新增 UALink 请求/完成与现有存储服务之间的业务适配，并检查独立测试区；不新增内存控制器、主机 PIO 引擎或底层驱动。测试 reset 不得复位 HIFM 的 PCIe/DDR/寄存器基座。

## 接口时序重点要求

遵循 [接口时序与收敛合同](INTERFACE_TIMING_CONTRACT.md) 的 T01—T08：登记时钟/宽度/延迟，分段 ready/valid 与地址/CE/RAM 路径，新增流水延迟计入 buffer/信用/replay 预算。setup、hold 和 CDC/RDC 分别取证，局部/OOC 通过不代表完整集成通过；不得用时序例外掩盖真实路径。

## 工程接口目录与设计入口

工程字段宽度/域及未冻结项统一见 [接口目录](UALINK_INTERFACE_CATALOG.json)；语义和生命周期以本文为准。新增模块十二章设计见 [模块索引](../modules/README.md)，既有HIFM服务只引用 [HF索引](hifm/HIFM_REFERENCE_INDEX.md)，不在本项目重新定义端口/时序。正式UPLI/codec/PHY仍按OI-01—03冻结。

## 7. 工程操作拍与tag合同

本节/接口目录是项目app语义，不是线上UPLI/opcode。caller选择[0,N)空闲tag，req_fire接管后直到完整响应消费保持占用；不同app实例/方向命名空间独立。未消费tag不得复用，包含错误/UNKNOWN；无效/占用tag不接受。N<=128候选，8bit字段不意味着可用256槽。

| operation | 请求数据 | 执行就绪 | 成功返回 |
|---|---|---|---|
| READ=1 | 无app_wdata | header接受后进入READY，不进COLLECT | app_rdata返回length B |
| WRITE=2 | length B，ceil(length/64)拍 | 全部数据/BE/last合法后READY | 一次app_wrsp，无payload |
| ADD64=3 | length=8、addr自然8B对齐；一拍low64为小端operand，低8个BE=1 | 收齐8 B操作数才READY | app_rdata一拍low64为旧值 |

LOCAL_RAM_BIST不进入Core。app的逻辑字节紧凑排列：beat b的byte k对应address+64*b+k，与address低6位无关；最后拍仅min(64,length-64*b)字节有效。WRITE的BE只有有效字节可置1，尾部BE必须0；ADD64要求低8位全1。beat_index从0递增、last只在最后一拍为1。READ/ADD64成功返回的有效字节由已接受length和beat_index确定，尾字节不检查/不计数，不要求新增keep字段。

数据请求按被接受header的顺序收wdata，同一数据通道不交织；READ不占数据收集队列，不阻塞其后的合法数据收集；但READY并不越过此前事务的排序屏障。首版TX按全部header接受顺序发布到TL，另有仅含数据请求tag的数据收集顺序队列。接收后畸形数据在尚未执行时按§9收束/隔离且无内存副作用；已经发出/不可确定副作用的请求返回UNKNOWN，不能释放后重试冒充未执行。

工程status8：0 OK、1 BAD_REQUEST、2 NOT_SUPPORTED、3 ACCESS、4 MEMORY、5 UNKNOWN；与32bit job结果及标准响应码不同。成功READ/ADD64在全部子数据/状态收齐前不向app发布任何beat，因此后续错误不会混入已发布成功前缀。失败READ/ADD64只发一次终止app_rdata(error=1,last=1,beat_index=0)，有效payload字节数为0，data忽略；失败WRITE发一次非OK app_wrsp。部分子访问成功而后续失败时整笔请求失败，不承诺回滚。

## 8. 配置/target/快照跨模块约束

target授权独立于本地job，入口由ABI v0.4的TARGET_COMMAND驱动；正常双端先停源、继续服务并排空在途，再关闭target和读回。force-close不能静默扣住已授信请求；故障不确定即隔离而非重新授权。完整配置包括描述符外的span/peer/timeout，跨域源保持到owner应答，不只复制64B。核心域快照一致，其他域的样本不宣称同一物理时刻。详见ABI与buffer合同。

## 9. 编码冻结补充：畸形输入与响应边界

本节明确工程app边界；不改变标准UPLI。非法/占用tag和不能确定操作/数据长度的header不产生req_fire，报告本地接口故障；上层不能以无限等待ready作为正常业务。有效tag/READ、WRITE、ADD64及1—256B包络内的合法header，才进入可计账事务。能力不足等可确定拒绝的操作在正确收齐其必要输入后返回NOT_SUPPORTED，不产生副作用。

数据收集严格以数据header队首和该header推导的E=ceil(request_data_bytes/64)拍为界，按实际wdata_fire计0..E-1。正确tag但beat_index/last/尾BE/error异常时锁存BAD_REQUEST，继续接受并丢弃此头剩余的**预定拍数**，不因早last弹头，也不因最后拍缺last额外等一拍。收满E后只生成一次本地错误，再按header发布顺序推进；不向TL/内存发出该请求。即使一个事务出错，输入方仍须提供其余约定拍；缺beat不能编造已收齐，由测试watchdog/控制者进入故障收束。

错tag、无数据header却来数据、或输入方提前切到下一事务造成关联丢失：立即锁存接口FAULT，停止新header及后续数据接管；不扫描/跳队首，不释放猜测的tag，不把错beat分派给另一个槽。已接受槽保持隔离与占用，只有本地通道协调隔离/重新初始化且旧引用已排除后才回收；不能用HIFM全局复位恢复。此类输入违约不承诺无条件继续正常流量。已接但尚未执行的请求无远端副作用；已发出者按实际结果或UNKNOWN处理。

每个app实例的rdata在一笔响应首拍开始后锁定tag，直至该响应最后一拍真实消费，不在beat间交织其他tag；不同完整响应之间可乱序，wrsp是独立通道，可与rdata并行。rdata成功必须status=OK/error=0，按对应请求长度精确计拍；错误必须非OK/error=1且单拍last=1、beat_index=0。完整响应消费前保留tag，wrsp只允许对应WRITE返回一次。双通道同拍对不同tag可以完成，对同tag不合法。

返回tag未知/未在WAIT_RESPONSE、错误操作通道、重复响应、跨tag插入或结构不符时，锁存本地响应接口FAULT，停止新准入并隔离相关未完成事务；不能将其计入正常completed、拿当前头猜身份或释放其他tag。任何已经输出的合法前缀都不构成整笔成功；已交付完整响应聚合规则仍适用。两类接口FAULT只表示工程通道违约，不自行生成正式线上恢复消息。

冻结范围与编码门禁见 [编码准入](../operations/CODING_READINESS.md)。CRV-01/02仍为完整Core必测项；C04已实现并局部验证单槽收集/保持状态机，多槽/正式UPLI及系统级验收尚未执行。

## 10. C19标准适配限制

本文valid/ready与紧凑字节都是本项目工程接口，不能作为真实UPLI信号合同。Common2.0所需信用/连接、Req与首数据同拍、连续发射、自然字节lane、DW/区域约束、身份映射与两种Read返回模式详见[标准边界](UPLI_STANDARD_BOUNDARY.md)。C04等工程叶子保持现有语义，由正式适配器承担转换；不改ABI字段假装已经是标准UPLI。
