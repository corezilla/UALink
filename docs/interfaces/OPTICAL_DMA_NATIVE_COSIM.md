# C35 原生MAC/GTM与DDR引擎组合联仿

基线C34 bd6bd17970f925c251fbd605b6cc7df385c7fe8f已push核远端。组合冻结的C30实际MRMAC/GTM/C27与C34纯Verilog/XPM wrapper及C33 TX/RX；功能RTL不改。真实HIFM register/read-DMA/writer/fence不替换，DDR响应使用明确的独立AXI/memory模型，不宣称NoC/DDRMC事务或板卡验证。

只有厂家示例的16条integer serial bridge force用于GTM模型串行连接；不能force MAC数据/ready/状态、完成或计数。管理通过真实AXI-Lite/原生APB读写，按C30真实POR/GT done/MAC配置/对齐/START顺序启动，保留full与显式SIM_SPEED_UP fast模式，分别标记。

固定工程以太帧60/1514B，包含测试MAC头与不解释的测试payload，不是UALink标准codec。TX源由地址确定的独立模型提供；在APP TX、真实MAC输出到APP RX及DDR逻辑字节/64B padding三个位置核对已知源内容。MAC实际好帧/总帧和C27 warmup resync/发布计数独立对照。

先RX arm，再发送warmup/实际帧；随后受控测试RX写者被AW/W反压时TX可提交另一帧，C27必须保持下一帧，先前RX scratch不能被覆盖，解除反压及fence后逐个回收。此处只产生有界少量帧，不作为持续100G能力。最后用真实MAC soft-reset触发PHY loss，检查C31/C32 UNKNOWN、C27未发布部分帧、held offer以及消费后仍不可重新准入，不能局部reset/自动重放。

本批出口为真实原生IP组合仿真、独立字节/计数/错误检查、变异/静态与必要回归、来源/hash与fullreview记录；整机NoC活动事务、host设备、CDC/RDC/STA/SDF和正式Core仍独立门禁。

2026-12-03 补充：原 full（无 SIM_SPEED_UP）任务已完成并通过，4 个 native good 帧、1634 字节独立检查；[结果及边界](../../reports/implementation/C35_FULL_AM_FOLLOWUP_2026-12-03.md)。这项行为级结果不关闭 SDF 或整机硬核事务门禁。
