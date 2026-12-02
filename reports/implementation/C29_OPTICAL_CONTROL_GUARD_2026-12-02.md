# C29 光口管理前置接口与时钟核查

基线222a282af65a0077561a86a1c1e8167799581be3，已push/核对后开始本批。属于第二阶段的前置交付，实际MRMAC/GTM平台、GPIO、NoC窗口与完整物理连接在后续批次继续；未宣布第二阶段完成。

新增[整字AXI-Lite桥](../../rtl/platform/ualink_axil_fullword.sv)，原生MRMAC/GT端口没有WSTRB，桥复用真实HIFM axil_register后执行字对齐/全字准入：零WSTRB无副作用、部分写SLVERR、未对齐DECERR。合法AW/W独立保持，R/B响应保持至握手。每方向单在途，默认65536管理周期进展限额，超时向上游返回SLVERR并sticky quarantine；原生未握手offer继续保留，迟到响应只排空native_pending，不能清fault、自动重开或证明写未生效。上层仍须保留owner/unknown，不提供软件abort清原生VALID。

真实XPM/HIFM寄存级测试覆盖16bit MAC/18bit GT地址、15种零/部分mask、3种未对齐低位、AW/W顺序交错、双向背压、写阻塞时独立读、正常4写4读。超时参数128及默认65536均测试；写方向先接管AW再阻塞W、读方向AR长期阻塞，向上游返回错误后仍保持原生VALID/数据，迟到写/读最终只排空引用。6类变异包括丢WSTRB语义、放过未对齐、错误AW/W保持、超时撤回W以及迟到响应错误清fault，均被抓获。测试外设是AXI-Lite fixture，不是行为MAC/GT。

核查C26/C27遗留Clocking Wizard警告：实际XCI BANDWIDTH=LOW、真实MMCME5.v BANDWIDTH_REG是72bit字符串，而warning条件与数值枚举BANDWIDTH_LOW=1比较；fraction计算随后实际选择数值LOW。最小真实Clocking Wizard/Unisim复现确认该条件误触发，连续100个输出周期均2560ps。未修改模型、未force时钟/状态、未把合法LOW改成其它配置，原始warning保留。[官方AM003说明](https://docs.amd.com/r/en-US/am003-versal-clocking-resources/Using-Fractional-Divide)描述Versal fractional及Wizard自动配置；不是UltraScale CLKOUT0 fractional机制。

fullreview见[OC01..OC06](../../docs/reviews/optical-control-20261202/REVIEW.md)，接口/引用和后续完整绑定合同见[OPTICAL_CONTROL_BINDING](../../docs/interfaces/OPTICAL_CONTROL_BINDING.md)。源码/真实仿真/物理范围和hash见[confirmation](optical_control_2026-12-02/confirmation.json)。局部guard内部STA、真实时钟最小测量与后续整系统时钟/GT placement/CDC/RDC/板级通过分开。

最终guard局部物理（两实例16/18bit、默认65536周期、名义100MHz注册边界）：setup +8.045ns、hold +0.053ns，合计370 LUT/750 FF、无BRAM。保留1项RTSTAT-10 OOC边界warning，无waiver。不是原生MAC/GTM路径或板级时序。128项本地回归通过、8项Vivado相关skip，新增2项在A7048已执行；未改动的旧模块沿用冻结证据，不把skip算作仿真。
