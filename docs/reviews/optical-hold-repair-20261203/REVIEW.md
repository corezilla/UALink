# C39 活动光口完整工程hold修复 fullreview

输入main cc6df3c8024321f4ad3c5a7669595ff3c6cd2415已push核远端。冻结C37 tag的完整placed DCP 36cb0b8dca3c95fa77a015d2a3698d82b6f0803ce55475591379731e32e92d91；C38实际R2 map9135edece2be15dfbe8c7c9703132dcbe6bf1b413cfe6247a2ce990db43a6cbc，census a4ed3a42a23af2a8b1d484fc8164ce2a6284091f04264c691fdcf525f5645d2b。

HR01 P1：4,468个同slice RAMD32→FDRE/D包含CPM2320、control641、DMA641、TX/RX433×2；另1个host_access POR_SRL。建议接受复用HIFM原pair与static-shift工具，只适配端点白名单及4468/324实际配额；不得复制放置算法、搬旧LOC/降低时钟或uncertainty。不改原FIFO/业务/协议编码。

HR02 P1：RAM capture搬位有setup风险，当前输入/输出预算0.836/0.990ns，不能保证全局+0.006ns保留。接受先冻结输入、严格地图分类/bit界限/重复/实际组数，修复后检查全部chosen位置及全设计setup/hold、bus-skew、26板脚和实际硬IP位置，再判断；失败继续按实际路径处理，不标通过。

HR03 P1：使用缓存placed DCP必须可追溯。接受方法先提交main/push/tag，从tag干净树执行；DCP明示来自C37 tag，实际生成的41行收据与新tag源码逐项一致、HIFM51文件一致，再做增量物理操作。修复产物归方法tag+原始DCP tag/hash双身份；不把未重跑的综合归给新RTL版本。

清单：纯Tcl验证真实map及越界/重复/非法BEL/源形状负例→HIFM方法hash/两处门禁适配复核→静态/图稿hash→提交push/远端tag→A7048真实物理→实际报告/未运行项。正式2.0 Core、设备、CDC/RDC及SDF行为仍单独开放。顺序自审。

## 执行前修改后复核

4项纯Tcl专项PASS：真实4468/324全图、重复/缺行/非法BEL、队列layer/bit越界/未知prefix拒绝；完整Tcl语法、只调用原HIFM方法/仅两处门禁适配，未引入新false-path/uncertainty。旧C30板脚/IP核验数据原样复用到当前whole design；actual chosen需4468全部保留，bus-skew补全。当前仅工具门禁通过，实际修复/STA尚未执行；先提交push和候选tag后开始硬件工具验证。

## 实际修改后复核

HR01—03本批物理目标通过：实际108561 nets全部路由；所有4468 chosen保留固定LOC/BEL；setup0.000/hold0.010、8项bus skew最差1.550、26板脚及三硬IP位置正确。41/51输入等价记录及两tag/DCP hash归属保留。当前源/方法未在运行后改写，4项工具专项已通过，静态合同和17原图hash复核；未修/未关闭项明确为CDC/RDC、SDF功能/时序、实际设备和正式Core，不把它们记为已通过。clock probe首次按RTL端口找不到对象，保留原日志；R2以实际保留时钟引脚解析APP10ns、TX/RX共用2.560ns，避免伪造后仿接口。
