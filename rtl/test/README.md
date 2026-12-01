# C05 READ校验叶子

`ualink_read_checker`是单事务READ校验器，不是完整多tag scoreboard、发生器、job控制器或ADD64 bitmap。上下文必须在发请求前安装：tag8、address64、length16（1..256）、verify1。TAG_COUNT为1..128，时钟同域、同步高有效rst；复位只能在协调隔离后执行。

verify=1时先通过独立expected口按512bit/beat16/last冻结整笔期望（4拍最大）；期望必须由模式oracle或已冻结staged源产生，禁止从响应复制。校验器不实现HIFM/DDR预取。verify=0不需要expected，结果仅表明响应完成，不宣称数据正确。只有ctx_ready表示可安装上下文；不得依据ctx_ready推断期望已经冻结/可发业务，新增prepared仅在本上下文已准备好等待首响应时为1，与响应字段/valid无关；父级等待prepared并按自身发起状态至多发布一次请求，不能把它当重复发起许可。

响应使用r_valid/r_ready、tag8/status8/beat16/data512/last/error，沿用工程接口，不接线上UPLI。成功按上下文精确计拍，非OK只允许第一拍终止错误，零verified字节。缺拍保持占用，错tag/结构置sticky fault；上层watchdog/UNKNOWN另处理，不在叶子内自动重试或清槽。

实现分成输入捕获/同步读取期望、64字节差异掩码、8组优先定位、组内字节定位、推进/结果；不存在64项串行优先链返回当前r_ready。输入ready只依赖本地接收状态与字段合法性，不组合依赖result_ready。处理期间响应源可以保持下一beat valid并等待。第一处差异按最低逻辑字节偏移确定，整笔收齐后才发布一笔结果。首错64bit窗口从差异字节起跨beat取最多8B，短尾高位0；用同步字读/逐字节组装，错误路径每字节两拍，不放512bit动态宽移位进准入路径。

结果valid保持至ready，包括tag、response_status、completion_ok、verification_performed、verified_bytes16、mismatch1、first_error_address64、compare_values_valid和expected/actual_low64。mismatch是一笔事务的布尔值，由父级每笔加1；verify=0时mismatch/verified_bytes/compare_values_valid均0。非OK完整响应completion_ok=0、verification_performed=0、verified_bytes=0。结果首次公布后遇到重复输入也不能撤valid或改内容，fault后禁止新上下文，已公布结果可消费一次。

实际暂存为独立expected与actual各4×512bit；不是共享C04响应槽。actual仅用于首错窗口，结果消费前保留，payload RAM不复位清零。另有actual_q/expected_q各512bit，共128B复用流水保持（比较和首错读共用同一对寄存）；加上结果/差异掩码/上下文/状态等，512B RAM不是总物理资源，BRAM/FF取整需综合取证。正常每beat需捕获/比较/推进，首错定位另加局部流水；该调试候选不承诺线速。父级必须保留响应资源并合法背压，不能将本r_ready接物理RX。生产映射、II、目标时钟、setup/hold及多槽扩展需单独取证。

## C08 ADD64旧值集合校验

`ualink_add64_checker`限定operand=1、count1..4096、initial+count不回绕。start握手必须带refs_quiesced，表示上一上下文所有引用已由父级收束/隔离；单纯ACK结果不构成此事实。输入tag/status/old是已完整接收且由父级验证所属事务的返回，不按顺序推断原子执行顺序，也不代替C07 tag拥有权。

64×64bit bitmap在start后逐字清零，再prepared；不异步复位4096bit。每响应捕获、范围判定、同步读位图、更新分级，重复值只计实际收到一次但不增加unique。响应status非OK单独记错，status5设置result_unknown，不能把UNKNOWN当确定失败。value_ready不经bitmap组合返回；父级保留响应资源、合法背压。

finish表示父级结束本次有限返回审计，缺失值仍可形成失败审计结果，但不是任务安全收束/DDR回收证明。value与finish同拍时真实value优先；finish保持到可接受。count达到后额外value拒绝、fault并记录EXTRA，不重复计数；若finish同时到可关闭失败审计，父级仍须隔离那个未接受的额外输入。

结果保持到消费：bitmap_pass、unknown、responses/unique/missing、expected_final及首错code/tag/status/old。code0无错、1重复、2越界、3响应非OK、4额外响应、5缺失、6配置非法；缺失/配置没有真实首错tag。已经公布结果之后的新异常只置fault，不改历史结果。bitmap_pass只证明旧值集合，最终远端值仍须独立READ，expected_final只是期望，不能冒充观测值。

bitmap512B外加局部保持/计数；word_q同步读后才用，payload无需reset清零。模块没有run_id/线上epoch/自动重试，不提供标准原子实现。实际RAM映射、吞吐/时序及与多tag/job集成仍待验证。
