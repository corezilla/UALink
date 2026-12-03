# C38 完整活动工程首轮物理基线

完整基座CPM/双PCIe、NoC/双DDR、MRMAC/GTM与活动DDR TX/RX均由远端注释tag ualink-optical-full-c37-20261202（58901b2cda245c3c5d30a22cdfa771f6816844da）生成；HIFM 0.1.4 / 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4。51份基座输入与41行生成收据核对，实际BD三路DDR映射/七个两PF目标再审计通过。原RTL/IP/时钟/uncertainty/HIFM均未修改。build ID=88a641249468923e。

顶层综合10分07秒、放置5分46秒、布线10分09秒，106982/106982可布线nets完成、0 routing errors。最终setup +0.006ns；hold -0.065ns、4469 failing endpoints，**未通过STA**。routed DCP SHA a8f2f088a42c3f0101b7650b8305d30c073633fc44db0b699b6b4a66cc778d3c。

[fullreview](../../docs/reviews/optical-full-run-20261202/REVIEW.md)新增并实际运行read-only census。首次严格拒绝867条后逐项核对，新增两个实际HIFM axis_fifo队列各433位输出pipeline（活动APP才展开全位宽），不能复用C30空闲证据。修正分类后4468条同slice RAMD32→FDRE/D分324组：CPM2320、control577+64、新DMA577+64、TX/RX队列各433。仅余1条host_access POR_SRL→FDRE，后续分别消费HIFM原pair/static-shift工具，不改原FIFO、不搬旧LOC、不放宽约束。捕获输入/输出setup预算为0.836/0.990ns。

112个constant-clock端点与C30逐一相同，无新增；无no_clock寄存器。DRC无Error，仍有4个AVALXA-268、29个RAMB36位置提示和1个无routable-load提示；实际CDC-10 Critical5、CDC-11 Critical11、CDC-15 Warning48，未签核。bus-skew及最终实际捕获/板脚审计留作修复版门槛，不能省略。

从同一完整设计DCP实际导出optical_dma/inst PL子树，核无blackbox/硬IP混入，保存端口/原语及functional/timing netlist与fast/slow SDF hash；文件留A7048原目录，仓库存元数据。错误DCP hash、非法stage、覆盖已有census目录三条真实工具负例均正确拒绝。**导出成功不是后仿通过**；当前SDF源于hold失败基线，不作为最终release证据。[后仿增量计划](../../docs/verification/OPTICAL_POST_ROUTE_PLAN.md)说明端口/相位迁移与NoC外部路径边界。

下一批仅按此新census扩HIFM物理适配范围并验证修复、实际bus-skew/位置/约束覆盖，再从修复DCP准备后仿。正式2.0 DL/PL正文、完整标准Core、实际设备/模块、CDC/RDC及SDF用例均未因此完成。C35标准AM原生模型组合仍在A7048运行，未记录为通过。
