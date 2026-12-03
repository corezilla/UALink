# C35 标准 AM 模式联仿补充结果

证据审查基线 main f6edc110ac3c2ee32875a128b6161046a2964afa。A7048 原 C35 full 任务已完成；与显式 SIM_SPEED_UP fast 结果分别保存，不改写旧 receipt 当时的 NOT_RUN。

结果：`REAL_NATIVE_MODEL_FULL_AM_PASS`。真实 MRMAC/GTM 与 HIFM read-DMA/writer/fence 组合，外部 DDR 为协议模型；4 帧均为 native good，APP RX 与 DDR 独立逐字节检查各 1634 字节，含原 TB 的 padding、warmup resync、writer 反压后下一帧保持、fence 等待、真实 MAC reset 后 UNKNOWN 保持。模拟终点 1539500 ns；XSim CPU 14966350 ms，launch 用时 4:16:23。生成 compile/project 清单不含 SIM_SPEED_UP 定义。

运行后重新核对 47 个 UALink 输入、15 个 HIFM 输入，与原 C35 receipt 指纹一致；这是一项旧冻结输入的补充结果，并非从当前 main 新跑整机。源码、日志及其 SHA-256 见 [补充 receipt](optical_dma_native_2026-12-02/full-am-followup-20261203/confirmation.json)。原始 XPM 报告和 MMCME5 fractional BANDWIDTH 警告保留，未关闭检查。

范围：行为级原生 IP 组合验证。没有验证真实 NoC/DDRMC/PCIe 事务、物理光模块、板卡、持续 100G、CDC/RDC 或 SDF 时序；也没有完成正式 UALink 2.0 Core。C39 整机 STA 和 C40 PL 功能网表回放保持各自独立结论。

本批 fullreview：冻结输入→发现旧 full-AM 状态需要独立补充→复核采用追加证据而不改写旧快照→核对源码/编译定义/实际 simulate.log 的唯一 PASS 及无 Fatal/Error→检查 receipt 全部文件指纹。无 RTL/驱动/HIFM 修改；未重复运行耗时四小时的同输入仿真，未运行新的功能回归。本批仅归档已经完成的真实任务。
