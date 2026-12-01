# 测试用例

按需求标识关联功能、边界、异常及回归用例。

首批新增：test_shell_abi.py/test_shell_arithmetic.py为主机叶子；test_resource_ledger.py用Icarus执行真实C03 RTL及生成SV常量包。运行 `python3 -m unittest discover -s verification/tests -v`；缺工具会明确SKIP，不能计为RTL通过。

C04：test_app_staging.py实际编译执行请求收集/响应保持RTL，覆盖1..256B和TAG_COUNT=1/128及错误/背压。单槽通过不代表全局tag路由/多槽/UPLI通过。

C05：test_read_checker.py编译执行单事务READ校验RTL，两种tag参数、尾字节/首错窗口/错误/背压；不覆盖多tag/ADD64/job控制。

C06：test_byte_plan.py包含独立字节内存模型、7种native粒度及tag参数RTL规划仿真、非法配置拒绝；不验证真实HIFM口或内存完成。
