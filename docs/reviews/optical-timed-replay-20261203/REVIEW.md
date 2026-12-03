# C43 光口 PL 两角回放 fullreview

冻结 main 15c199a968ecfc35902eb75a260f7704162d7d30；C39 最终 DCP SHA 8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8，C40 父级网表/C41 filter 审查，HIFM 0.1.4 输入不变。顺序自审，不声称独立评审。

## 发现、建议复核与清单

- TR01 P1：原 cell SDF 缺外部时钟且带 1205 条外部目的连线。接受从同一 DCP 的官方 filter 输出构造本项目显式切分：原样保留内部 64213 条 INTERCONNECT、全部原语 IOPATH/TIMINGCHECK；9039 条唯一实际 APP BUFG/O→内部时钟脚的连线只作源名称到根 clk 的映射，延迟原文不变。3245 条外部数据输入/1205 条输出单列排除，它们属于明确 BFM 边界，不能宣称物理 NoC 接口。拒绝任意延迟、忽略未分类路径或在原厂 SDF 原件上覆盖。工具核实际时钟网/驱动/频率，分类数量和 hash 必须闭环。
- TR02 P1：原 posedge 输入驱动及 APP 组合 ready 不适合 SDF。接受沿用 C40 独立字节/地址/UNKNOWN oracle，仅把 BFM 状态记账和输出驱动分离，输入在 negedge 驱动；APP 使用显式有界模型 FIFO，状态只在实际端口握手更新，协调 reset 清空，PHY fault 不清空。保留持有/反压和固定帧出口；同一 fixture 先 F_impl 后两角。
- TR03 P1：功能库或数据 PASS 不能证明时序。接受 simprims_ver 优先、完整标注日志、零未解释 warning/error/Timing violation；DCP/网表/原始及适配 SDF/hash/源码 tag 绑定。错误根实例及独立黄金参考负例必须失败，不能因 Q 无 X 而豁免。
- TR04 P1：A7048 有其他四个大展开任务。接受实测余量下先一项功能预检，再最多两个受限 PL 回放；每角 24 GiB 上限、保留至少 32 GiB host 余量，重核资源后启动。不终止其他任务。两角必须等到真实退出和 oracle/日志检查再写结果。

本批仅新增 UALink 专用切分适配/fixture/runner；不改 HIFM 原模块和通用时序方法，不重布线，不改生产 RTL/时序约束。正式标准 Core、真实 NoC/PCIe/DDRMC/MAC 事务、CDC/RDC、实板独立门禁。

出口顺序：局部 fixture/分类/负例必要验证→修改后审查→commit/push/核远端→注释候选 tag→干净 tag A7048 官方导出和实际 F_impl/fast-min/slow-max→若失败保留证据、修正后新批/tag重测→结果 fullreview/commit/push。


## 提交前修改后审查

9 项必要专项通过（原 C40 5 项、新分类/日志门禁/独立黄金负例及真实 HIFM 客户端相位 RTL 4 项）；官方现有 fast filter 原件的严格 64213/9039/3245/1205 分类及 18758 原语/9000 检查块门禁实际通过，未改延迟值。Tcl 完整性、仓库静态合同通过。新生成声明起初放在 always 后导致 Icarus elaboration 失败，已提前声明并复测。局部无 GSR 的 RTL harness 需保持 C33 原 rst 初始 0→1 事件；rst 初始 1 会在 Icarus 保留 CSR X 而超时，因此局部 harness 明确复用原 C33 复位事件，不外推到真实映射网表。实际候选映射 fixture 仍保持 C40 初始 rst=1 + GSR 等待，必须另跑 F_impl 后才运行时序。

源码范围仅本项目专用工具/测试。A7048 本批正式导出、F_impl 和两角、bad-root 尚未执行；下一步从已 push 候选 tag 运行，局部测试不替代它们。代码新审查确认 golden 负例仅改独立期望，RAW 常量适配仍只处理 C40 白名单 Z、不隐藏 X；未改生产 RTL/HIFM 或重布线。


## TR05 真实 F_impl 后的门禁修正

73fdb29 候选已 push/tag。实际 DCP 驱动唯一、APP 10 ns/波形0/5已核，fast/slow filter 导出成功。相位 fixture 在实际父级 functional 网表运行至 PASS（6116 字节+92 padding，49.726 us），但 runner 因漏列 C40 原有 RAMB `127` 警告而退出1。保留原日志/输入，不将该次 runner 宣称通过。

TR05 P2：按类型号豁免既漏项又过宽。接受改为读取 SHA 锁定的 C40 原始正例日志，仅 TB 顶层名映射后逐条精确比对已有 BRAM 警告；同号新文字/新层次均拒绝，SDF 与 timing violation 不豁免。必要专项加入同号文本变异拒绝。修正后9项通过；全回归172项（162 PASS/10 skip），后者运行在门禁修正前，涉及功能源码未改。新门禁重新检查已归档实际 F_impl 日志通过仅作为报告复核；正式运行从新候选 tag 重跑，不改旧结果或源树。
