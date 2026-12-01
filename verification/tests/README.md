# 测试用例

按需求标识关联功能、边界、异常及回归用例。

首批新增：test_shell_abi.py/test_shell_arithmetic.py为主机叶子；test_resource_ledger.py用Icarus执行真实C03 RTL及生成SV常量包。运行 `python3 -m unittest discover -s verification/tests -v`；缺工具会明确SKIP，不能计为RTL通过。
