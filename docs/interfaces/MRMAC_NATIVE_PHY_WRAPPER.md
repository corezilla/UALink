# 100G MRMAC/GTM原生用户口wrapper

C26，2026-12-02。由`prepare_mrmac_phy.py`从本次Vivado2025.2实际生成的`mrmac_100g_gtm_exdes.sv`派生`ualink_mrmac_phy.sv`，保存原始文件和前后SHA；生成源留构建目录，仓库保留生成程序。必须先核对MRMAC3.2、GTM、156.25MHz参考配置、100GE CAUI-4 **Narrow**、Independent384b Non-Segmented。实际板卡GT9/ref18放置、参考频率实测和时序不由本模块生成自动证明。

真实MAC/GTM及其clock/reset wiring保持原供体实现，只移除四个例程traffic generator与示例stream mux。生产wrapper无`force`、无另一套CIPS、无仿真数据源或固定ready。移除供体的全局warning降级属性。Native MAC TX的低6×64bit/6×11bit分别接384b数据与66b keep/user，未用上部通道固定0；原生ready直接返回。RX六段以lane0为低位拼接，valid/last直接取MAC；不得加可暂停RX假设。

|端口|合同|
|---|---|
|port_tx_data/user/valid/last/ready|真实384b Non-Segmented MAC输入；完整帧连续性、最小帧及keep按C12冻结profile；必须由整帧buffer供给|
|port_rx_data/user/valid/last|不可暂停真实MAC输出，交给C12的注册入口/整帧接收buffer；非法帧和满丢弃按原合同|
|port_tx_clk/rx_clk|供体实际IP生成时钟，不假定固定频率或与HIFM业务钟等频|
|port_core_tx_reset/core_rx_reset|供体实际GT/Core复位的OR归并；与AXI用户复位分别暴露，初始化须等待两者都就绪|
|port_tx_resetn/rx_resetn|供体实际native用户复位，只是当前本地域状态，不代表系统资源已清理|
|port_bad_fcs/rx_aligned/rx_status/rx_overflow/tx_underflow|连接真实MAC统计/状态端口；保留原生域，系统读取前做对应CDC/快照|
|原MAC和GT AXI-Lite、控制及串行端口|原供体签名保留；AXI-Lite无WSTRB的IP必须由上层拒绝部分写/非对齐写；不能盲丢WSTRB。100G其余端口未开放，legacy多速率/触发控制由构建接静态配置，不对外开放动态切换|

初始100G配置通过真实MAC MODE/TX/RX寄存器写入/回读；例程按厂家建议向FEC配置寄存器写0，本批已读回FEC=0，系统管理集成须执行相同检查，不能用软件布尔量代替PHY状态；后续完整顶层将其接入既有HIFM管理端口。LPMODE/RST板级默认按余工原文为0/1，不把RST=1擅自解释为高有效复位或主动发脉冲。

C12的共享reset由系统owner协调，不能把`!port_tx_resetn || !port_rx_resetn`直接作为生产buffer reset来清占用。运行中PHY异常须禁止新业务、保留已offer/未知引用并上报，再由owner隔离/回收；此控制仍属于后续系统绑定。本批测试共享reset只作初始/测试模型控制。

联仿通过新增的显式端口连接C12及独立字节oracle，不覆盖MAC数据/ready/status。AMD GTM仿真使用其原例程的16条integer串行模型loopback `force`，必须保留且逐条白名单；它们是串行TX→RX模型桥，不是MAC用户口替代。生产wrapper内没有这些测试语句。fast模式只缩短官方模型训练间隔，不能当full间隔、板卡/标准UALink互通通过。

本模块不封装Ethernet帧、不生成标准UALink wire码流；只提供真实100G物理收发边界。完整HIFM/DDR/Core承载仍按系统合同集成、综合、布局布线和STA后验收。
