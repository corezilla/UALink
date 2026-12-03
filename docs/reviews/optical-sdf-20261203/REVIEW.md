# C41 带SDF回放 fullreview（输入及执行前发现）

输入main f6edc110ac3c2ee32875a128b6161046a2964afa已push核远端。DCP 8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8，C39方法tag/C37综合输入tag；C40父级网表及两角SDF来自同一DCP。功能RTL、HIFM及物理布局冻结，顺序自审。

ST01 P1：当前-cell SDF含内部INTERCONNECT，但未观察到跨边界clk驱动至时钟脚的连线。不能把没有真实clock skew的理想时钟回放计为完整定向时序验证。接受先核官方write_sdf的-cell/-filter_cell行为和真实外部源，合法范围内保留实际clock/data线延迟，不生成任意延迟或关闭检查。
ST02 P1：原F_impl BFM在posedge更新输入及组合ready，不可直接用于SDF。接受在非采样相位驱动AXI/APP，端口握手独立记账，沿用原字节/padding/UNKNOWN oracle；同一新fixture先功能再两角，排除项预先冻结。
ST03 P1：FDRE等原厂模型specify由XIL_TIMING控制。接受核实际库/编译命令与SDF命中，禁止nospecify/notimingchecks/sdfnoerror/sdfnowarn/nosdfinterconnectdelays等掩盖参数。
ST04 P1：SDF存在和仿真PASS不足。接受精确DCP/网表/fast-min/slow-max hash、实例/IOPATH/INTERCONNECT/TIMINGCHECK覆盖；缺失/错绑定负例应失败，黄金参考仍需独立。代码验证后先commit/push/远端注释tag，再从干净tag运行正式结果。

清单：真实导出/时钟与库审查→复核可行建议→端口相位改造/覆盖门禁→必要工具与负例→候选tag→真实F/T两角→修改后审查、报告、commit/push核远端。NoC/CPM/DDRMC/原生MAC、CDC/RDC/实物及标准Core不由PL子树回放关闭。


## C41 本批结束边界

标准 AM 补充证据已先独立提交/push 9a5ede4743b793e35e4514e1d7abc800187dad2d，核远端一致后再归档本批。C41 只完成 ST01 的官方导出审查及状态文档修正；ST02–04 为后续执行清单，未实施或宣称关闭。

实际 write_sdf 的 -cell、-cell/-filter_cell、-filter_cell 三种输出审查：前两者均有 65418 条内部连线而没有外部 APP 时钟连线；单独 filter 可见 9039 条真实时钟连线，但保留全设计绝对路径及其他跨边界数据连线，不能直接绑定 C40 相对路径网表。仅合并选项不足以修正。

建议复核：拒绝直接把原 SDF + 理想时钟当作时序通过；接受先保留原始真实延迟及来源，再做显式 PL 边界适配，适配必须核对源/目的、覆盖与未支持项，不引入任意 clock delay 或关闭时序检查。暂不修改 HIFM 通用方法或功能模块。

修改后验证：A7048 官方探测 exit 0，两种新增文件只读 inventory 通过；与 C40 cell 输出行集合比较一致（忽略日期，不等同语义等价证明）。首次 inventory 用文本顺序比较失败，因为 Vivado 改变 CELL 排序；修改为行集合观察值，明确只用于清点、不充当等价/验收门禁。无生产 RTL/约束/布局变化，无新仿真通过结论。ST02–04、完整两角、CDC/RDC 与实板未运行；旧 C39/C40 正确结论保留。
