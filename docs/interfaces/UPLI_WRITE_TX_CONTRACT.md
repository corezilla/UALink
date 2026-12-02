# C22 单port WRITE/Atomic准备与发射控制

2026-12-02；Common2.0 §2.5 pp41—42、§2.6 pp43—44、§2.7.7 pp69—70、§2.7.8 p71、§2.8 pp77—82。来源/hash见[规范索引](../../references/specs/download_manifest.json)。消费C20信用及C21连接许可，不改HIFM/私有ABI。

## 范围与边界

一个station的N=1、PortID=0发射叶子，无多port TDM仲裁、READ旁路或完整标准Request codec。N>1时有效周期每N周期一次，不能把本叶子每物理周期连续输出直接复制到多port系统。WRITE使用1..4个已准备的自然位置512bit数据beat；预定义AtomicR/NR的单/双操作数均为1个数据beat，Atomic多beat拒绝；不宣称支持Vendor Defined Atomic。双操作数的32B/32B operand布局、ReqAddr/ReqLen/元素BE等由上游标准语义验证器准备，不能从私有ADD64猜opcode。

私有hdr_valid/ready交付request_fields（默认128bit不解释的已验证控制旁带，不是标准ReqMetaData8bit）、is_atomic、beat_count、VC、Request Pool选择及逐beat Data Pool mask。上游必须已完成标准地址/长度/权限/操作数/BE验证；私有response_reserved须来自真实响应owner的当前事务预留事实，未预留不准发射，FIRST/BURST撤销则隔离；本叶子不是该验证器，不能直接连C04紧凑字节输出。OrigDataVC固定等于ReqVC，Data Pool可逐beat不同。输出ReqNumBeats=beat_count-1、offset0..n-1、last及PortID0；其余标准字段与request parity由后续完整codec负责。

## Buffer及状态合同

单槽状态IDLE→COLLECT→PREFETCH→WAIT→FIRST→BURST→SENT→IDLE。hdr_ready只依赖本地空槽/enable/fault，不穿下游组合ready。hdr接受后整个槽占用；COLLECT逐拍接收已自然定位data512、BE64、poison、offset/last，可停顿，最后一拍完整写入后再同步预取第一拍；缺拍一直等待owner watchdog，不合成成功。错误offset/last/非法header/额外data使槽隔离到协调reset，不能覆盖/自动重试。

存储4×586bit=2344bit：data512+BE64+poison1+data分组parity8+BE/poison联合parity1。单写口，唯一写者为合法COLLECT，payload不reset清零；单同步读口+586bit预取寄存器，读写状态互斥、无同址读写依赖。WAIT预取稳定第一拍；FIRST/BURST沿输出当前寄存拍并同步取下一拍，不从上游或DDR临时拉数据。局部data parity错误转OrigDataError poison，BE/poison保护错误属于控制故障，禁止继续并隔离。不是ECC校正，也不代替request/信用/state等完整控制RAS。

WAIT用旧值检查Request至少1信用、全部数据Pool/VC信用以及两通道InitDone资格和C21双向beat许可及response_reserved。两套C20银行由本模块独占，无其他消费者；在FIRST真正发出前仍不会被其他请求偷走，故完整burst容量隐式保留在本独占单槽中，不能另向别的issuer共享原计数快照。新返信用最早下一拍用于准入。mask的所有所需信用在开始前满足，不能借未来返信用跑到中途。

FIRST同周期ReqVld/OrigDataVld，后续每周期一个OrigData、没有ready；正常情况下连续完整burst。enable只限制新header/起始检查，开始后下降不能切断burst；连接故障、信用错误或控制保护错误是fatal隔离例外，已发标uncertain，不自动补发剩余/恢复。合法信用返回独立于所有状态和enable持续接收，无ready；C21 credit_rx_enable在Ack后即有效。

最后一拍实际发出后才进入SENT，sent_valid保持至sent_ready；槽在该本地完成交接前不能复用。sent表示数据已离开本叶子，**不是Write Response、Atomic执行/响应、远端写入可见或DDR完成**，应用tag/响应context仍由原owner保留。fault时保留槽/数据和信用所有权；本地控制fault期间合法返信用仍计账，只有信用bank自身fault才冻结该bank，不清零取消真实授信；不以reset假装取消远端或DDR副作用；rst仅在全会话协调隔离的既有前提下清本叶子状态。

## 验证/时序出口

覆盖1..4自然beat的全部Pool mask、VC/Pool两种请求信用、Atomic单beat/非法多beat、请求与首数据同拍、offset/last/poison与旁带保持、缺一信用/缺数据不发、初始化/半连接不发、enable在burst中下降仍连续、SENT背压不覆盖、返回与发出同拍、故障后uncertain与保持。实际C20+C21联接及独立payload/信用账本检查；强制data/BE位翻转验证poison或隔离。默认宽度250MHz显式BUFG注册夹具综合/place/route、setup/hold与RAM映射留证，不能外推多port/生产吞吐或整板时序。

C22本地每事务收集/冻结不触发DDR访问，不改变staged模式每job仅一次DDR预取的既有合同；上游可重复提供已冻结job块。源DDR区、当前事务2344bit RAM及586bit预取寄存是不同占用，预算不得互相替代/漏计。此叶子不把数据直接编码进光口帧，也不释放C11/C12或DL replay资源，正式链路承载适配仍另行完成。
