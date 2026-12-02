# C34 fullreview：实际NoC/光口薄绑定

输入main ae7eac607599b5288c48e2f40b850b4fa291fd6e，已push核远端；原HIFM 0.1.4/8b2ec9d及C25—33功能源码冻结。下列为编码前风险与接受的清单，不伪称已复现RTL缺陷。

- DB01 P1：原C30静态APP常量必须仅在新变体移除，不能保留valid0或ready0再称活动通路。实际AXIS与qualified/fault逐项双向核对，无常量ready或私有码流。
- DB02 P1：C33同步rst不能直接接异步HIFM reset；使用真实XPM同域同步薄wrapper。AXI-Lite/APP/DDR继承同一真实管理时钟，无新CDC或私有driver。
- DB03 P1：实际c2为三路SI，每个源显式MC0读写带宽/512bit/clock关联；C28只读、C33 TX只读、RX读写/fence，不用共享ID且无仲裁的私有mux。逐个地址空间核对真实NoC生成结果。
- DB04 P1：两PF BAR2+0x6000、既有管理窗口与DDR转换必须按真实BD回读，整体源指纹同时更新三个bank。不要将C30静态route或C33 OOC时序冒用到本新顶层。

验证清单：实际HIFM/IP输入hash→纯Verilog module_ref/实际XPM reset→validate/generate与NoC编译→实际连接/资源/地址/时钟审计→静态及必要回归→修改后复核→提交push远端一致。完整物理与原生数据/host/SDF明确后续，不在本批报告通过。

- DB05 P1 复位语义复核：真实XPM只解决同域reset时序，不代表NoC/CPM旧事务已取消。接受保持现有无局部恢复策略并明确上层协调全epoch的门禁，不引入新私有flush/恢复机制。实际reset接线需回读，不能只凭新模块rst_n命名推断安全取消。

DB06 实际XPM夹具失败：初始rst=0，在10ns才断言，原模型在15ns报告S-1（未稳定两次采样）；数据oracle后来PASS不构成该轮通过。接受仅在派生wrapper夹具将初始rst置1，保持原XPM SIM_ASSERT_CHK=1、复位持续/释放和全部数据/UNKNOWN检查，重跑新目录；不关闭/过滤AMD错误。原始失败console/sim日志保留。

- DB07 P1 吞吐适用范围：实际APP约38.4Gb/s，不能称100G持续接收。接受维持整帧TX提交、单帧闭环/独占安静对端的工程profile，明确无界RX不是本批可验收能力；不临时扩大FIFO或添加私有pause机制来掩盖长期速率差。后续host/native联仿须按同一准入条件，生产资源及流控保持B03 OPEN。

DB08 P1 实际首轮NoC映射缺失：新增两源存在接口但无DDR segment；validate仅报41-2670 warning且NoC Compiler返回success，不能据此通过。probe2证实再次validate/再assign仍无addressables；probe3只把CONNECTIONS改回HIFM原用的`MC_0 {read_bw {500} write_bw {0}}`序列化形式，两个源随即出现真实DDR addressable并成功分配。原用嵌套Tcl list虽有相同dict值，其序列化字符串为非嵌套标量，当前工具未建立地址路径；不推断内部AMD解析实现。

接受的修改：沿用已验证HIFM原格式，用format生成花括号包围的带宽标量；每源assign前核对唯一真实addressable，之后核对已生成offset/range；validate后保存实际传播结果。严格审计改为对缺失映射给明确ValueError，不放宽结果。空常量net显式清理且不得留连接。原first BD/源码/console与三个probe原始输入输出保存，修正版从fresh board-r2重新构建；不把仅内存probe的成功算本批交付。

修改后复核：fresh board-r2实际NoC编译/BD generate完成，严格保存文件审计与只读Vivado审计通过；clock99999001Hz、c2 SI3、host MI5、reset源及三bank指纹一致。首轮真实失败BD持续被回归拒绝，8项地址/接线/模式/指纹变异均被检出；XPM负例保留、修正版真实XPM无error通过。没有修改HIFM/原功能RTL。生产100G持续RX、NoC真实事务/原生数据整体、host设备、STA/CDC/RDC/SDF和正式Core不在本批关闭。

| 项 | 最终修改/保留 | 本批验证 |
|---|---|---|
| DB01 | 新变体删除静态常量、连接真实APP和资格/fault | 保存BD/只读审计及接线、quiescent变异PASS |
| DB02/05 | 真XPM同步reset；不增加事务取消/恢复语义 | wrapper真实XPM正例PASS，原负例留证；NoC reset源回读PASS，完整RDC仍OPEN |
| DB03/08 | 原HIFM带宽语法、三源地址分配强制回读与保存 | fresh NoC编译/生成、三源映射/模式/时钟审计PASS，首轮失败真实样本持续拒绝 |
| DB04 | 两PF七目标、三bank同指纹与原资源 | 实际BD/manifest/修改后审计和身份、地址变异PASS |
| DB06 | 仅修派生夹具t0复位，保留SIM_ASSERT_CHK | 新日志无XPM错误，原S-1留证 |
| DB07 | 明确逐帧/安静对端profile，未新增生产流控 | 文档/实际频率和帧buffer引用PASS；生产容量/持续吞吐不关闭 |

静态检查21个可开工工程单元/7个阻塞、17张原生图稿hash均通过；139项回归129 PASS/10 skip。提交范围限UALink新增内容/报告，HIFM tracked无改动。该表的PASS只指本列范围，不能代替未运行的整机事务/物理/CDC/RDC/后仿/真板或正式Core。
