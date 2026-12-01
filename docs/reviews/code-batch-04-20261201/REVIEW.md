# C06字节规划 Fullreview

基线6f1ed96，输入指纹见input-manifest.json。单代理复核范围：对齐/加法溢出、全物理足迹、BE/data映射、整读返回、ready/valid/槽生命周期、参数与测试独立性。不是HIFM接口/可见性或实际原子验收。

## 发现、建议复核与修改清单（修正前）

CB4-01 / P2 / verification/tests/test_byte_plan.py：合法WORD_BYTES=1..64与软件非法参数均已覆盖，但RTL参数合法性断言缺直接负例。删除RTL断言后，非法WORD_BYTES=3可能继续模拟出不符合合同的规划。接受补充WORD_BYTES=3/TAG_COUNT=129的编译运行负例，要求模拟非零退出并报告非法参数；不声称它验证综合器如何拒绝非法构建。

未确认功能缺陷：逻辑范围以len-1作无符号剩余空间检查；对齐足迹涵盖首尾邻字节，父级须先授权；单字不跨4KiB；输出保持与片段计数正确；主机scatter保留BE空洞、gather整套字完备后才返回。零BE字仍可在计划中出现，必须由真实执行层按现有BE语义处理，不等于一次成功写。fragment消费不释放应用tag/DDR返回路由。没有新总线或RMW fallback。

修改清单：CB4-01→独立非法配置仿真测试→全套回归/全参数lint/生成物与静态检查→提交push核对。源码只需补测试，不为制造代码改动改变已正确的规划行为。实际WORD_BYTES/端口/完成/保护仍OI-04/05，超出包络不得静默假定64B。

## 修改后复核

CB4-01已补齐：WORD_BYTES=3/TAG_COUNT=129编译后由仿真断言非零退出，不能继续发布计划。最终52项unittest全部通过、0 skip；32512个软件内存案例、48920个RTL合法规划事务及负例通过。七种WORD_BYTES的Verilator --Wall lint无警告，生成器--check/静态合同/git diff --check通过；未确认新的功能缺陷。原生图册14的字节归一化分支仍适用，没有新增架构/流程图；生产时钟、RAM/FF映射、STA、集成CDC和板卡均待验证。
