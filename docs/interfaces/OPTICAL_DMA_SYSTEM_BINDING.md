# C34 实际HIFM/NoC/光口活动数据薄绑定

基线C33 ae7eac607599b5288c48e2f40b850b4fa291fd6e已push核远端。仅新增C33的纯Verilog BD薄wrapper和独立集成builder：引用C30实际工程、C28控制/资源表及原HIFM 0.1.4源码，不改原HIFM模块或已封存C30构建。正式UALink2.0 Core等待配套DL/PL正文，不把Ethernet工程帧叫作标准UALink码流。

wrapper将HIFM mgmt reset通过实际xpm_cdc_sync_rst在mgmt域同步后送C33；CSR/APP/两个512bit ID4 AXI服务全部为同域，时钟继承实际HIFM mgmt约99.999001MHz。TX端口只读，RX端口读写（写回+原fence）；C28 probe保留原独立只读端口，三个源均连接真实c2 DDR NoC。每源使用实际NoC自己的源/ID路由，不拼接私有总线或伪造响应。

移除C30仅为静态控制构建设置的三个APP零常量，连接C33 TX→C30 app_tx、C30 app_rx→C33 RX及实际app_ready/fault资格。主机沿既有host_access增加UDMA 4KiB目标，目标地址BAR2+0x6000，两PF一致；UDBG/UOPT/MAC/GT和原DDR地址保持既有分配。所有新增bank及旧UDBG/UOPT采用同一实际源清单指纹。

静态DDR两区仍为TX/RX各32MiB；PL服务映射c2 8GiB窗口基址0x800000000，实际引擎只允许9fc000000/9fe000000子区。host DMA/其他master可绕过局部检查，独占与UNKNOWN生命周期继续由上层负责，集成不声称增加了安全隔离或恢复。

本批出口：实际Vivado module_ref推断、BD validate/generate、三路NoC地址/时钟/读写属性与host路由回读核对、实际XPM wrapper仿真及源码指纹。完整活动数据原生MRMAC联仿、host设备访问、整机物理/CDC/RDC与SDF另列，不用BD通过替代这些门禁。候选构建未运行前，所有新增实际接线均不能标成已验证。

reset边界只负责同步复位电气时序，不证明NoC/PCIe已取消或排空旧事务。运行中HIFM管理reset不能作为UNKNOWN恢复；上层必须先协调全部master/DDR/光口静止并建立新epoch，或执行整个器件的重新初始化。现无任何CSR局部reset/clear命令；不得仅清PL寄存器后重用原DDR区或ID。

吞吐范围：本次APP是384bit×99999001Hz，理论峰值约38.3996Gb/s，尚未扣除帧间/预取/写者周期；不是100G持续吞吐。TX沿用C27整帧准备后才给native MAC，不能因APP慢而在已开始的native帧中途缺数。RX不能吸收无界100G输入，当前调试限定单帧闭环与安静/独占对端，先warmup再实际帧、等待结果后下一次；buffer满/PHY异常按原C27 fault/UNKNOWN处理，不静默覆盖。生产线速/有界暂停/远端流控与buffer容量仍属B03，不能用16槽等价成持续速率匹配。

两个CPM PF映射同一UDMA/光口/DDR资源；它们不是两份隔离的buffer。独占条件涵盖两PF及其他DMA/master，不能各自启动控制器后假定互不干扰。

NoC地址路径由真实工具回读，不以assign命令返回成功为证据。连接带宽参数沿用HIFM原有花括号标量格式；每源必须有唯一DDR addressable，分配后offset/range须回读正确，validate传播后再保存。全局地址规则参考AMD [PG313 Address Decoding and System Address Map](https://docs.amd.com/r/en-US/pg313-network-on-chip/Address-Decoding-and-the-System-Address-Map)，本项目具体映射仍以冻结HIFM及实际生成记录为准。
