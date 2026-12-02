# C36 HIFM服务上的100G工程闭环主机控制

基线C35 c9668e40d011fb44265c11c0356f961767f80bd6已push核远端。新主机适配复用既有HIFM Mmio与bounded_dma、现有DdrRegion/guard及C28控制资源读回，不实现新驱动/设备/DDR访问方式。C34的三bank地址/64bit build与C35实际MAC配置/结果语义为冻结输入；不使用旧fc4_replay.execute的128bit FC4 health/mailbox入口冒充此64bit诊断镜像。

read-only optical-status只读取UDBG/UOPT/UDMA本地银行，不访问尚未初始化的native MAC/GT桥，不写snapshot或产生DMA；状态独立采样，非原子快照。MAC读写只在真实UOPT POR/配置资格之后，按C35已验证整字序列完成，FEC固定当前4×25G NRZ关闭，不推测模块/对端能力。管理读写结果用实际readback、GO接受计数、结果tag和fault核对，CPU store返回不当作原生成功。

控制器/bench CLI继承HIFM既有“独占debug访问”前提：实际HIFM/操作者必须持有两PF与DDR资源的全局所有权，覆盖整个操作及任何UNKNOWN。进程内guard只序列化现有Mmio/DMA，绝不宣称跨进程/崩溃后lease；本项目不另造持久锁/所有权协议。退出CLI、释放mutex或发现CSR清零都不构成恢复，调用者需先协调全部master/DDR/光口epoch。

仅单端外部物理自环，不能假设已有双板echo固件/标准UALink对端。先验证镜像与资源/空闲，使用实际UOPT和native MAC配置；未ready不启动DMA。启动后仅支持干净首次（GO/tail全0）或已知完整自环epoch（GO=tail、TXtail=RXtail+1、无busy/result/fault/pending、原生计数对应），饱和/歧义/部分启动均拒绝，不自动重试。首次先arm RX，再warmup和实际帧；按引擎独立配置，TX QUEUED后仅其本地结果可consume，RX在字节/全部padding及实际MAC计数核对前保持结果，不因单个W/B/计数而释放。

TX/RX沿实际HIFM地址分别使用0x1fc000000/0x1fe000000、各32MiB，PL映射从硬件读回核对9fc000000/9fe000000。上传源后独立读回；目标按64B物理写足迹读回，逐字节及padding零比对。W/B raw计数仅本次已知VISIBLE时解读，失败保留原始采样范围。整次成功仍只证明工程以太自环/HIFM服务，非UALink标准Core、远端ACK或持续100G。

所有参数在IO前验证；首次潜在有副作用调用前锁存uncertain，之后任何异常/超时/短传输/错误结果或未知状态不清状态、不consume未知结果、不重复提交。CLI将UNKNOWN与参数/忙状态分开；不提供clear/reset/retry命令。测试分软件CSR fixture/真实HIFM稀疏文件DMA与真实原生RTL组合，未访问实际设备就不标真板。

## 使用入口

在仓库根执行 `PYTHONPATH=sw/lib python3 -m ualtest optical-status --help` 或 `optical-loopback --help`。两者均需 `--binding`、`--hifm-tools`（原 fc4_replay.py）、其固定 `--hifm-sha256` 和原 `--mmio-helper`。binding沿用[实际管理合同](HIFM_CONTROL_BINDING.md)的明确设备路径、地址映射确认和16位十六进制build；本镜像MMIO必须1MiB。设备路径/build由实际driver/image提供，不能将测试fixture值用于真板。loopback另需原HIFM DMA binding（两个设备路径、positional_device_offset、允许的test_ranges），必须覆盖分配的TX/RX区域。

默认生成60B以太测试帧；可设 `--bytes 1514 --tx-offset 4097 --rx-offset 4032 --tag 7` 覆盖跨页及padding，或用 `--frame`提供完整pre-FCS字节。调用前由操作者取得真实全局owner，并使外部自环/安静链路就绪。CLI本身不取得跨进程lease。退出码0只在所有工程oracle成立后返回；4=UNKNOWN保留owner，5=BUSY不自动重试，2=参数/ABI错误，3=只读/建连transport错误。启动/GO后键盘中断与cleanup异常也返回UNKNOWN；关闭Mmio不取消硬件。

`--timeout`是单次轮询/原HIFM服务的边界，并非整个命令总时限；多个寄存器操作/原生管理服务可累计更久。状态含raw PRESENT/LOS，不将其电平推断成模块兼容性。当前无实际光模块/板卡访问证据。
