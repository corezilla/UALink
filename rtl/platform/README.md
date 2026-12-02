# C06字节访问规划叶子

`ualink_byte_plan`只输出单事务的对齐访问片段，不包含HIFM端口、内存执行、数据RAM或新的总线。参数WORD_BYTES为1/2/4/8/16/32/64，TAG_COUNT=1..128；实际HIFM粒度和BE能力仍待交付，超出本叶子包络不得静默当64B。

req_valid/ready接管tag8/address64/length16（1..256）；clk同域、rst同步高有效。输入先捕获，再验证逻辑范围/加法溢出，非法请求进入sticky fault且不发布任何访问片段。接管并不表示内存接受或完成。fault仅协调隔离reset后解除。

footprint_valid/base64/bytes16给出覆盖全部对齐物理字的区间，含逻辑范围之外的首尾字节；父级必须先验证整个物理读足迹/静态子区/原服务能力及所有权，再允许fragment被执行。planner没有权限表，不得以此valid绕过HIFM资源保护。offset/len减法范围检查和地址转换在实际绑定处仍必需。

fragment_valid/ready逐个交付：tag8、word_address64、logical_offset16、word_offset8、chunk_bytes8、byte_mask[WORD_BYTES]、last。byte_mask是本片段逻辑有效字节，不是最终WRITE BE；真实BE须与调用者独立保存的逻辑BE相交。零BE不构成写成功或可见性事实。输出在stall时稳定，最后片段消费才释放本规划槽；应用tag、payload和返回路由仍由父级保留到真实完成，不可据片段消费退休。

输入捕获、校验/足迹、片段构建、交付分开；片段交接的地址递增不组合回req_ready。每个对齐单字不跨4KiB。没有宽payload移位或新数据复制；字节搬运由真实存储适配实现，不能用无互斥RMW弥补BE缺失。

主机 `sw/lib/ualtest/byte_plan.py` 为独立oracle/测试辅助：规划、稀疏BE scatter、完整read gather，均不访问设备。gather要求整套字响应完备/粒度一致后才返回；不将部分读数据伪装成成功。本批不是HIFM DDR已接通或真实可见性验证。

WORD_BYTES=64时RTL声明的状态/地址/足迹/片段寄存合计约348bit，不含组合逻辑；没有payload RAM。该数不是综合后FF/LUT或时序结果，实际优化/映射另取证。

C11整帧buffer/真实XPM与C12双向MRMAC调试用户口组合见[帧合同](../../docs/interfaces/FRAME_CDC_DEBUG_PROFILE.md)及[数据通路合同](../../docs/interfaces/MRMAC_DEBUG_DATAPATH.md)。不包含MAC/GT或Core封装，诊断端口分域且不是管理快照。

`ualink_hifm_prefetch`复用HIFM现有`axi_dma_rd`，按[冻结合同](../../docs/interfaces/HIFM_DDR_PREFETCH.md)完整预取并持有1..256B紧凑payload。HIFM依赖文件不复制入本仓库；源码版本/SHA和真实DDR oracle在C25测试中核验。必须完整冻结、消费DMA终态后才发布，不能把它当标准UPLI自然lane或远端完成。

`ualink_hifm_control.sv`及纯接线`ualink_hifm_control_bd.v`为C28：复用HIFM axil_register/axi_dma_rd、C25与真实XPM同步reset，独立诊断CSR和DDR read-probe；不是完整shell ABI、光口或标准Core。固定DDR分区、caller owner及结果消费语义见[合同](../../docs/interfaces/HIFM_CONTROL_BINDING.md)。

`ualink_axil_fullword.sv`为C29原生MAC/GT前置桥，复用HIFM寄存级，拒绝部分/未对齐操作；超时向上游返回错误，但原生pending/VALID保持至真实排空，quarantine不自动解除。完整光口平台后续连接，见[合同](../../docs/interfaces/OPTICAL_CONTROL_BINDING.md)。
