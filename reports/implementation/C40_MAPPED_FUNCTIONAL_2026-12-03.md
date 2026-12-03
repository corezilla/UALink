# C40 最终布线PL功能回放

[fullreview](../../docs/reviews/optical-postsim-boundary-20261203/REVIEW.md)。DUT来自C39完整设计最终DCP，SHA8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8。bench从远端tag ualink-optical-functional-c40-r2-20261203 / d2206ee2aa45fbe8ec6023559dbdc646058113ba干净树执行；未改生产RTL/HIFM/IP/约束。

先定位并修正导出边界：inst外还存在RX最后地址及TX last组合逻辑，提升到实际父级optical_dma后才闭合。首例实际运行因常量输出被移到边界外而读到地址低6位/ID/size的Z，原始失败保留。经原RTL四份hash核对，仅恢复明确常量或合法64B对齐不变量的白名单Z位；动态位和X不替换，已驱动错误值保留；独立向量验证这些限制。增加所有有效AXI命令的isunknown拒绝，未修改导出网表或关闭厂商检查。

真实parent functional网表SHA16c49913be1bbb87cd43eed667cb9659e4d7eed50e74c37c54fc6155ed31ead7。正式正例通过：warmup后60B和4个1514B，6116B逐字节+92B padding零（6208B物理写足迹）；非对齐源、多次DMA FIFO回卷、跨页/chunk、结果保持/未知与held AR/APP均检查。全部观察走端口/CSR，去除仅RTL适用的内部counter deposit。

负例只将独立RX黄金源地址加1，DUT文件逐字节相同，9246ns出现唯一预期“RX independent byte/padding mismatch”Fatal，无PASS。正负例都拒绝并存非预期运行时Error，防止把其他模型错误算成负例成功。5项本批专项及总回归168项（158 PASS/10 skip）；Unisim BRAM的CASCADE属性warning保留，未关闭SIM_COLLISION_CHECK。

这是最终完整布线设计中DMA父级PL的**功能后仿**，使用真实映射原语和明确DDR/APP模型。**未标注SDF**，不是CPM/NoC/DDRMC/原生MAC/GTM/host整机事务仿真，未关闭CDC/RDC、实板或标准2.0 Core。此功能fixture仍沿用posedge模型驱动，不能直接拿去宣称SDF通过；下一阶段必须先完成合法相位驱动/采样和严格SDF命中检查。
