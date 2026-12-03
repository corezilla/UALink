# C43 光口 PL 两角真实回放：时序失败

执行标签 `ualink-optical-timed-c43-r2-20261203`，源码 `7f3becc3b3f6b9896e0a1395020f6ee24e35a0e0`；最终完整设计 DCP SHA `8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8`。本轮修复仅在验证工具中补齐边界/相位，没有改旧布线、生产 RTL、HIFM 或约束。

| 实际运行 | 数据 oracle | 时序结果 |
|---|---|---|
| 新相位 F_impl | PASS；独立黄金源偏移负例按预期 Fatal | 无 SDF，不作时序结论 |
| fast/min | 6116 字节、92 padding 字节 PASS，终点 50.676 us | **FAIL：161 条 FDRE R 脚 `$width`** |
| slow/max | 同上 | **FAIL：77 条同类 `$width`** |

两角均完成，runner 均正确退出 1，没有用数据正确豁免脉宽。未检出其他种类 timing violation；这不意味着所有场景或 CDC/RDC 通过。快/慢角 cgroup 内存峰值约 3.06/3.05 GiB，OOM 计数为 0；保留原四个 HIFM 展开任务。

问题集中在新增 TX `state_reg[2]` 和其 prefetch `state_reg[0/1]`。快角分别 20/72/69 条，慢角 20/30/27 条。真实 DCP 表明 TX state[0..2] 的 R 共用 LUT5 译码，prefetch state[0..2] 共用 LUT2 译码；两组 state[3] 使用协调 reset FF。共享译码的六个 FF 是后续 C44 修正范围。HIFM 已有同类 [同步清零到 D 的方法](../../../HIFM/DATA/hifm-system-main/firmware/acu-fpga/tools/vivado/fc4_acc_alignment_opt.tcl)，只引用原方法并适配新增作用域；不能改 SDF 或关闭脉宽检查。[AMD 同步复位说明](https://docs.amd.com/r/en-US/ug949-vivado-design-methodology/Synchronous-Reset-vs.-Asynchronous-Reset)解释了同步复位的采样和控制集重映射，但不构成本轮违规豁免。

边界修正保留同一 DCP 的 64213 条内部数据连线、9039 条 BUFG 到 FF/LUTRAM/BRAM 的真实时钟连线，以及全部 9000 个带 TIMINGCHECK 的实例。逐条原样保留延迟，仅改变切分相对路径和 clock 源端口名称。3245 条外部数据输入、1205 条输出属于明确协议模型边界，清单/hash 保留在远端。此前 C41 所称 65418 条“内部”连线，进一步分类后包含这 1205 条外部目的连线，现以本次完整分类为准。

快角时钟线延迟 2.3253–2.9612 ns，慢角 3.3886–4.1837 ns；驱动在 5 ns 非采样相位。工具两角均报告 SDF 标注成功，未报告未匹配项。上述条目数是文件库存核对，**不是工具逐项实际命中计数**，XSim 未输出该计数。错误根实例在真实同一 DUT 上明确发出 43-5654/43-3918 并跳过标注；旧 runner 因诊断文本格式不同退出 1，后续严格核验器复核确认预期拒绝，原状态保留。首次 F_impl 的旧 BRAM 警告漏项也保留失败记录，改成冻结 C40 日志逐条匹配后重新运行通过；未关闭厂商检查。

本轮回归 172 项（162 PASS/10 skip），最新专项 10 项通过。原始日志、输入身份、每角网表/SDF/fixture 指纹、资源记录和逐项结果见[receipt](optical_timed_replay_2026-12-03/confirmation.json)；[fullreview](../../docs/reviews/optical-timed-replay-20261203/REVIEW.md)保留所有发现和建议复核。新物理修正产生的新 DCP 必须重新验证，旧 STA 通过和字节正确均不能关闭此处失败。

范围是完整布线设计内的 optical_dma 父级 PL，使用明确 DDR/APP 外部模型；不含真实 NoC/PCIe/DDRMC/MRMAC/GTM 事务或整板，未关闭 CDC/RDC、正式 UALink 2.0 Core。
