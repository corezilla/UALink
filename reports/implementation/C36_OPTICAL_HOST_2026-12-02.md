# C36 工程光口主机控制

输入main c9668e40d011fb44265c11c0356f961767f80bd6已push核远端。[合同](../../docs/interfaces/OPTICAL_HOST_CONTROL.md)、[fullreview](../../docs/reviews/optical-host-20261202/REVIEW.md)。复用未改HIFM 0.1.4 Mmio/bounded_dma和既有DdrRegion；不实现新驱动。RTL/IP/HIFM均冻结。

新增只读optical-status（只读本地三bank、不触碰未初始化native桥）与限定quiet外部自环optical-loopback。使用C35真实验证的MAC初始化/回读、C34三bank身份/资源映射；上传源后读回、RX先arm、首次warmup、逐引擎GO/结果/tag核对、目标完整padding读回与原生4统计一致后才consume RX。已知第二次epoch不重复warmup，UNKNOWN无retry/reset/consume。全局owner由既有HIFM/操作者持有，包括进程退出后；本地mutex只是IO序列化。

fullreview发现并修复GO后KeyboardInterrupt未转UNKNOWN、cleanup失败覆盖主异常两个实际问题。历史失败及测试夹具global-lock误用保留原日志；C28旧CLI按原字节归档核原receipt，当前CLI用C36指纹/重跑旧测试覆盖，不修改历史receipt。

12项专项PASS：60B首次及1514B下一帧、跨4KiB/64B足迹、tag回卷、实际HIFM DMA稀疏文件、原MMIO helper编译/真实文件只读；参数/身份/忙状态/短传输、数据与padding/统计/tag错误、UNKNOWN、GO后异常/中断、原生pending/无alignment、关闭异常均拒绝并保留owner。全回归153项143 PASS/10 skip（含此前11项专项），随后新增第12项真实helper只读测试并在12项专项全跑PASS。没有把fixture或文件DMA称作板卡通过。

未运行：实际PCIe/NoC/DDRMC/光模块/板卡闭环、该新整机STA/CDC/RDC/SDF、持续100G、正式UALink2.0完整Core。软件timeout为单轮询/原服务边界，不保证整条命令总耗时。当前软件只支持已冻结100G四lane NRZ/FEC off外部自环工程镜像。
