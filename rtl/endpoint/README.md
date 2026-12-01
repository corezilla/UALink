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
