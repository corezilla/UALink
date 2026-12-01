# C11 独立100G调试帧buffer冻结合同

2026-12-02。本合同仅开放工程叶子C11；完整B03、Core承载及真实GT/管脚仍OPEN。父设计：[光口设计](../modules/platform/UALINK_OPTICAL_DESIGN.md)。模块`ualink_frame_cdc`使用真实AMD XPM；`ualink_mrmac_keep_codec`转换Non-Segmented元数据。

- 帧口384bit/48字节，小端紧凑字节；60～1514 B，含以太网L2头、不含FCS。非末拍keep全1，末拍仅LSB连续非零keep；禁止中间空洞、抢占/恢复、jumbo。MAC绑定必须配置TX插入/RX剥除FCS并校核帧长度；本批不声称已完成该寄存器初始化或Core封装。
- 16槽，每槽32×384bit（1536 B物理跨度），每方向payload共24 KiB；最小2槽用于拥塞测试，SLOT_COUNT只允许2/4/8/16。数据用一块双时钟simple-dual-port BRAM数组，不清零payload RAM。
- 每槽首次接受数据时占用；数据/keep/error/slot/offset一同寄存。完整末拍写RAM可见且检查通过后才推入描述符FIFO；坏帧整帧丢弃。接收中永不提前发布或归还占用。
- 描述符和归还token分别走XPM_FIFO_ASYNC（深32、同步3级、FWFT），不跨域逐位同步长度/指针。读完最后一拍的真实握手才提交归还token；写侧收到token后才复用RAM槽。跨域延迟只保守减少可用槽，不提前释放。
- TX模式DROP_WHEN_FULL=0：无可用下一槽时首拍反压；接纳后整帧已预留容量，不从下游ready组合贯穿到源端。RX模式=1：初始化完成后持续消费，包括丢弃流；下一槽不可用时整帧丢弃并计数，不能中途重新准入。轮转下一槽不可用采用保守拒绝，不声称总空闲数为0。
- RX启动/公共复位后丢弃至首个tlast，计入resync丢弃；随后从完整帧边界准入。可能丢掉第一整帧，独立调试应发送warmup帧。TX源须共同复位并放弃旧半帧。缺少tlast的坏/超长流持续隔离至帧尾或公共复位，不猜SOF。合法长度内若丢失tlast、又没有MAC错误或可见SOF，仅凭此字节口不能区分“更长的一帧”和“截断后拼接”；链路/截断故障须由MAC/控制器触发公共复位隔离，不宣称本叶子自动识别所有截断。
- 所有domain共用一次异步assert reset，各域XPM同步释放，FIFO自身rst另经各写域XPM_CDC_SYNC_RST同步置位与释放；复位期间两个时钟必须恢复并运行，保持reset至少各域5周期，等待两个FIFO本地域reset_busy均清除后才能使用。禁止单域独立flush/重复reset打断busy；正常运行按AMD要求使用free-running时钟。停钟case仅为故障隔离仿真，真实恢复需恢复时钟、停止准入、公共reset并重新起链，不是已签核的运行模式。
- 接收/检查/发布流水与同步BRAM读预取队列支持连续beat；读侧3项弹性队列计入在途RAM读取，反压延迟不越界。slot身份随读数据/末拍进入队列，允许预取下一帧；归还仍只在对应末拍消费时发生。
- wr_published/wr_dropped及分类计数在写域，rd_delivered在读域，均模2^32，只有公共复位清零。wr_fault/rd_fault为本地域粘滞内部合同故障，不能直接多bit同步到管理；以后通过既有快照接入。

## 时序与容量边界

RAM写输入寄存→同步写；解析keep/长度与payload写CE分开；描述符在最终数据写后发布。RAM同步读→已计账在途→读侧弹性队列→消费者。输入ready仅依赖本地域占用，读发射仅依赖本域队列/在途数，不组合依赖消费者ready。

物理小样使用请求频率390.625 MHz与300 MHz、两个方向交换；300 MHz是本增量实验目标，不声明HIFM/原Core接口已变频。全槽payload RAM24 KiB/方向，另有描述符/归还FIFO和少量输入/输出寄存；实际RAMB/FF、D及CE、setup/hold、CDC例外以同版报告为准。

16槽是首版独立调试配置，不保证任意MTU/持续速率/DDR暂停下无丢弃。100 Gbit/s每1 μs为12500 B（约12.21 KiB）；无界暂停不可吸收。测试需分别覆盖合法线速节奏、小帧/长帧、输出长期停顿及溢出恢复。工程512bit应用口到该帧口的封装/变宽尚未冻结，不在本批猜测。

## 本批验收

真实XPM的异步时钟仿真：正常长度/所有短尾、输出停顿、队列满、错误/稀疏keep/短帧/超长/截断、复位残留、时钟暂停恢复和槽复用；独立字节oracle检查顺序/边界及握手稳定。实际384bit/16槽和2槽各测试。FPGA综合/布局布线、RAM映射、setup/hold/CDC另行留证；局部结果不外推完整板级。

复位与busy约束依据：[AMD UG1353 2025.2 XPM_FIFO_ASYNC](https://docs.amd.com/r/2025.2-English/ug1353-versal-architecture-ai-libraries/XPM_FIFO_ASYNC)、实际安装的2025.2 XPM模板。32bit事件计数仅为原始诊断，长时间测试需在无歧义采样间隔内由上层累加，不是完整job的64bit总量。
