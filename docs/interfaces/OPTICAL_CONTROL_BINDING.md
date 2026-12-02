# 光口控制实际绑定

C29前置接口批次，2026-12-02。实际光口platform/BD连接另批推进；本批只交付整字桥、超时引用保持和真实时钟模型核查。冻结基线222a282af65a0077561a86a1c1e8167799581be3（C28已push/远端一致）。复用C26真实MRMAC/GTM wrapper、C27会话和HIFM AXI-Lite register，不实现新的光口MAC/PHY或标准码流。C28诊断银行及源码保持冻结；光口是独立新增模块。

## 地址和接口

保留C28诊断+0x4000；新增光口本地控制/状态银行+0x5000/4KiB，原预留MRMAC窗口+0x10000/64KiB与GT窗口+0x40000/256KiB接到真实IP AXI-Lite。无WSTRB的原生端口不能直接丢弃上游WSTRB：新增guard复用HIFM axil_register后，整字/对齐写才向下游发起。WSTRB=0不产生原生写，部分写SLVERR、未对齐DECERR；读也要求4B对齐。合法写AW/W独立保持至各自握手，B/R独立保留至上游消费。默认65536管理周期未完成时向上游回SLVERR，保留原生引用/offer，不用timeout撤回AXI valid；迟到B/R只排空native_pending，不自动清quarantine或重开访问。上游背压可延迟可观察完成；上层将超时归unknown，不自动重试。管理端口同真实HIFM管理时钟；普通reset先以真实XPM同步两边沿。

真实native时钟、用户/Core reset、aligned/status、overflow/underflow和reset-done取自原生wrapper，控制/CSR读取须按本地域同步或快照语义。无MAC data/ready/status force；仿真仅保留官方GTM整数串行环回桥。LPMODE两bit默认0、Fiber_RST两bit默认1，按余工原文静态连接；不猜有效电平或主动pulse，PRESENT/LOS只报告同步原始电平。

## 编码与验收边界

先验证guard（部分/未对齐写不可到达真实端口、AW/W分离及双向背压），再将真实IP纳入HIFM BD并核对MAC/GT窗口/时钟/外部引脚。100G端口保持CAUI-4 Narrow/384b/156.25选定profile，目标GTM bank111/X0Y9和refclk X0Y18必须通过实际工具绑定；不沿用例程默认X0Y8冒充已接板卡。MRMAC MODE=0x40000A24、TX/RX=0x00400C03/0x33及FEC=0的配置/回读来自实际同版供体，读取真实状态后才报告就绪。

光口local控制银行及状态、实际wrapper连线、原生初始化与时钟DRC逐项review后实现。此阶段没有DDR光口数据闭环，app流量未启用时必须明确idle/capability，不以常量ready或假完成充数；下一阶段在同一实例上连接实际buffer/DDR路径。所有权/异常恢复沿C27合同，不因PHY reset清数据引用。


## C29具体引用/容量合同

每方向最多一个原生事务，HIFM前端各AW/W/B/AR/R仍为2项弹性寄存。写命令持有ADDR_WIDTH位地址及32bit数据，AW/W有独立pending；读持有ADDR_WIDTH位地址、32bit结果；B/R有各自2bit响应和状态。写与读各一个16bit进展计数（默认65536周期），有效事务进入SEND/RECEIVE才计时，目标完成与到期同拍时优先真实完成。WSTRB/对齐拒绝不占原生事务，native请求/响应永不依赖下游ready才提出valid。

超时后，源地址/数据和未握手AW/W/AR继续保持；native_pending直到真实原生B/R握手才下降。quarantined为sticky，即便pending已排空也不能据此推断写未发生或允许重用。后续访问本地SLVERR，不再发起原生请求；只允许系统协调reset恢复，不提供CSR强制清理。配置写与数据业务的授权/隔离由上层owner负责，桥不解释MAC寄存器语义。PCIe posted write的CPU返回不能当成下游B成功，上层须检查状态和配置回读。

时钟核查保留[AM003 fractional说明](https://docs.amd.com/r/en-US/am003-versal-clocking-resources/Using-Fractional-Divide)和真实MMCME5模型比较条件的源hash/最小复现。合法LOW配置不改；该局部100周期/2560ps测量不代表GT参考频率已在板上实测或完整clock STA通过。
