# C35 fullreview：真实MAC/GTM + DDR组合

输入main bd6bd17970f925c251fbd605b6cc7df385c7fe8f已push核远端。冻结C25—34和HIFM 0.1.4/8b2ec9d。下面为编码前接受的风险/清单，不作为已经复现的缺陷。

- DN01 P1：继续真实MAC/GTM/XPM和HIFM服务，仅16个官方serial integer bridge force，禁止假ready、状态/数据/完成force；真实CSR配置与计数必须读回。
- DN02 P1：source oracle不能从DUT写出值反推，APP TX/RX及DDR每个逻辑字节、padding都与独立源地址/帧头函数对照；比较长度/keep/last，不能只看checksum或PASS文本。
- DN03 P1：RX先arm与warmup一次/epoch；有界第二帧在RX写/fence受阻时必须被C27保持，当前scratch与DDR所有权不因TX结果consume而消失。
- DN04 P1：通过真实MAC soft-reset触发故障，不改C33状态。检查部分帧未发布、UNKNOWN持有、消费不释放/不重开；只协调全epoch reset可清状态。
- DN05 P1：fast/full区别及DDR模型边界必须明确。候选不代表真实NoC/host/DDRMC、整机时序或标准UALink Core；不冒用C30/C33物理证明本组合完整通过。

验证顺序：静态限制force/来源→真实原生组合快仿→字节/计数/反压/故障结果复核→适用变异与必要回归→封存源/原始日志→提交push核远端。full模式另记，未运行就不标通过。

DN06 P2 诊断生命周期说明不充分：C32/C33直接转发原HIFM writer的bytes_sent/bursts_retired，原writer在start_fire而非capture ARM时清零；新capture尚未完整、或非法/源故障时，寄存器可仍为上个writer的值。接受仅明确raw counter口径，禁止将其作为新capture已写入量/释放依据；已知VISIBLE后才按本次writer合同解读。保持原HIFM与所有RTL不变，不新增平行计数器。组合测试在已成功60B后新capture发生真实MAC reset，检查原raw值64/1仍在、而独立DDR模型新W握手增量为0，防止未来host误标。

DN07 P2 新组合DDR模型的地址oracle边界：早期模型用int下标访问memory，而未完整限定64bit AW/fence地址，高地址错误可能别名到低地址数组。接受新增完整物理source/target范围、65bit无溢出burst结束、4KiB边界及精确最后fence地址检查；期望来源是bench已提交的独立地址/长度，不从DUT AW反推。只改验证模型，不改任何功能RTL。早期正在运行的快仿/负例对应旧模型，保留为历史，不充作新增完整地址检查的最终通过；修正版需fresh native run重新验证。

DN07局部验证：提取实际验证模型的三条物理地址条件，以独立固定向量检查合法/32bit别名/40bit别名/65bit溢出/低界和精确fence地址，Icarus验证模型单元PASS；不是MAC/NoC/DUT仿真。pre-DN07两轮已在核对自身PID/cwd后停止（4个自身Vivado/XSim进程），原因是模型验收已补强，未记通过；新r2正例/黄金参考偏移负例已从fresh目录并行重跑。

修改后复核：fresh r2显式fast正例PASS，4个真实MAC好帧、APP RX和DDR逻辑字节1634及padding；AW/W/fence反压下下一帧保持、真实MAC soft-reset后UNKNOWN/部分帧引用保持且消费不恢复。黄金参考偏移负例在91795ns只触发预期RX byte mismatch 0，未报DUT PASS。142项回归132 PASS/10 skip，16个原厂force边界和完整物理地址验证模型单元通过。功能RTL/HIFM/IP参数无修改；没有将未运行NoC/host/新整机物理/full-AM/SDF/真板/Core写成通过。来源及日志封存后提交/push/核远端，再进入下一批。

| 项 | 实际修改/保持 | 修改后验证 |
|---|---|---|
| DN01/05 | 真IP/HIFM客户端、原16 serial force、明确DDR模型/fast范围 | 原始真实模型正例和来源检查PASS；full-AM/NoC/host/新整机时序不关闭 |
| DN02/07 | 独立三处字节与padding、完整物理地址/精确fence | 原生4帧/1634B、黄金地址偏移负例、独立高位别名/溢出向量PASS |
| DN03/04 | 不改功能RTL，直接连实际APP/故障和真实MAC reset | writer/fence反压后下一帧保持，UNKNOWN与部分帧/DDR引用消费后仍保持PASS |
| DN06 | 澄清原writer raw诊断，不重复实现counter | 原生capture-only故障后raw64/1且新W增量0，文档/源规则一致PASS |

源码Mac/A7048及继承/依赖hash核对PASS，静态22工程单元/7阻塞与17图稿hash通过。当前报告限本批范围，未运行项保持明确；提交仅本项目增量，HIFM原文件不修改。
