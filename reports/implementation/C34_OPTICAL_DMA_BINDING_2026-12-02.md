# C34 实际HIFM/NoC/光口活动数据绑定

输入main ae7eac607599b5288c48e2f40b850b4fa291fd6e，已push核远端。[合同](../../docs/interfaces/OPTICAL_DMA_SYSTEM_BINDING.md)、[fullreview](../../docs/reviews/optical-dma-binding-20261202/REVIEW.md)。实际HIFM 0.1.4/8b2ec9d与C25—33原功能源码冻结，新增纯Verilog BD元数据/XPM reset薄wrapper和独立工程变体builder；没有新PCIe/DDR/驱动或私有码流。

候选将C33与实际C30 APP双向/资格/故障相连，移除仅用于C30静态构建的常量，沿既有host_access增加UDMA、沿真实c2增加TX只读和RX写回/fence的NoC SI。实际生成/回读完成前，不把脚本意图算作已连通。

真实XPM + HIFM register/DMA/writer/fence wrapper联仿已通过：同C33独立APP模型/60B warmup与实际帧/1514B帧及UNKNOWN/所有权检查，未出现XPM错误。首次派生夹具在10ns才置reset，产生S-1稳定性错误；即使后续数据PASS，该轮已判失败并保存原日志。仅修派生夹具初始reset=1，保留AMD SIM_ASSERT_CHK与全部功能检查，新目录重跑通过。[wrapper记录](optical_dma_binding_2026-12-02/wrapper/simulation.log)。它不是原生MRMAC数据联仿。

实际首轮地址审计拦截了两个新NoC源缺失DDR映射：validate和NoC Compiler未将其升级为error。三次probe表明再次validate不能补映射，而恢复HIFM原有带宽参数花括号序列化格式后出现两个真实addressable并可成功分配。已修正builder、增加assign前/后的强制回读、validate后再save；保存首轮真实BD/源码/日志及probe证据。fresh board-r2已完成实际BD/NoC编译/全部生成，严格实际保存文件与只读Vivado审计通过；最终阶段无缺失地址路径warning。实际clock 99999001Hz、SI=3、host MI=5，三bank构建ID `98c7a59a4a39b58d`，两PF共七个明确目标。

本批139项回归：129 PASS、10 skip。实际保存BD正例、首轮真实失败样本持续拒绝、8个审计变异通过；新真实XPM日志无error。7项新增源码与继承源码Mac/A7048一致，HIFM所有manifest依赖一致，详见[封存确认](optical_dma_binding_2026-12-02/confirmation.json)。BD仍报告原HIFM reset源的41-1348 critical warning；wrapper内部真实XPM已检查，但本批不因此宣称完整CDC/RDC签核或抹掉原始warning。

未运行：实际设备host调用、完整MRMAC/GTM+DDR活动数据联仿、完整系统综合/布线/CDC/RDC/SDF、板卡互通与UALink2.0完整Core。复位同步不提供旧NoC事务取消，不能靠管理reset恢复UNKNOWN。APP峰值约38.4Gb/s，只支持当前逐帧闭环/独占安静对端的工程profile，不声称100G持续接收。
