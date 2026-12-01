# C11 帧CDC与384bit适配 Fullreview

基线及初始代码hash见input-manifest。单代理审查，范围为独立叶子，不解除完整B03门禁、不改HIFM/GT/原生UALink。

| ID | 发现与建议复核 | 接受修改与验证 |
|---|---|---|
| FC-01 P2 | 真实XPM依赖glbl；首轮elaboration实际失败，尚未执行DUT，不能标CDC通过 | 接受：显式编译工具glbl并链接unisims_ver；保留r1错误记录，使用真实XPM重测 |
| FC-02 P1（TB） | 输出ready由posedge内blocking计数驱动，会与DUT握手采样竞争，可能误报/漏报丢拍 | 接受：ready和节奏只在读时钟negedge驱动，监视器仅在posedge采样；重测暂停与满队列 |

FC-03 P2：r2真实XPM elaboration发现模块缺timescale而TB/宏有timescale，无法运行。接受统一仿真时间单位1ns/1ps，不改变硬件；保留r2错误。codec加入同一帧级端到端TB，覆盖真实11bit keep/user边界与坏帧隔离，不用宏替身。

FC-04 P2：追加真实故障注入后，r5复现wr_fault隔离被错误归入“无可用槽”计数，掩盖原因（failure记录保留）。接受：fault单独落入bad/quarantine类别，容量拒绝仍只计no-slot；TX在故障时不准入，RX持续隔离，公共reset后重测恢复。

FC-05 P1：对照AMD UG1353 2025.2的rst端口要求，发现FIFO reset必须与其wr_clk同步；原本直接使用异步置位/同步释放reset，只满足释放条件。r7新增边沿断言实际复现异步FIFO reset（保留失败和exit1）。接受：控制隔离仍异步assert，但FIFO reset经各自写域XPM_CDC_SYNC_RST同步双沿，显式门禁reset/busy；重跑功能和同版双方向物理报告。旧final-r1两项尚未完成的OOC只终止本任务进程，标SUPERSEDED而非通过。

FC-06 P2（验证）：XPM默认只打印overflow/underflow警告，可能未被CI判失败。接受设置EN_SIM_ASSERT_ERR=fatal，脚本同时检查八配置/总PASS且拒绝Fatal/Error，要求新目录以免陈旧日志假通过；不屏蔽普通初始化提示。

FC-07 P2：静态检查仍硬编码6个STARTABLE且只接受旧验收状态，添加已授权C11后实际报错。接受：严格枚举原C01—06+C11，B01—07仍须全部BLOCKED；仅C11允许真实XPM/局部物理状态及对应证据范围。保留修改前失败，不放宽Core或板级准入。

FC-08 P1（测试oracle）：原线性8bit模式对offset每256B、id每256重复；写/读地址位4同时卡住（每16×48=768B别名）时，实际变异DUT竟全部PASS。保留old-oracle-false-pass与复现patch。接受：每8B显式携带32bit帧id和块位置，加入高位id/复位epoch数据；追加读者租用期间禁止写RAM及归还身份断言。要求原DUT新测试PASS，别名变异必须因数据错误FAIL。变异仅在隔离测试副本，不进入生产RTL；复现patch为零上下文，可在隔离副本用git apply --unidiff-zero应用。

FC-09 P2（证据解释）：CDC摘要CDC-26文字与实际端点不符。接受按路径逐项复核：24条CDC-15在两个XPM FIFO内；4条CDC-26为arst→reset首级D/PRE，不称其为FIFO碰撞。读回最终DCP，检查四条复位链每条3级ASYNC_REG与正确时钟、FIFO rst驱动单元为同步链第3级；记录实际startpoint（Vivado all_fanin返回FF时钟/C作为时序起点，并非信号由C引脚输出）。不添加waiver、不宣称整系统CDC/RDC通过。

## 修改清单与修改后复核

FC-01—09全部接受，逐项修改及相应失败/正向证据如上；未扩大到HIFM管理、板级接线或正式UALink协议。复核生产RTL的槽占用、坏帧归还、描述符发布顺序、弹性队列在途计账、末拍归还及复位门禁；保留硬件本地正确性，不引入软件生命周期框架。

- PASS：真实XPM八配置、同版远端unittest、结构化独立oracle、租用期禁止写/归还身份断言；地址别名变异EXPECTED_FAIL（旧oracle FALSE_PASS保留）。
- PASS（限定内部夹具）：RX WNS/WHS +0.248/+0.046ns，TX +0.366/+0.033ns，同版布局后reset拓扑审计。保留28条CDC警告/方向和1条OOC虚拟输出DRC警告/方向，解释及边界见实施报告。
- 工具环境失败：最终补跑首次遗漏a7048的LOCPATH，AMD启动器因locale抛异常，DUT未执行；保留失败日志。恢复已有locale环境后相同源unittest通过，不改RTL掩盖环境错误。
- 本地回归、合同/ABI与提交范围检查见实施证据；本地无Vivado的一项明确SKIP。
- NOT_RUN/OPEN：post-route SDF、真实MRMAC联接、板卡GT/光口、完整Core承载、HIFM薄绑定及全系统CDC/RDC。B01—07保持BLOCKED。
