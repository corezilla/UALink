# C17/C18 HIFM调试薄绑定

2026-12-02；与C16同一集成批次。新增GroupWindow和DdrRegion，消费原HIFM Mmio/bounded_dma及fc4_bar_window协议；未修改HIFM、重做基座验证或新增驱动。所有地址/资源参数显式绑定，具体合同引用[薄绑定](../../docs/interfaces/HIFM_DEBUG_THIN_BINDING.md)。

真实HIFM Python→仿真helper→真实fc4_bar_window RTL→fixture endpoint测试覆盖8KiB逻辑CSR上半区、16word、延迟/反压/旧done、拒绝/短响应/超时、START已生效后I/O异常、双调用者共享既有访问guard（外层资源lease持续保留）、ABI/构建身份写门禁。DDR测试调用原bounded_dma在普通文件子区上下传，校核范围外数据不变、binding快照与短/错/超时不重试。

Fullreview实际复现并修正源SHA与执行代码不一致、缺UALink身份写门禁；保留失败与修改清单，见[复核](../../docs/reviews/hifm-thin-binding-20261202/REVIEW.md)。最终source/测试与外部HIFM版本hash见[本批证据](hifm_binding_2026-12-02/confirmation.json)。

这些结果不证明完整CSR/job硬件endpoint、实际资源分配、真板PCIe/DMA、目标权限、owner静默或DDR消费可见性。真实CLI/runner和HIFM整体合入仍OPEN；本批未触碰实卡或HIFM原文件。
