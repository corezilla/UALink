# C36 fullreview：主机状态/初始化/工程自环

输入main c9668e40d011fb44265c11c0356f961767f80bd6已push核远端。HIFM/全部RTL/IP配置冻结，新增软件适配而不改原服务。

- HC01 P1：沿用Mmio/bounded_dma/DdrRegion，同一个实际owner guard覆盖全操作；不要用本地Lock替代实际全局lease。HIFM原execute强制128bit health镜像，此64bit UDBG/UOPT/UDMA不能伪造兼容；仅复用真实底层服务。推荐接受，新薄控制只处理新CSR。
- HC02 P1：只读状态不读未初始化native桥，避免诊断读本身触发watchdog/quarantine。初始化只用C35真实验证序列、fullword/readback，不触碰未知GT寄存器或FEC自动选择。
- HC03 P1：首次warmup与已知epoch分开；GO/tail/原生统计及pending必须相符且未饱和。RX arm时允许TX两次配置，TX结果不是远端完成；guard不嵌套、不隐式退出owner。
- HC04 P1：源上传+独立回读、目标整64B足迹/padding独立校验、tag/build/结果再验证后才消费RX。原writer raw计数在VISIBLE前不跨job归因。
- HC05 P1：首次副作用前标unknown，超时/短DMA/post-submit异常无retry/clear/consume；未知退出后外部owner仍保留，进程重启/CSR清零不构成恢复。
- HC06 P1：CLI输入与实际source hash/映射显式校验；设备路径不猜。原生数据已由C35验证，软件fixture不冒充真实NoC/设备，实际设备测试暂未运行。

验证清单：实际HIFM API/指纹→参数/身份/所有权和各异常阶段的软件fixture→真实HIFM DMA文件子区→CLI只读/bench边界→必要回归/静态→修改后复核→提交push/核远端，再下一批。正式Core/真实设备/整机时序不在本批关闭。

## 发现复核与修改清单（实现后第一遍）

HC07 P1：实测 post-GO KeyboardInterrupt 绕过 Exception 捕获，调用者得不到 UNKNOWN。接受：仅新增控制器捕获 KeyboardInterrupt 并保持 sticky uncertainty；不吞 SystemExit/其他 BaseException，不改 HIFM。失败证据保留 failures/HC07-keyboard-interrupt.log；验收为 GO 后中断返回 BindingUncertain、不得消费或重试。

HC08 P1：CLI finally 中 close 抛错会覆盖原 UNKNOWN。接受：已有异常路径尽力关闭、保留主异常；成功路径 close 出错对 RW bench 返回 UNKNOWN，RO 保留原 transport error。测试同时注入 GO 后异常及关闭失败，仍 rc4/保留 owner；不把关闭解释为取消硬件。

HC09 证据演进：C28 receipt冻结旧CLI hash，新命令改变该文件会触发静态门禁。接受：不改C28 receipt、不伪称旧验证覆盖新CLI；归档git HEAD中的原字节，仅C28的这一个旧源码以归档核hash，当前CLI由C36新hash及重跑C28测试覆盖。其他C28源码仍必须匹配原hash。

测试夹具首次错误：patch threading.Lock 影响真实HIFM DMA线程库，导致额外stderr/UNKNOWN；仅patch CLI模块的threading引用，保留Python真实线程锁并恢复临时service patch。失败日志保留 fixture-global-lock.log；不是DUT问题，未修改HIFM服务。

## 修改后复核 / 交付范围

HC01—09逐项关闭本批实现项：实际原HIFM API未改；三bank identity/build/PL map、64B足迹和跨页几何核对；guard单层持有、未知不可复用；CLI与library同路径且关闭失败不覆盖主UNKNOWN。12项专项全部PASS；全回归153项143 PASS/10 skip后新增真实helper只读项，12项专项重跑PASS。静态合同23 STARTABLE叶子/7 BLOCKED、17 OmniGraffle画布及导出hash未变。HIFM tracked源码无修改，原2个untracked项保留。

顺序自审，不声称独立peer review。未运行实际设备、原生host硬件闭环、STA/CDC/RDC/SDF/标准Core；不由软件mock PASS解除这些门禁。当前已知无本批未修缺陷；需用户/实际HIFM提供跨master独占owner及实物链路，属于部署前置，不制造新锁机制。
