# C21 UPLI连接控制合同

2026-12-02；Common2.0 §4.1—4.3（PDF pp101—104）及§2.7.8（p71）。本地规范hash见[索引](../../references/specs/download_manifest.json)。本模块只管同域控制握手与传输资格，不生成标准数据/信用报文，不负责时钟门控、PHY或生产RAS。

实现一个UPLI侧，ORIGINATOR=1对应OrigClkReq/OrigClkAck，另一侧输入peer_clk_req/ack对应CompClkReq/CompClkAck；ORIGINATOR=0反之。start由本地管理策略给出，Originator不得以等待Completer连接作为start前提；RTL的Originator请求不依赖peer信号。Completer可选WAIT_FOR_ORIGINATOR=1，等收到Originator请求后才发自己的请求；默认独立启动。rx_prepared必须由真实接收buffer和信用接收路径准备事实给出，不能用对端连接或本地发送空闲代替。

同步高有效rst转义同步UPLIReset_N。复位清全部本叶子状态；首个非reset采样沿只置armed，最早下一个沿置ClkReq/ClkAck，确保解除复位后至少一个完整周期才请求。发出的Req/Ack保持至rst；start回落不能断开。Ack只在已看到peer请求且rx_prepared后置位。Ack后rx_prepared必须保持至reset；若丢失，锁fault、禁止传输，但不能撤销Ack或假装清除在途。

发送信用和beat许可为寄存器输出再受rst/fault限定，依据上一个采样周期的握手事实；接收信用许可直接来自保持型本地Ack，不再额外寄存一拍，均不组合穿透peer请求/应答：
- credit_tx_enable：本地ClkReq与peerClkAck完成，允许本侧向对侧送信用。
- credit_rx_enable：本地ClkAck已置（已观察peerClkReq并承诺准备），立即允许采样对侧发来的信用。
- beat_enable：四控制信号均已完成，允许在相应通道另有足够信用时传beat。

方向信用资格必须分开。§4.3允许一方向握手完成后先送该方向信用，而数据beat需要双向都连通；不能把全部信用都挡在beat_enable后造成初始化等待环。发送许可保守多一拍，接收许可不得比Ack晚而漏首笔信用。接收路径在Ack发出前已准备，必须从该时刻保持；credit_rx_enable只供返回信用消费适配，不可当不可暂停RX的ready。

peer Req/Ack曾高后非法回落、Ack后准备丢失均sticky fault至rst。控制输出仍保持；错误上报/已有DDR/缓冲引用隔离由owner处理，不用UPLI复位宣称DDR副作用已取消。模块无payload buffer，存储为少量控制FF；内部250MHz显式BUFG注册夹具测量不代替真实UPLI频率/时钟约束或板级签核。

验证：Originator先、Completer先、同时连接，延迟准备/启动、单向信用先于beat、复位后一周期间隔、start下降后粘滞、peer回落及准备丢失、故障后保持/重置；不允许originator依赖对方请求启动。对照源条款、真实RTL及受控错误变异，再做VP1502综合/内部setup/hold。
