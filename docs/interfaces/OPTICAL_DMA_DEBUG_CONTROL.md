# C33 TX/RX调试管理银行

基线0d1d8b1a36c990ed6ee9f05b8ac6186da279228b已push/核远端。仅新增独立UDMA身份/CSR和C31/C32组合，复用HIFM AXI-Lite register及既有DMA/写者/fence。不实现新PCIe/DDR/驱动，不将此银行标成完整shell ABI或标准Core。实际NoC/光口顶层地址及host读写需下一批绑定验证；建议BAR2+0x6000/4KiB未在此声称已实际分配。

输入为与clk同域的同步高有效rst；实际板级薄wrapper必须将HIFM reset在此域同步后接入，不能直接把异步reset用于普通控制/CE。app接口接C30：optical_ready/fault为帧准入资格，TX/RX仍按普通ready/valid传输。TX memory是C31实际512b/ID4读通道，RX memory是C32实际512b/ID4读写/fence通道，不编造HIFM服务。

TX/RX各自冻结offset/bytes/tag：本引擎busy、result待消费或fault时禁止改配置；另一个引擎不受此配置冻结影响，允许RX arm后依次warmup/实际TX。命令写检查实际helper ready，当拍直接完成helper命令握手；不额外排队、不把B成功当作数据完成。GO值1，CONSUME值2；地址不对齐始终DECERR；任意对齐地址的0 WSTRB均成功无副作用（包括只读/未映射地址）。非零写仅支持完整4B，未映射DECERR，RO/非法状态/值/部分WSTRB为SLVERR。被拒写同时锁存可读write_rejected，弥补CPU posted写不直接观察B错误；它不清/重置任何引擎。无局部恢复/清引用命令。

| 相对地址 | 含义 |
|---|---|
| 00/04/08 | ID=0x55444d41，version=1，cap=3(TX/RX工程路径) |
| 0c | status：0光口ready、1光口fault、2 TX busy、3 TX result、4 TX fault、5 TX source-owned、6 TX配置可写、7 RX busy、8 RX result、9 RX fault、10 RX DDR-owned、11 RX配置可写、12 app RX valid、13拒写sticky、14 app TX valid、15 RX被反压、16/17真实TX/RX helper start-ready、18 RX AW pending |
| 10/14/18/1c | TX offset lo/hi、bytes(11bit)、tag(8bit) |
| 20/24/28/2c/30 | TX命令、结果、已接受GO计数、实际app帧尾握手计数、C25 source_error |
| 50/54/58/5c | RX offset lo/hi、bytes(11bit)、tag(8bit) |
| 60/64/68/6c/70/74/78/7c | RX命令、结果、已接受GO计数、实际app帧尾握手计数、结果逻辑字节、W已接受字节、B退休burst数、AW pending |
| 80/84/88/8c | TX/RX PL base lo/hi，默认0x9fc000000/0x9fe000000 |
| 90/94/98/9c | 每区lease bytes lo/hi(默认32MiB)、BUILD_ID lo/hi |

结果字bits3:0 error、4 UNKNOWN、15:8 tag、16 valid。只读状态是独立寄存器采样，不是全原子快照；结果字段按C31/C32保持，UNKNOWN仍排空时W/B诊断可继续变化。四个GO/帧尾计数饱和，不读清，不是native MAC/对端完成统计。参数必须非零build、合法对齐/无溢出且两lease不交叠，host地址继续引用C28资源表，不在硬件里重新实现host转换。

warmup由上层编排：C27每global epoch首先丢弃RX首个尾。初次需先排warmup再排实际帧；RX可提前arm。实际app尾计数用来区分干净首次和已有成功收发的epoch，不用时间延迟猜PHY完成；未完成启动/未知状态不得自动重试。计数及RX pending不能被描述成协议ACK。

## Buffer与接口时序

C33不增加payload缓存；沿用[C31](OPTICAL_DDR_TX_ENGINE.md)的96B reservoir/C25完整256B块与原DMA队列，以及[C32](OPTICAL_DDR_RX_ENGINE.md)的32×384b scratch、52B同步读出管线和HIFM writer暂存。各自所有权及消耗/故障释放规则保持原合同；不能把TX QUEUED当光口发送结束，不能把RX W握手当DDR VISIBLE。C33新增333bit显式寄存器：两份配置166bit、四个32bit饱和计数128bit、B/R valid/resp/data与拒写39bit；原HIFM五通道AXI-Lite skid的存储/保持规则直接复用，物理优化后数量另看报告。

CSR五通道均经原HIFM axil_register、REG_TYPE=2切断组合边界；内部AW/W同时握手，B/R输出寄存并保持，未因helper忙而悬住控制总线。命令当拍只向ready=1的helper发valid，随后仅结果接口负责完成。TX/RX APP及DDR保持C31/C32原反压/承诺尾流；本银行没有跨时钟信号，外部资格、APP与DDR必须为同域。测量用100MHz/0.100ns setup+hold与全输入/输出寄存夹具只测内部，不代替实际NoC/光口接线与整板CDC/RDC。

局部testbench通过直接APP环回和显式首帧丢弃模型测试管理编排；这不是C27或原生MRMAC联仿。近饱和测试只deposit计数器到0xfffffffe，再由实际握手递增，未force DUT请求/数据/完成。正式软件warmup、原生光口数据和NoC/PCIe设备访问仍待系统集成。

lease_valid在本静态诊断组合内恒1，仅表示两片固定资源表存在，不授予host/其他master所有权；上层必须独占并保持所有权直到已知完成，UNKNOWN不能由进程退出或mutex解锁变成可重用。原host裸DMA仍可绕过这些局部范围检查，此银行不是安全隔离器。

74/78为原HIFM writer的raw W/B诊断：清零时点是完整帧冻结后writer start，不是RX GO。新capture尚未启动writer时可仍显示上一笔的值（即使新tag/UNKNOWN已出现），不得跨tag归因或据此释放buffer；仅已知VISIBLE按本次writer结果解读。新软件需分别记录命令/结果tag与原始诊断采样范围，不新增私有counter/恢复语义。
