# C20 单port单通道UPLI发送信用叶子合同

2026-12-02设计冻结；C20已实现，运行与物理结果见[C20报告](../../reports/implementation/C20_UPLI_TX_CREDIT_2026-12-02.md)。依据Common2.0 §2.6（PDFpp43—44）及§2.7.8（p71），© 2025-2026 ULTRA ACCELERATOR LINK CONSORTIUM, INC. ALL RIGHTS RESERVED. 来源/hash见[索引](../../references/specs/download_manifest.json)。本叶子不生成标准报文，不是完整UPLI连接或跨通道调度器。

## 范围与端口

实现`rtl/endpoint/ualink_upli_tx_credit.sv`：一个UPLI port的一个通道，四个独立VC计数加一个Pool计数。四类UPLI通道、四port由集成侧分别实例化/路由，不用当前TDM PortID屏蔽返信用。TL线上信用必须另实现。

| 端口组 | 单时钟域含义 |
|---|---|
| clk/rst | 本地同步、rst高有效；集成侧从标准UPLIReset_N同步转义，不能异步直连 |
| credit_valid/pool/vc[1:0]/num[1:0] | 选定port通道的返信用；valid时num+1=1..4，Pool时vc忽略；无credit_ready，不能被数据停顿反压 |
| credit_init_done | 经连接owner交付的标准初始化信号；叶子只确认信用初始化，不代表UPLI已连接或PHY ready |
| issue_valid/pool/vc[1:0] | 本周期实际发出一个beat的计账事件；发出前只能用旧值信用，不借同拍新返回 |
| can_issue | 对当前issue选择的旧值可用指示，受rst/fault/init_complete限制；最终Vld还须由外层连接/数据/排序规则限定 |
| pool_credits、vc_credits（VC0在低位） | 未用远端信用，宽度ceil(log2(MAX_CREDITS+1))；不是本地接收存储空闲 |
| init_complete/fault | 只报告本叶子信用初始化/计账事实；fault锁存，不能当远端取消 |

## 状态、边界与同拍语义

复位所有发送计数为0，禁止issue；初始化期间无条件接收合法credit_valid，按Pool/VC累加。INIT_STABLE_CYCLES默认2且必须≥2；连续高达到该值才置init_complete，未达标遇低清观察计数，已置后忽略done低跳变直到rst。确认沿的信用更新先纳入冻结的各bank初始容量；实际发送最早在确认后的下一周期。没有凭空预装本地buffer容量。

MAX_CREDITS默认255只是当前叶子测量包络，每bank独立上限，参数回归1/2/7/255；不是标准规定或生产资源分配。确认后各bank容量冻结，返回与issue原子合并，更新后不能超过初始容量；issue须旧bank>0且已初始化。所有增量显式扩宽，1..4返信用不能在小宽度上截断。非法issue、初始化容量溢出或运行返回溢出使整事件不应用并锁fault，计数保留；不得自动清零/重试。已错误发出的beat由外层错误隔离/UNKNOWN处理，不声称本叶子能撤回。

write/Atomic整组信用与数据预备、Req与首个OrigData同时发出、UPLI连接FSM、返回身份完整性保护/控制state RAS、credit-return parity、CDC及标准符合性仍在本叶子之外；不得以can_issue单独启动整笔write。

## 存储与时序验收

默认五个8bit计数+五个8bit初始化容量、少量init/fault状态，唯一顺序块写；无payload RAM、无DDR、无HIFM接口、无CDC。综合计数/比较/选择在寄存器边界内测量；250MHz仅OOC夹具候选目标，不是已冻结UPLI实际频率。

单元须覆盖：0初始信用/预完成issue拒绝、1..4解码、四VC和Pool隔离、Pool忽略VC、InitDone单拍毛刺/中断与2/3周期资格、确认沿/确认后忽略done、同拍返回/发出、旧0不旁路、初始及运行溢出、fault保持/同步reset、多个port bank并行返回。独立oracle应以整数事件账本推导，不从RTL输出反推。实际仿真和综合/布局布线、setup/hold报告见C20交付；无板级签核。

集成前提：连接owner只在对应信用接收方向握手完成后呈交credit，双向握手及信用初始化均完成后才可呈交issue事件；can_issue仅表示信用可用，最终UPLI Vld还须与真实连接、数据准备及排序条件共同限定。不能用信用初始化完成替代连接握手，也不能因数据反压而停止采样已合法呈交的返信用。
