# C45 新物理映射两角回放 fullreview

冻结main 9b6a05b58262ad390e9d5e1d1a0522a61fc266f7；C44方法tag b09557b，实际完整DCP ae8b019fec98c51568687f6259e88499f6bb8f98531a4d06130d2c79751e6668，setup +0.003/hold +0.010，六R GND/4468固定capture/板脚时钟/源等价检查通过。旧C43时序FAIL保持，不沿用其DCP结论。

RP01 P1：现有runner/切分计数仍固定C39旧产物。接受更新现有同一工具的精确物理profile，不新增替代测试路径。原同DCP只读producer导出新功能/时序网表，来源脚本SHA7287fd94...697cc8f不改；附加官方filter导出和六R GND核查只读原件。预先清点：FF/RAM/9039时钟脚/9000timingcheck实例和外部3245输入/1205输出不变；新增9个LUT2、1个LUT4、6个GND符合reset→D重映射。SDF原语18768、内部连线64229、IOPATH60913（增加22条等于新增LUT输入），仅更新这些确切库存及新网表/DCP SHA，拒绝把strict改为宽松模式。

RP02 P1：新布线必须真实回放。接受沿用同一C43非采样相位BFM、独立6116字节+92padding oracle、真实HIFM客户端/UNKNOWN/反压；fixture不改，先新网表F_impl正负例，再fast/min和slow/max并行，24GiB/4核/无swap，重新核实实际资源。simprims_ver优先、transport/pulse参数和所有时序/BRAM检查保留；任何width/setup/hold新违规都FAIL。错根负例复用C43完整同层次/工具诊断及最新严格核验，单列未在新DCP上重复展开，不能冒称新的运行。

清单：更新固定profile→实际原件严格分类/专项/静态和来源检查→修改后review/commit/push/注释tag→干净tag重新官方filter导出→同fixture新F_impl正负例→两角实际结果和指纹→最终fullreview/commit/push。原生产RTL/HIFM/时钟约束不改。外部NoC/PCIe/DDRMC/native MAC事务、CDC/RDC、112既有未约束端点、板卡和正式Core仍未关闭。


## 提交前修改后验证

只更新同一现有工具的精确DCP/两份网表SHA、内部连线64229、原语18768、IOPATH60913；clock9039、外部3245/1205、TC9000不变。两角实际原始filter在新profile strict=True下均通过。10项fixture及2项HIFM方法专项通过，静态合同通过。git冻结C43 r2与本版生成fixture比较，仅PASS文字从real_C39改为actual_routed，BFM/相位/黄金源/计数/UNKNOWN全部逐字不变。未新增宽松选项或替代通路。

新功能/两角尚未执行，不由上述静态清点宣称通过。官方原件留A7048，producer wrapper/原始scope与hash已归档。DRC/BRAM原始warning仍逐条按旧冻结日志核对，新warning和timing violation均拒绝。


## 执行后 fullreview

2c432aa已push/注释tag核远端，从干净tag运行。新F_impl正例及独立黄金参考负例通过；fast/min、slow/max真实运行至50.676us，两角6116字节及92 padding检查通过，timing violation为0，进程exit0/无OOM。C43的161/77条width违规消失；未关闭模型/脉宽/notifier或改SDF。旧失败不删除。

文件级独立清点确认原始与适配SDF的18768个原语延迟/检查块逐块相同、73268条选定内部/时钟连线逐条相同、9000个TC实例均有真实clock线，clock9039；raw/适配SHA与实际runner输入一致。此为文件保存与匹配证明，不冒称工具逐项实际标注命中统计；工具两角均标注成功、没有未匹配项。C42已验证的厂商库/源8份指纹重核一致；139项环境/BRAM warning逐条对照原C40，未知warning/Timing violation仍拒绝。

全仓175项（165 PASS/10 skip），12项专项通过。四个原始result所列全部原件在A7048再次核SHA；本地下载子集核SHA和fixture重新派生一致，三个正例fixture逐字一致。错根负例明确复用C43实际日志/最新严格核验，未冒称本版新运行。物理方法b095/执行2c432aa/后续报告提交分开，硬件源等价与旧BUILD_ID不混成当前main身份。

未运行/未关闭：C27共享原生时钟跨域切分、独立控制预取、真实NoC/PCIe/DDRMC/native MAC事务、CDC/RDC与112项既有未约束内部端点、实板及标准Core；报告限定本次合法DMA父级PL。修改后结论与原始日志、指纹、既有方法引用一致，未引入额外生产逻辑或约束变化。
