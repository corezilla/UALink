# 工程脚本

存放可复现的检查、仿真、综合、实现及报告生成入口。

`python3 scripts/check_design_contracts.py`：只依赖Python 3.9+标准库的编码准入静态/规格向量检查。结果输出JSON；不执行RTL/板卡，也不替代STD完整schema或OmniGraffle本机字体测量。HIFM/STD仓库外部链接单列为未验证依赖。

`python3 scripts/generate_shell_abi.py`：从唯一v0.4 JSON生成Python/C/SV常量；`--check`只检查漂移，不写文件。生成字段布局不等于标准协议编码。
