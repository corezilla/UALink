# C38 完整活动工程运行 / 后仿准备 fullreview

冻结UALink远端注释tag ualink-optical-full-c37-20261202，commit58901b2cda245c3c5d30a22cdfa771f6816844da；HIFM 0.1.4 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4，51输入hash在A7048核对一致。全部原功能RTL/IP/约束未改，fresh /home/a7048/ualink-c37-20261202-r1/build。输入/结果归属于候选tag，不随后续报告提交挪动。

FR01 运行环境：A7048原无git，源码编译尝试因缺zlib开发头失败；改为apt-get download取得Ubuntu签名仓库现有git包，仅在run目录dpkg-deb解包，不安装/修改系统。其git2.43.0从bundle检出注释tag，干净HEAD/51输入通过。环境失败不算Vivado失败，源代码未为此降级门禁。

FR02 P1后仿激励：C35 TB依赖DMA.engine状态和EXDES内部会话/复位计数，综合优化后这些层级不保证存在。接受：未来后仿改用合法外部CSR/APP/AXI观察与独立事务账本；不force内部、不用DONT_TOUCH保层级。不将原RTL TB直接重放宣称后仿。先合法导出当前routed PL分区，再按真实端口签名移植激励；未导出前保持NOT_RUN。

FR03 P1时序修复：首轮完整route只建立实际census。接受read-only hold审计限定CPM、原control prefetch和新增DMA prefetch RAMD32→FDRE/D且同slice；其他类型逐项保留拒绝清单，不能自动扩白名单。实际端点/组数/剩余setup预算未产生前，不搬用C30或C33 LOC和配额，不修改时钟/uncertainty/约束豁免。

FR04 P1证据分层：完整CPM/NoC/DDR/MAC/GTM工程物理报告、真实MAC/GTM+明确DDR模型联仿、限定PL SDF与实板分开。官方工具help确认write_verilog/write_sdf支持-cell、write_sdf支持fast/slow；这只证明命令接口，不证明Versal硬核或某分区可成功导出/仿真。

执行清单：保持原始构建/环境日志→完整DCP/报告审查→必要实际census/修复（有新发现先复核建议）→合法PL导出/双角准备→保存适用范围/未运行项→必要验证→提交push核远端。正式2.0 DL/PL、真实光模块/实物/全局owner不是本批可伪造的输入。

FR05 P1后仿BFM相位：C33 TB在posedge以NBA更新DDR响应/周期计数，ready又组合依赖该计数；带真实clock/data延迟时，可能在器件采样前改变本周期输入。接受：后仿输入统一在安全非采样沿驱动、按稳定端口握手记账，遵守导出clock插入延迟/period；不靠统一#1ps或关闭notifier掩盖竞争。原C33 TB保留其RTL范围，不静默改变已冻结历史证据。当前仍是准备发现，待合法分区导出后实现并验证。

FR06 综合网表已产生：新增read-only PL导出探针，明确接受外部给定DCP hash，固定真实 optical_dma/inst 子树，核无blackbox/硬核混入、保存实际端口/原语。先在完整综合网表上试功能导出，只关闭工具可导出性，不算功能后仿或时序后仿；route模式必须实际fully-routed，导出同源网表及fast/slow SDF但仍需后续标注/用例验证。接受此限定探针，原DCP不写回、不改变生产RTL或物理布局。

FR07 综合观察：新增TX prefetch与RX scratch出现Synth8-7052“未合入可选BRAM输出寄存器”提示。保留原信息；先消费实际STA预算，不因通用提示盲加pipeline或改原HIFM writer接口。若最终RAM路径失败，再以实际路径提出修复和valid/data延迟核对。

FR08 初始route已完成：106982/106982可布线nets、0 routing errors；setup +0.006ns / hold -0.065ns、4469 failing hold endpoints，未通过STA。112常量时钟端点与C30原始详细清单逐一相同，不是新增未约束组；仍不自动豁免原辅助引脚。初始DCP SHA a8f2f088a42c3f0101b7650b8305d30c073633fc44db0b699b6b4a66cc778d3c。

FR09 覆盖待补：继承set_bus_skew后必须消费report_bus_skew；本首轮runner未输出该报告，不得据此宣称全时序签核。接受最终修复版只读物理审计补齐bus-skew、实际捕获位置及原有26光口pins/IP位置，保留CDC/RDC未关闭项；不新加例外。

FR10 P1 已证实新展开组：初始严格census共4469失败；3602=CPM2320+control577/64+DMA577/64（262 groups），拒绝867=原HIFM axis_fifo在C27的TX/RX队列输出pipeline各433位RAMD32→FDRE/D同slice，共866，以及1条SRL16E→FDRE/D。活动APP才展开队列全位宽，不能援引C30 quiescent的2961 capture或C33独立夹具关闭。推荐接受：仅扩只读分类到真实两个队列，然后冻结新census（不得凭估计填groups），后续调用HIFM原pair算法时白名单包括这866位，SRL按原static-shift工具；原HIFM FIFO/RTL与时钟/uncertainty均不改。验收为实际新census4468 eligible/1 reject、精确各组与source/hash冻结，修复后实际setup/hold和capture保持及bus-skew另验。先分类取证，不把此轮timing FAIL写成通过。

## 本批审计代码修改后复核

R2真实执行通过：4468 eligible、324 groups、1 SRL reject，精确类别及0.836/0.990ns预算冻结；修复了R1分类未覆盖活动队列的范围缺口。两份当前只读脚本hash与A7048实际执行相同。实际Vivado工具完成synth/route两种PL导出；错误DCP SHA、非法stage、覆盖已有输出三条负例PASS。未改功能RTL/IP/原HIFM/约束，C38交付的是失败基线/分类与后仿准备，产品hold缺陷由下一批冻结方法修复，绝不将本次STA记PASS。静态合同/17原图hash核对；顺序自审，不声称peer review。
