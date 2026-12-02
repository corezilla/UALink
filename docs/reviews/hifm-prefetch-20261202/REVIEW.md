# C25 HIFM DDR预取绑定 fullreview

输入：UALink main 8689b407b5162b459e1b51fd1a0517c73c02e0de；HIFM main 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4 VERSION0.1.4。只新增UALink适配，不修改HIFM源。DDR数据面复用其vendor/verilog-axi/axi_dma_rd.v。

|ID|发现|建议复核与修改清单|验收|
|---|---|---|---|
|PF01 P1|C22需要连续已准备payload，不能直接接可变延迟DDR返回|接受：单槽完整预取1..256B，完整收齐数据及DMA终态后才公布prepared|真实DMA+独立DDR字节oracle，延迟/背压/跨4KiB|
|PF02 P1|非对齐AXI读取覆盖整64B物理字，逻辑范围合法不代表足迹有权限|接受：lease base/size必须64B对齐，offset/len及地址加法检查，整个足迹包含在静态lease；活动期间源保持lease身份|首尾/溢出/越界不发AR，活动lease变化隔离|
|PF03 P1|vendor读DMA不验证本绑定要求的RID/RLAST完整性，不能假定状态有效即可释放|接受：AXI固定ID0且串行burst，逐拍检查RID/RLAST；异常进入sticky quarantine、不发布、不释放；不把逻辑reset当取消DDR|错ID/早晚RLAST检测，保留busy|
|PF04 P1|prepared不等于消费，更不等于对端完成|接受：prepared握手后流式读片内已冻结buffer；末拍消费后done保持至显式ack，lease保持至ack；DMA错误不发布payload|ready停顿输出稳定，done反压仍占用，错误路径零payload|

拒绝：实现第二套DDR控制器/驱动/PIO窗口；运行中清busy或超时自动重用；改变已有HIFM DMA源码缩小FIFO。只做当前预取单元，未宣称CSR、顶层、光口或完整标准协议完成。

PF05 P1（复核发现并修正）：初版ARVALID直接受fault/lease_changed门控，可能撤销已向AXI提出但尚未被接管的offer。接受增加单bit保持型AR offer，交接前保持DMA地址/属性稳定；fault只阻止尚未offer的新burst，已offer和在途引用继续保留/吸收。先在旧代码上复现（before-offer-fix.txt），再修正并通过新回归。私有prepared/data/done在fault时撤销有效性，父级必须fault优先隔离已复制部分；不授权外部AXI总线撤销。该故障语义在合同中显式冻结。

PF06 P1：对齐能力需限定到真实边界，不能因vendor内部ENABLE_UNALIGNED便假定NoC接收非对齐ARADDR。接受对外固定完整64B字的对齐ARADDR，vendor内部仍保留逻辑偏移做重组；842项oracle及每burst对齐断言通过。R1/R2物理调查输入已过时，仅终止本批明确PID2241605/2243945，原始目录保留；不作为当前版本物理证据。R3使用独立目录/当前RTL重跑。

修改后复核：842事务+3种AXI完整性异常+5种lease异常，2项测试及AR撤销变异检测PASS；静态合同PASS，vendor hash固定。R3真实250MHz注册边界setup +0.500ns/hold +0.035ns；DRC三条warning保留，外部IO/整板NOT_RUN。RAM逻辑2308bit及真实DMA BRAM/LUTRAM成本已记录。检查本批无HIFM文件变更、无自动重试/伪造完成、无驱动/控制器复制；全系统门禁继续保留。
