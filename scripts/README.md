# 工程脚本

存放可复现的检查、仿真、综合、实现及报告生成入口。

`python3 scripts/check_design_contracts.py`：只依赖Python 3.9+标准库的编码准入静态/规格向量检查。结果输出JSON；不执行RTL/板卡，也不替代STD完整schema或OmniGraffle本机字体测量。HIFM/STD仓库外部链接单列为未验证依赖。

`python3 scripts/generate_shell_abi.py`：从唯一v0.4 JSON生成Python/C/SV常量；`--check`只检查漂移，不写文件。生成字段布局不等于标准协议编码。

`ma_x3_mrmac_example.tcl`：Vivado batch生成精确VP1502的100G MRMAC+GT完整AMD示例，参数为不存在的输出目录；不提供真实板级pin绑定。`ma_x3_mrmac_example_sim.tcl`：对该示例运行独立环回（默认full为3 ms；显式fast为官方SIM_SPEED_UP的1 ms模拟上限），验证非零收发统计及厂商完成标记，不访问硬件。实测和边界见[报告](../reports/ma_x3/MRMAC_100G_EXAMPLE_2026-12-01.md)。

`ma_x3_frame_cdc_sim.sh`：新目录中运行真实XPM的C11八配置回归，需加载Vivado2025.2。脚本检查全部PASS及错误，不用退出0替代成功。`python3 -m unittest verification.tests.test_frame_cdc_rtl -v`仅在真实工具可用时执行，否则明确SKIP。

`ma_x3_frame_cdc_ooc.tcl <fresh-output-directory> rx|tx`：通过Vivado batch执行16槽、384bit测量夹具的综合/布局布线与内部setup/hold、CDC报告，两个方向交换390.625/300MHz请求时钟；外部IO和实际板卡不在签核范围。

`ma_x3_frame_cdc_audit.tcl <routed-dcp> <fresh-report-directory>`：只读布局后检查点，核对四条XPM复位链的3级ASYNC_REG、时钟及FIFO reset第3级来源；不替代整系统CDC/RDC签核。

`ma_x3_mrmac_datapath_sim.sh`：新目录中验证C12双向用户口，使用真实XPM、2/4/8/16槽，需Vivado2025.2；仅用户口激励，不是MAC/GT行为仿真。可选unittest入口为`verification.tests.test_mrmac_datapath_rtl`。

`ma_x3_mrmac_datapath_ooc.tcl <fresh-output-directory>`：C15双向16槽三时钟注册边界小样；输出资源、setup/hold、CDC/DRC和复位拓扑报告。不是MAC/GT或板级签核。

`ma_x3_native_mrmac_sim.tcl <fresh-output-directory> [full|fast]`：复用完整AMD MRMAC+GTM示例，接C12及独立字节oracle，默认full；fast须显式指定。`prepare_native_gt_cosim.py`只变换本次新生成的TB等待/配置回读/结束位置，保存前后hash，不修改已有示例或厂商模型。

`ma_x3_upli_credit_ooc.tcl <fresh-output-directory>`：C20默认五bank、MAX255、Init2的250MHz注册边界VP1502小样，执行综合/布局布线并检查内部setup/hold。外部IO、连接/多通道仲裁、控制RAS及整板未签核，无全局false_path。

`ma_x3_upli_connect_ooc.tcl <fresh-output-directory>`：C21 Originator注册边界、250MHz单域VP1502综合/place/route与内部setup/hold，不是板级/外部IO签核。

`ma_x3_upli_write_ooc.tcl <fresh-output-directory>`：C22默认128bit旁带、4×586bit、MAX255，实际C20+C21+C22组合；注册全部接口（包括两ready）、显式BUFG、250MHz VP1502物理小样。检查实际RAM映射与内部setup/hold，非板级签核。

`ma_x3_hifm_prefetch_ooc.tcl <HIFM-root> <fresh-output-directory>`：真实HIFM读DMA与C25预取适配的250MHz注册边界物理检查；不是完整NoC/DDR/板卡签核，实际顶层须消费自身generated clock重新验证。

`prepare_mrmac_phy.py <generated-exdes.sv> <fresh-output>`：从本次真实AMD供体生成可实例化的`ualink_mrmac_phy`，移除例程traffic/mux，显式导出384b native用户口、时钟与分开的用户/Core复位；保留原源/hash。`ma_x3_mrmac_phy_cosim.tcl <Narrow-example.xpr> <fresh-output> [full|fast]`：真实native端口接C12/字节oracle，无用户口force；只保留AMD GTM整数串行loopback桥。实现与范围见[C26](../reports/implementation/C26_MRMAC_NATIVE_PHY_2026-12-02.md)。

`ma_x3_hifm_control_bd.tcl <HIFM-root> <fresh-output>`：直接消费HIFM 0.1.4 clock/CIPS/NoC/DDR helpers，新增C28诊断控制端点及真实读DMA；不实例化旧业务。显式扩大BAR2、分配诊断窗口，保留原窗口/未来job与光口控制地址，增加NoC原生管理时钟读入口。实际validate/generate结果与完整实现分开，无光口或标准Core通过声明。

`ma_x3_hifm_control_ooc.tcl <HIFM-root> <fresh-output>`：真实HIFM AXI-Lite/DMA+C25+C28+XPM reset，100MHz名义注册边界的内部setup/hold检查。既有实际管理频率由BD生成的IP传播，不能以OOC primary clock代替完整系统generated clock。

`ma_x3_axil_fullword_ooc.tcl <HIFM-root> <fresh-output>`：16/18bit整字桥、默认65536周期timeout、HIFM注册级与真实XPM复位的100MHz注册边界物理检查；不含MAC/GTM或板卡路径。

`ma_x3_axis_clock_check.tcl <actual-axis-clock.xci> <fresh-output>`：复制本次真实Clocking Wizard，实测100个输出周期并检查当前Unisim fractional warning的字符串/枚举条件，不改IP配置、模型或force时钟。仅该工具版本的最小核查，不代替完整clock DRC。
