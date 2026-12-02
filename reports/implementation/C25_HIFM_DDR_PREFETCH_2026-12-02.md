# C25 HIFM DDR预取薄适配

实现`ualink_hifm_prefetch`：真实复用HIFM 0.1.4 / 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4 的原`axi_dma_rd`，不修改原服务。新增1..256B完整冻结、物理读足迹范围保护、lease身份保持、串行固定ID0 AXI响应校验及显式交付/消费。详见[合同](../../docs/interfaces/HIFM_DDR_PREFETCH.md)。

只在完整payload和DMA终态都已到齐后发布；错误零payload，引用保持到done消费。复核修正了故障时撤回未握手AR的缺陷，并限定对外ARADDR为64B对齐，vendor内部完成紧凑字节重组。已发出的AR不能因fault撤销；私有输出fault取消语义要求父级隔离已复制部分，不把prefetch done当远端完成。

验证：2项Icarus测试通过，实际HIFM DMA配独立字节oracle，842个正常/边界/错误事务、3类RID/RLAST异常、5类lease失效场景；覆盖64种非对齐位置、跨4KiB、首尾权限、非法长度/溢出、DMA SLVERR/DECERR、prepared/data/done停顿和晚AR接受。变异撤销AR offer被测试检出。C22既有4配置/12变异回归也通过。静态合同检查通过；新RTL无Verilator定位警告，原vendor宽度警告保留。

A7048 Vivado2025.2、VP1502、250MHz BUFG注册边界：实际综合/place/route完成，内部max slack **+0.500ns**、min slack **+0.035ns**。DUT含DMA **3147 LUT、1835 FF、7 RAMB36、2 RAMB18**；其中新适配本体744 LUT（332 LUTRAM）/917 FF，包含跨层合并影响，不能简单各子层求和。逻辑准备块4×577=2308bit，另有原DMA FIFO与其映射成本。DRC保留2条CLK_DOM_COM_WF和1条No routable loads警告，外部IO未签核。

[实际报告/hash](hifm_prefetch_2026-12-02/confirmation.json)、[review与失败复现](../../docs/reviews/hifm-prefetch-20261202/REVIEW.md)。R1/R2为过时调查已终止，不作最终物理证据；R3源hash与当前RTL一致。

这不是完整HIFM顶层、管理入口保护、真实DDR板测、target执行、UPLI自然lane适配或光口/标准codec完成。当前250MHz夹具与HIFM原300MHz业务域不能直接等同时序通过；最终按实际generated clocks和CDC重新签核。下一步继续新增光口wrapper和顶层集成，保持完整工程门禁。
