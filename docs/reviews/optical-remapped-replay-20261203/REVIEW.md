# C45 新物理映射两角回放 fullreview

冻结main 9b6a05b58262ad390e9d5e1d1a0522a61fc266f7；C44方法tag b09557b，实际完整DCP ae8b019fec98c51568687f6259e88499f6bb8f98531a4d06130d2c79751e6668，setup +0.003/hold +0.010，六R GND/4468固定capture/板脚时钟/源等价检查通过。旧C43时序FAIL保持，不沿用其DCP结论。

RP01 P1：现有runner/切分计数仍固定C39旧产物。接受更新现有同一工具的精确物理profile，不新增替代测试路径。原同DCP只读producer导出新功能/时序网表，来源脚本SHA7287fd94...697cc8f不改；附加官方filter导出和六R GND核查只读原件。预先清点：FF/RAM/9039时钟脚/9000timingcheck实例和外部3245输入/1205输出不变；新增9个LUT2、1个LUT4、6个GND符合reset→D重映射。SDF原语18768、内部连线64229、IOPATH60913（增加22条等于新增LUT输入），仅更新这些确切库存及新网表/DCP SHA，拒绝把strict改为宽松模式。

RP02 P1：新布线必须真实回放。接受沿用同一C43非采样相位BFM、独立6116字节+92padding oracle、真实HIFM客户端/UNKNOWN/反压；fixture不改，先新网表F_impl正负例，再fast/min和slow/max并行，24GiB/4核/无swap，重新核实实际资源。simprims_ver优先、transport/pulse参数和所有时序/BRAM检查保留；任何width/setup/hold新违规都FAIL。错根负例复用C43完整同层次/工具诊断及最新严格核验，单列未在新DCP上重复展开，不能冒称新的运行。

清单：更新固定profile→实际原件严格分类/专项/静态和来源检查→修改后review/commit/push/注释tag→干净tag重新官方filter导出→同fixture新F_impl正负例→两角实际结果和指纹→最终fullreview/commit/push。原生产RTL/HIFM/时钟约束不改。外部NoC/PCIe/DDRMC/native MAC事务、CDC/RDC、112既有未约束端点、板卡和正式Core仍未关闭。


## 提交前修改后验证

只更新同一现有工具的精确DCP/两份网表SHA、内部连线64229、原语18768、IOPATH60913；clock9039、外部3245/1205、TC9000不变。两角实际原始filter在新profile strict=True下均通过。10项fixture及2项HIFM方法专项通过，静态合同通过。git冻结C43 r2与本版生成fixture比较，仅PASS文字从real_C39改为actual_routed，BFM/相位/黄金源/计数/UNKNOWN全部逐字不变。未新增宽松选项或替代通路。

新功能/两角尚未执行，不由上述静态清点宣称通过。官方原件留A7048，producer wrapper/原始scope与hash已归档。DRC/BRAM原始warning仍逐条按旧冻结日志核对，新warning和timing violation均拒绝。
