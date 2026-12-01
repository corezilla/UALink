# 工程脚本

存放可复现的检查、仿真、综合、实现及报告生成入口。

`python3 scripts/check_design_contracts.py`：只依赖Python 3.9+标准库的编码准入静态/规格向量检查。结果输出JSON；不执行RTL/板卡，也不替代STD完整schema或OmniGraffle本机字体测量。HIFM/STD仓库外部链接单列为未验证依赖。

`python3 scripts/generate_shell_abi.py`：从唯一v0.4 JSON生成Python/C/SV常量；`--check`只检查漂移，不写文件。生成字段布局不等于标准协议编码。

`ma_x3_mrmac_example.tcl`：Vivado batch生成精确VP1502的100G MRMAC+GT完整AMD示例，参数为不存在的输出目录；不提供真实板级pin绑定。`ma_x3_mrmac_example_sim.tcl`：对该示例运行独立环回（默认full为3 ms；显式fast为官方SIM_SPEED_UP的1 ms模拟上限），验证非零收发统计及厂商完成标记，不访问硬件。实测和边界见[报告](../reports/ma_x3/MRMAC_100G_EXAMPLE_2026-12-01.md)。
