# C12 MRMAC双向调试用户口通路

2026-12-02。新增[ualink_mrmac_debug_datapath](../../rtl/platform/ualink_mrmac_debug_datapath.sv)，端口和复位、诊断域归属见[C12合同](../../docs/interfaces/MRMAC_DEBUG_DATAPATH.md)。复用C11两个整帧buffer与keep codec，RX一拍入口寄存且不反压MAC；TX仅在整帧发布后输出，阻塞时保持。默认16槽、每方向24 KiB；不定义UALink码流或Core隧道，不改HIFM。

验证使用a7048 Vivado2025.2真实XPM；用户口激励不是MAC行为替身，不能标真实MRMAC/GT联仿通过。2/4/8/16槽同时测试双向并行、全部48种短尾、1514B最大帧、六word各自末拍ERR、抢占/恢复拒绝、短帧、TX占满反压、RX不可暂停整帧丢弃、恢复与复位后旧epoch隔离。独立带完整帧id/位置的字节oracle，检查每个有效字节、keep/last、阻塞稳定性及分域计数。

修改后结果及hash见[证据目录](mrmac_datapath_2026-12-02/confirmation.json)。[fullreview](../../docs/reviews/mrmac-datapath-20261202/REVIEW.md)保留首轮仅4槽的验证范围，并补齐默认及所有支持参数。

C12综合/布局布线/STA/CDC/RDC、post-route SDF和真实MAC/GT连接均NOT_RUN，不能沿用C11物理结果声称组合已签核。FCS寄存器、板级GT/refclk/Si5341/module、Core承载和HIFM薄绑定仍OPEN；本批不生成PDI、不操作硬件。

C27来源修订：C11的reset到使能修正改变本组合源码；原C12/C15独立夹具物理记录为历史证据，当前独立夹具物理状态NOT_RUN。当前真实XPM回归与新session组合夹具结果见[C27](C27_OPTICAL_SESSION_2026-12-02.md)，不能沿用旧物理结果签核新源码。
