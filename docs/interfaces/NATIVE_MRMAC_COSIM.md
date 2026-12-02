# C16 原生MRMAC/GTM与C12联仿边界

2026-12-02。正式入口复用Vivado2025.2生成的完整AMD MRMAC3.2+gtwiz_versal示例，配置为GTM NRZ、100GE CAUI-4 Wide、Independent384 Non-Segmented。真实四lane串行环回沿用原示例；新增C12双向buffer/真实XPM与独立字节oracle替换测试数据源，保留厂商MAC/PCS/GT模型、时钟、复位、AXI-Lite初始化与序列化路径。不是实板光口或模拟光信道。

`ma_x3_native_mrmac_sim.tcl <新目录> [full|fast]`默认full，明确清除继承的SIM_SPEED_UP；fast须显式指定。只在仿真改变AM间隔，不能用于硬件，依据[AMD PG314 Simulation Speed Up](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Simulation-Speed-Up)。模板生成继续复用ma_x3_mrmac_example.tcl，不建立第二套IP配置权威。使用8线程xelab，保留正式许可、实际配置和变换前后TB hash。

生成例程保留版权及原模型不改；只在本轮新目录中把固定对齐等待改为等待真实RX aligned/status、增加MODE/TX/RX配置回读，并把最终统计/结束交给C16顶层。C12输出在仿真顶层接管原示例的MAC用户输入；仅force测试数据源所驱动的TX输入，不force MAC/GT输出、RX、对齐、FCS状态或计数。读回/AXI错误、缺对齐/结束标记、零/错误计数必须失败。

独立向量包含完整L2头和帧id/位置模式：60..107B覆盖48种末拍、1514B最大帧、显式配置TX CONFIG1[22:21]=2后受控TX ERR触发坏FCS（翻转末字节）及后续好帧。首个60B warmup使C12 RX重同步。预期52个发送帧、50个交付好帧、5629个独立比对字节、1个坏帧隔离及1个warmup；真实MAC统计预期TX/RX total=52、good=51，并要求非零CRC错误样本。CRC脉冲在s_axi_aclk管理域采样，样本次数不等同精确坏包数。

对齐和bad_fcs读取真实IP实例端口，不能使用示例exdes中仅声明未连接的同名线。错误注入及状态域依据[PG314 abort](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Aborting-a-Transmission)及[status](https://docs.amd.com/r/en-US/pg314-versal-mrmac/MRMAC-Status-Ports)；bad_fcs不包含全位翻转的stomped FCS。

早期单独MAC/PCS并行环回在CSR APB入口未通过，未证明其不可行，且不作为备用成功路径；代码/日志只保留于review文本。正式GT联仿状态见C16报告。TB时钟/强制测试数据/等待与注入均为夹具，不作为HIFM生产控制器或板级约束。生产RTL与C12/C15相同；真实MAC管理接入、GT/pin/refclk/Si5341、实际FEC/对端profile和正式UALink承载仍OPEN。
