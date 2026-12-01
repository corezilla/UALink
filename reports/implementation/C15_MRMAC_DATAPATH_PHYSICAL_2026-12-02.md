# C15 双向MRMAC用户口组合物理验证

2026-12-02。沿C11相同VP1502 OOC流程对C12组合测量；新增注册边界夹具`verification/physical/mrmac_datapath_probe.sv`及`scripts/ma_x3_mrmac_datapath_ooc.tcl`。不修改生产功能RTL。默认每方向16槽，app请求3.333333ns、独立MAC TX/RX各2.560ns；综合后施加时钟，保留XPM原约束，不增加blanket CDC例外。

夹具只保留并测量输入寄存到输出捕获之间的内部路径，不保持流协议，不能当实际顶层或功能适配器。C12功能使用原独立XPM回归；本次实施不重复冒充功能证明。外部IO/reset、真实MAC/GT及板级约束不签核，post-route SDF未运行。

真实工具完成：app实际3.333ns，MAC TX/RX各2.560ns；全局内部setup WNS **+0.342ns**、hold WHS **+0.030ns**，TNS/THS为0；工具报告no_clock=0、unconstrained_internal_endpoints=0。DUT资源为2073 LUT（含32 LUTRAM）、5236 FF、10 RAMB36+2 RAMB18（两方向payload共48 KiB），排除测量夹具；组合优化后的数字不能简单按历史单叶相加。

九条复位链共27个FF的ASYNC_REG、时钟域和布局位置已检查；四个FIFO reset的实际源单元均为相应写域同步链第3级，保留all_fanin返回的/C时序起点和对应cell名。CDC报告有8条Info、57条Warning：48条CDC-15实际端点在四个XPM FIFO的LUTRAM数据路径；9条CDC-26摘要虽写LUTRAM collision，实际端点全部为arst到九条复位链首级D/PRE。按端点及XPM约束检查，不根据摘要误分类，也不添加waiver或声称零警告。

DRC保留1条RTSTAT-10：测量输出虚拟端口无可布线负载。完整console还保留XPM未用端口、BRAM输出寄存未合并和RAMB36E5转换时WEBWE[8]未映射等工具提示；不改厂商原语或通过隐藏日志消除提示，也不以内部setup/hold通过替代post-route SDF或板级验证。没有观察到CDC Critical项。

原报告、下载/归档hash、同版RTL/脚本/夹具hash及远端DCP hash见[证据目录](mrmac_datapath_physical_2026-12-02/confirmation.json)。生产功能RTL与C12功能验证版相同；DCP保留a7048，不提交二进制。Fullreview见[记录](../../docs/reviews/mrmac-datapath-physical-20261202/REVIEW.md)。
