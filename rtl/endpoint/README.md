# Core 资源计账叶子

`ualink_resource_ledger.sv` 实现 [TL四项账本](../../docs/modules/endpoint/UALINK_TL_DESIGN.md) 的C03叶子，不含标准VC/credit线上编码或完整TL。容量单位由上层选定，所有输入必须用同一单位。

参数CAPACITY=1..2^30-1，默认128仅本地参数候选；COUNT_W=max(1,ceil(log2(CAPACITY+1)))。clk为调用者本地域，rst为同步高有效。复位将全部容量置free，只允许初始化或确认旧授信/引用已隔离后使用；不能用rst取消真实对端授信。

| 输入/输出 | 位宽 | 行为 |
|---|---|---|
| event_valid/event_ready | 1/1 | 一组事件原子接管；调用者保持全部字段到fire |
| grant_new/reserve_local/arrival/commit_local/cancel_local/release_occupied | 各COUNT_W | 分别free→granted、free→reserved、granted→occupied、reserved→occupied、reserved→free、occupied→free |
| free_unpromised/granted_unspent/local_reserved/occupied | 各COUNT_W | 同沿旧状态出发，一次更新；四项和为CAPACITY |
| applied | 1 | 接管沿后输出一个周期；连续合法fire可连续为1，不是toggle |
| fault | 1 | valid携带非法事件在该沿锁存；整组不更新，保持至合法协调reset |

event_ready只依赖本地旧账本、fault/reset和本组计数合法性，不借同拍release/grant/commit结果。调用者必须先让grant_new在此fire完成容量保留，随后才能向对端公布授信；不能先发线上grant再来记账。arrival/release等真实事实由上层已承接并形成精确一次事件，绝不能将本模块ready接到不可暂停物理RX。

非法组合是调用者/上游故障，ready=0且下一沿fault=1；不把它当正常可重试背压。此时若有物理到达/既有副作用，上层必须保留其缓冲与引用并进入隔离，不能因为本组未记账就释放。正常适配应只产生合法完整事件；不得静默丢掉本组中的真实arrival/release来凑合法值。

例：free=4，沿n提交grant4，沿后free0/granted4。沿n+1最多arrival4，不能同时本地reserve1；同拍释放的空间最早下一拍可用。唯一always块更新账本，小加法比较不串联至光口/内存ready。增加流水或改事件聚合需重新核对守恒和边界延迟。

仿真由 `verification/tests/test_resource_ledger.py` 调用Icarus/vvp。候选参数128已功能仿真/lint；生产规模、实际物理映射、目标时钟、setup/hold与集成CDC仍未验证。

## C04 单槽组装与响应保持（编码合同）

`ualink_request_collector`仅持有一个正在组装/交付的请求；`ualink_response_hold`仅持有一个预先安装的期望及其完整响应。两者都不是N=128 admission/tag分配器；tag全生命周期归父级，collector的输出消费仅交接暂存所有权，不释放应用tag。响应context必须在真正发请求前安装。初版单槽会反压后续header，不能把它当已实现的多header队列/READ旁路性能。

req字段为tag8/op16/address64/length16；req_meta是参数META_W位不解释的旁带（默认1），只保存/转发，不定义标准attrs/路由。数据512bit/BE64/beat16/last/error。tag合法范围由TAG_COUNT参数1..128确定。READ无数据；WRITE按length；ADD64必须8B对齐、length8并低8BE全1。未知header不接受并置fault。已知头的帧错误精确丢弃预定拍数，输出BAD_REQUEST元信息且不输出数据；父级必须将非OK头转成本地错误，禁止送TL/内存执行。

collector先收全，再输出稳定out_req_valid；头消费后才能输出wdata，数据最后一拍消费后才复用暂存。输出为512bit分拍，不导出2048bit全事务组合总线。4拍data与BE各自保存，payload不复位清零，只以状态/拍数约束有效读取。缺beat持续等待外部watchdog/协调隔离，不擅自合成成功。关联错误置fault、保留引用；不能扫描后续tag自动同步。

response_hold的expect字段tag8/op16/length16，加META_W旁带；WRITE只收wrsp，READ/ADD64收rdata。输入整笔成功数据收齐才公布输出；非OK读取响应只能一拍且零有效数据，其他结构错误置fault不正常完成。单槽下不同时容纳不同tag的wrsp/rdata，多槽父级需分配独立保持资源；此限制不改变全局接口的双通道独立要求。

两模块clk/rst为同域同步高有效；复位仅在协调隔离后。fault锁存后停止新输入；**已公布的输出valid仍保持并按握手消费，不能撤销或反复重复输出**。输出status=0/1/2..5沿用工程app状态，不是job或线上状态。状态边界切断下游ready回输入（输入ready只依赖本地槽/字段合法性），所有输出元数据随payload保持。现阶段浅4拍存储为局部寄存/选择结构，生产映射/目标时钟和setup/hold仍待实际物理检查，不能从本批仿真外推。

## C07本地tag生命周期表

`ualink_tag_table`记录caller选定的tag0..TAG_COUNT-1，未定义标准线上身份/路由，不含attrs/metadata副本。FREE→RESERVED→ISSUED→HELD→FREE分别由RESERVE/ISSUE/COMPLETE/CONSUME事实驱动；任何占用态可标UNKNOWN，UNKNOWN只能由RECOVER且isolation_proven确认旧链路/内存/返回/offer引用全部安全隔离后回收。迟到完成不会自动取消UNKNOWN。isolation_proven是父级可信事实，不是新线上epoch或“本地空闲”替代。

单cmd通道每次完整接管tag8/action3/isolation_proven，QUERY0、RESERVE1、ISSUE2、COMPLETE3、CONSUME4、UNKNOWN5、RECOVER6；结果tag/action/before/after/code保持到消费。code0成功、1非法tag、2状态/动作不允许、3缺隔离事实，拒绝不改表/计数并置sticky fault。fault禁止新RESERVE，但真实在途的ISSUE/COMPLETE/CONSUME/UNKNOWN/RECOVER和QUERY仍可处理，不因诊断错误丢失完成事实。清fault仅可在全局协调隔离reset后进行。

复位只清本地控制/计数，逐项清3bit槽表，initialized前不接命令；不产生128项同拍reset/clear扇出。同步读槽后检查/更新，再持有响应；同一槽没有多个写者。计数in_use/issued_pending/held/unknown_pending与表唯一对应，不包含DL replay或DDR控制器计数。真实无法暂停事件必须由父级有容量的事件保持/队列提供，不能将cmd_ready接物理RX。

存储为TAG_COUNT×3bit，另有局部寄存/计数；本候选单命令多拍，生产吞吐/端口并发/物理映射尚待评估。它是独立tag拥有权单元，不是完整app admission或多tag scoreboard。协调reset不能取消仍实际存在的外部引用。

## C20 UPLI发送信用叶子

`ualink_upli_tx_credit.sv`实现一个port、一个UPLI通道的四VC+Pool发送信用；标准依据、端口、复位/故障/同拍语义及集成限制见[合同](../../docs/interfaces/UPLI_TX_CREDIT_CONTRACT.md)，实际测试/综合见[C20报告](../../reports/implementation/C20_UPLI_TX_CREDIT_2026-12-02.md)。与C03本地资源账本、TL独立信用不同；初始化容量不能预装，can_issue不能单独启动WRITE/Atomic。无ready用于阻挡合法返信用。

## C21 连接控制

`ualink_upli_connect.sv`按[连接合同](../../docs/interfaces/UPLI_CONNECTION_CONTRACT.md)实现Originator/Completer同域Req/Ack保持、reset后间隔及两个信用方向/双向beat的寄存许可。rx_prepared由真实接收资源owner给出并保持；不生成时钟、不清DDR副作用、不提供payload buffer或生产控制RAS。[验证报告](../../reports/implementation/C21_UPLI_CONNECTION_2026-12-02.md)。

## C22 准备与发射

`ualink_upli_write_tx.sv`：N1/Port0，已验证request_fields和自然位置data/BE输入，4×586bit含局部parity、单同步读/写、单槽独占C20 Request/Data信用银行，response_reserved与C21连接许可共同门禁；首Req/Data同拍、完整burst连续、SENT应答前不复用。缺拍等待owner watchdog，禁止ready直连UPLI。sent不是响应/DDR完成；[合同](../../docs/interfaces/UPLI_WRITE_TX_CONTRACT.md)及[报告](../../reports/implementation/C22_UPLI_WRITE_TX_2026-12-02.md)明确边界。
