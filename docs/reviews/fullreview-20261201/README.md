# UALink 新增设计 Fullreview

2026-12-01，单代理审查/修订，不是独立批准。范围为新增系统/模块/接口、私有ABI及必要图稿/验证引用，HIFM原模块设计和RTL不改。

1. [冻结输入](input-manifest.json)：34项原始内容摘要；原文在build审查目录。
2. [初始发现](01-findings.md)：9项，7个P1、2个P2。
3. [建议复核与修改清单](02-decisions-checklist.md)：逐项接受/修改、风险与验收。
4. [修改后复核](03-post-review.md)：实际结果、证据和仍开放的设计/实现门槛。
5. [静态与规格算例检查](checks.json)：不等于RTL/板上验收。

现行 [ABI v0.4](../../../sw/abi/shell_abi_v0_4.json)新增独立target控制；v0.3冻结不改。描述符64B/结果128B布局保留；旧客户端精确版本检查会拒绝v0.4。目录与布局更正不触发HIFM新驱动/服务实现。
