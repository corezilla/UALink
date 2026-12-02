# C21 UPLI连接控制

2026-12-02；基线9c428075edf263d0fab661d6d6a10ce1a8dd1627。fullreview发现、建议复核与实际夹具失败见[评审记录](../../docs/reviews/upli-connect-20261202/REVIEW.md)。规范依据Common2.0 §4.1—4.3 pp101—104、§2.7.8 p71，原件本地保留，未复制上传规范正文。

新增[连接RTL](../../rtl/endpoint/ualink_upli_connect.sv)，单时钟、Originator/Completer角色，分别提供方向信用TX/RX与双向beat许可，TX/beat寄存、RX直接从保持型Ack给出；不把所有信用挡在四控制信号后。reset解除留一完整周期才请求；Req/Ack寄存保持到同步reset，start下降无断开。Ack之前必须真实准备接收，之后rx_prepared不可撤回；丢失准备或peer控制非法回落锁fault并禁传输，不撤销已发Req/Ack、不假装取消在途。

[合同](../../docs/interfaces/UPLI_CONNECTION_CONTRACT.md)说明准备事实owner、接收信用路由、发送许可保守多一拍、接收许可不晚于Ack及fault处理；没有payload存储、CDC/PHY/时钟门控或生产控制RAS。C20源码未改，新增方向许可只澄清集成前提。未改HIFM或私有ABI；不关闭完整Core/板级门禁。

[真实RTL测试](upli_connect_2026-12-02/unit.txt)包括4种角色/等待参数配置，每配置100组延迟/故障向量，两侧真实连接三种启动顺序×Completer独立/等待两种模式。4项变异（重连太早、Originator等待、信用等双向、撤回请求）均被捕获。夹具两次格式失败已留证并修正；另捕获并修正真实接口缺陷CN-07：接收许可晚于Ack导致首笔信用丢失。真实C20立即返回联接反例修复后通过；最终物理重跑显式BUFG的r3，不使用旧源码r1结果。

[物理输入与报告](upli_connect_2026-12-02/confirmation.json)限定250MHz注册夹具、一个Originator默认实例、真实a7048 Vivado2025.2 VP1502综合/布局布线及内部setup/hold；不是完整Core/实际UPLI频率或板级IO签核。真实接收buffer owner、信用发送/返回适配、上层复位协调和生产RAS仍待集成。

全回归[日志](upli_connect_2026-12-02/suite.txt)：104项，102通过、2项因本机缺Vivado/XPM明确SKIP；既有远端验证证据保留，本批不重跑未改的MRMAC原生联仿。

CN-08：r2控制小样未自动插入全局时钟缓冲，Timing38-242说明缺时钟源估计；保留调查结果，不用于最终物理结论。夹具显式BUFG后r3重新运行，4ns约束不变。

最终r3显式BUFG、250MHz：setup +2.982ns、hold +0.075ns；DUT6 LUT/8 FF、含夹具19 FF、无RAM。内部no_clock与未约束端点均0，无Timing38-242；外部OOC输入driverless/IO delay及不完整连接DRC范围保留，未加豁免。源码三项本地/远端hash相同。
