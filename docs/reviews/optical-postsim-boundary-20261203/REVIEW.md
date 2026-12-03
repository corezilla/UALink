# C40 后仿边界核对 fullreview（开始）

输入main22f2b2788fefc5ae9466c0e1f85298092e248db4已push核远端；最终DCP8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8，对应C39方法tag/C37综合输入tag。原RTL/HIFM/约束冻结。

PB01 P1：实际导出的DMA inst端口含D[58:0]及tx_remaining_reg别名，部分常量AXI输出位消失；不能直接dot-star套原TB或猜D总线。接受先readonly核父级/子级真实port、跨界net/cone与完整生成模块，再选择闭合且可合法导出的PL边界；保留被移出的NoC/硬IP边界。不能用自造常量/旧RTL补全未知组合源，不修改netlist掩盖缺口。

PB02 P1：最终物理session TX/RX共用2.560ns时钟、APP10.000ns，原TB独立RX时钟/内部counter deposits不能直接继承；选择适用case必须在观察结果前冻结，合法驱动/采样相位及GSR初始化先核对。当前仅审查，尚无功能/SDF运行结果，不将导出成功计通过。

先核实际边界与接线→冻结端口适配/独立oracle及排除项→编译/负例→实网表功能→再SDF；每批必要验证后提交push核远端。正式Core/设备/CDC/RDC独立开放。

PB03实际readonly结果：inst的D59来自其父级rx_engine/last_address组合锥，app_tx_last输出逻辑也在父级；父级optical_dma共有2888 pins、完整原AXI/APP元数据，工具导出包含这些实际逻辑及常量拼接。接受将现有probe固定提升一级，保留原DCP布局、原厂库与外部DDR模型边界；不手工重写netlist。下一批先F_impl功能，原C33 TB仅移除不适用于优化网表的内部deposit，改CSR观察；本批不运行/声称SDF时序，posedge DDR模型相位迁移留下一阶段，不能把本TB直接用于SDF。增加真实BRAM/FIFO多帧回卷和独立黄金参考负例。

PB04工具复核：初版“禁止force语句”词法检查误将注释中的force判成语句，未产生fixture；已改为行首语句检查。3项专项PASS，冻结C33源码指纹、无内部层级/deposit、真实full-64bit模型地址保护与独立黄金参考单字节变化。接受功能模型沿用既有posedge响应（只跑F_impl，明确禁止据此声称SDF）；新增3个完整1514B且源非对齐的帧，合计6116B逐字及padding检查、FIFO多次回卷。正负例复制同一份已核hash的parent网表，不能各自重新生成而掩盖DUT差别。正式SDF另做相位合规bench，不在本批偷换结论。

PB05 实际F_impl首例在6535ns触发“mapped full TX address guard”，未PASS；编译/原厂RAM模型运行已完成，原始console/sim/TB/fixture保留。接受先补诊断打印实际addr/len/id/size并核实际NoC输入常量/alias，不改/掩盖网表，不凭guard失败认定RTL坏。代码复核另发现negative日志门禁只数唯一预期Fatal，未排除并存运行时Error；接受提取统一日志门禁，对两种variant均拒绝非预期Error，再运行正式负例。

PB06诊断已证实 addr=00000009fc0000Zz、id=z、size=z；实际c2对应常量/不用的pin亦无net，动态地址位由真实FDRE驱动。接受仅恢复固定profile中原RTL明确定义的常量及已校验64B对齐不变量：C25明确araddr低6位0；原axi_dma_rd给ID/size/burst/cache/prot；原writer给AWID/size/burst、LEN高5位0、WSTRB全1；RX模块给lock/cache/prot/fence常量，合法RX范围要求base/size/offset低6位0。必须核原文件hash，逐bit仅对Z且在白名单mask内恢复，X及动态地址/valid/data等绝不替换；已驱动的错误值保留并让oracle失败。此为原source语义的切分适配，非增加硬件/NoC模型，不提供这些删除常量路径的SDF覆盖。常量适配加独立Z/X/错误值向量和未知动态位拒绝检查后重跑。

PB06修改后5项专项PASS，原source四份hash均核对；独立向量确认仅mask内Z恢复、X/未掩码动态Z和已驱动错误值保留。实际diagnostic-r3使用同一16c49913...parent网表通过6116B数据及padding/回卷/UNKNOWN，未使用SDF、未修改网表；它是定位证据，正式结果仍需新冻结候选与黄金参考负例。所有valid命令字段加isunknown拒绝，避免四态!=将未知当假跳过。准备重跑正式正负例，原失败日志不删。

## 本批修改后复核

原始失败/诊断/新标签正式结果分开保留；父级边界及Z-only常量适配均有实际net/原source证据，未改DUT netlist/布局。正式正例6116B+92B padding PASS，独立黄金负例9246ns唯一准确Fatal且同网表SHA；168回归158 PASS/10 skip。日志门禁修正通过，当前代码与远端执行source hash一致。F_impl本批目标关闭，SDF相位/覆盖仍OPEN，不将功能模拟替换时序/原生NoC/设备/完整Core。
