# UALink 新增设计 Fullreview：初始发现

日期：2026-12-01。单代理分维度审查，不是独立同行批准。修改前34项输入hash见 [input-manifest.json](input-manifest.json)，原文副本在 build/design_fullreview_20261201/before。UALink无Git元数据；不触碰HIFM源设计/RTL或运行任务。

## 结论

复用HIFM、独立Core与新增光口的范围合理，但原稿尚不足以作为完整编码依据。下列为已确认的工程合同缺口/矛盾；OI-01—06的标准与物理依赖另列，不把它们伪装修复。

| ID / 优先级 | 修改前位置 | 证据和具体后果 | 修正建议 |
|---|---|---|---|
| FR-01 / P1 | APP_ADMISSION §3/5/6；接口目录 IF-APP | 所有请求统一进入COLLECT；READ无wdata，可能永久等待。ADD64仅在测试描述符有operand，工程口未规定操作数在哪里；tag由谁选及0..N-1合法域、byte/last规则也未定 | 冻结工程READ/WRITE/ADD64的输入/完成、tag归属与紧凑beat合同，明确不是标准opcode |
| FR-02 / P1 | DDR_BUFFER §3/6；HOST §7；ABI v0.3 §2 | target_grant仅在端口表，软件却要求两端授予/关闭；v0.3没有相应命令或独立状态。把本地run结束当target关闭会破坏双向并发 | 新增项目私有target命令/状态与pending，单独修订ABI，不借用Core enable或虚构已有寄存器 |
| FR-03 / P1 | BUFFER_AND_OPTICAL §2 DRAIN；HOST §7 | 停止本地请求同时关本地target，未覆盖已授信/排队但尚未被存储接受的对端请求；若仅拉低ready，双方都可卡在DRAIN | 正常两端先停源并继续服务，再关闭aperture；故障强制关闭仍保留接收/确定拒绝与控制进展，无法保证则UNKNOWN并隔离 |
| FR-04 / P1 | DDR_BUFFER §3/4/11；P1工程长度1—256 B | app数据512bit与256B槽未规定地址偏移语义。地址低6位=63、长256B会覆盖5个64B原生字；若按4拍直连会移位/越界或破坏邻字节 | 定义app紧凑字节布局与新增适配中的原生字拆分/重组、BE、4KiB边界和可见性；能力不具备时拒绝，不改HIFM服务 |
| FR-05 / P1 | MANAGEMENT §6/10；ABI §2/3/6 | SUBMIT只说复制64B，REMOTE_SPAN/PEER_HANDLE/DRAIN_TIMEOUT在外部寄存器；VALIDATE/PREPARED的写保护与跨域保持未统一，活动配置可能撕裂/被改写 | 锁存完整有效配置元组，从提交占槽至结果消费保护；管理/核心各自唯一写者，owner确认后发布命令结果，规定超时不可盲重试 |
| FR-06 / P1 | TEST_ENGINE §10；ABI §4；HOST §7/9 | WRITE verify任务无返回payload，单笔job与最终读回均可被称PASS；未verify测量也没有明确验证范围，可能把成功响应当完整数据校验 | 分开job完成与runner端到端数据结论；WRITE job verified_bytes=0，最终工作流必须独立比对；未verify不得宣称数据完整 |
| FR-07 / P1 | TL §5 | 保存granted_outstanding，却写capacity=free+reserved+occupied，未说明已授信/未到达如何扣容量，也未限制本地占用这些槽 | 将未花费远端授信、当前占用、本地预留和未承诺空闲严格分开；发授信即记承诺，接收只转账，不重复扣/退 |
| FR-08 / P2 | 图册11—17，尤其15；各模块§2 | 通用四框串行图把TX→控制器→RX画成一条处理流水；DDR源区连到权限级，管理命令/结果/快照也混为一条链，易按错误关系接线 | OmniGraffle分别画请求/返回、TX/RX以及各存储的实际连接；HIFM仍只作引用框 |
| FR-09 / P2 | ABI §5；MANAGEMENT §7；光口统计 | 单一snapshot tick/frequency配合跨域FEC计数被描述为全局一致，缺少采样时刻/窗口合同；可用来错误推导同时刻守恒或误码率 | v0.4保持核心域一致快照；跨域计数仅作区间样本，不支持的valid-mask清零；需要跨域时刻证据的指标保持未支持 |

## 其他维度

- HIFM复用边界、原模块内部不改、地址预算不默认扩大BAR：原稿已有正确约束，保留。
- 文档尚未实现/未签核的标注与旧21项模型范围：保留，不升级状态。
- 标准codec/VC/CRC/序号、光口IP/时钟/MTU、实际HIFM绑定/权限与地址、容量和物理证据：OI-01—06仍OPEN。
- 本轮不从不完整公开标准推定原生互通规则，不运行HIFM基础工程，不重做已有驱动/DDR/管理总线。
