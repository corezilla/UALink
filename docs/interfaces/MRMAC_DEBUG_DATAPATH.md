# C12 MRMAC独立调试数据通路合同

2026-12-02。新增`ualink_mrmac_debug_datapath`连接C11两个整帧buffer与Non-Segmented keep codec，不定义UALink承载、以太头生成或Core512bit封装。帧长度、slot拥有权、坏帧/满压策略与公共复位完整引用[C11冻结合同](FRAME_CDC_DEBUG_PROFILE.md)。本模块不实例化MRMAC/GT、不生成时钟、不控制链路或访问HIFM。

| 边界/域 | 端口与语义 |
|---|---|
| app_clk | app_tx_valid/ready/data384/keep48/last，app_rx同形；TX源遵守阻塞稳定，RX消费者可停顿 |
| mac_tx_clk | mac_tx_valid/ready/data384/keep_user66/last；6×11bit Non-Segmented，错误/抢占位为0；直接消费C11注册输出，用户口暂停保持 |
| mac_rx_clk | mac_rx_valid/data384/keep_user66/last，**没有ready**；输入一拍寄存，ERR/抢占/长度检查后才发布整帧 |
| arst | 所有域共同隔离，源丢弃半帧；各域同步释放，FIFO双沿同步reset与busy沿用C11；RX入口valid另经本域3级XPM复位链 |

SLOT_COUNT默认16（每方向24 KiB），2/4/8仅作参数功能压力测试。RX注册入口不增加可反压能力；初始化时可丢输入，初始化后持续消费，首次tlast作重同步。父级在链路失效、MAC reset或时钟恢复后必须请求公共reset，不允许只复位MAC后把旧半帧接到新帧。

状态/计数不跨域直接合并：tx_app_active/fault及tx_published/dropped/bad归app_clk；tx_mac_active/fault及tx_delivered归mac_tx_clk；rx_mac_active/fault及rx_published/dropped/bad/no_slot/resync归mac_rx_clk；rx_app_active/fault及rx_delivered归app_clk。均为原始诊断，不能直接作为管理域一致快照、link_ready或完整排空证明。tx_dropped含不合法输入帧，不表示MAC线侧丢包。

FCS插入/剥除、MAC最大帧长、实际MRMAC用户口接线、GT/refclk/模块控制与管理绑定仍OPEN。C12测试使用真实XPM和用户口激励，不提供MAC行为替身、不宣称真实MRMAC/GT联仿。C11已有物理结果不能外推本组合模块，C15已补C12组合的内部夹具布局布线，setup/hold通过；实际范围与CDC警告检查见[C15报告](../../reports/implementation/C15_MRMAC_DATAPATH_PHYSICAL_2026-12-02.md)，整系统STA/CDC/RDC仍未签核。
