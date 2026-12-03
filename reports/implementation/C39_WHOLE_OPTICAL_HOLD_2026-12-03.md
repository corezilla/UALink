# C39 活动光口完整工程物理修复（准备快照及实际结果）

输入C38 cc6df3c8024321f4ad3c5a7669595ff3c6cd2415。[fullreview](../../docs/reviews/optical-hold-repair-20261203/REVIEW.md)。实际失败路径及位置来自C37完整设计/C38 R2 census，4468个RAM捕获/324组及1个POR SRL。

新增纯物理范围适配器，读取并核对HIFM原pair/static-shift工具hash，不复制放置算法；只调整精确endpoint白名单及实际配额，保留0.1ns uncertainty、全部时钟、原RTL/IP/FIFO/基座。原始placed DCP来自C37候选tag，方法从本批候选tag执行；消费缓存前逐项核HIFM51文件和实际41行生成收据，对源树等价性与两份tag分别归属，不把旧综合伪称新源码综合。

4项工具专项PASS，实际地图与重复/缺行/非法BEL/越界/错误层级拒绝均覆盖；静态合同及17原图hash不变。本快照尚未执行物理修复，不记setup/hold通过。提交push/注释tag后A7048 fresh运行，后续原始产物与actual chosen/STA/bus-skew/pins/IP位置逐项审查。

## 运行结果

已从远端注释tag ualink-optical-hold-c39-20261203（261f945d4db99fc8f3dd86d96a5e122b78b2b8eb）执行。41行缓存构建收据/51份HIFM文件均一致；原DCP源仍归C37 tag。HIFM原工具将1条静态SRL转成16个FF，无业务累加器改写；按324组移动4468个捕获寄存器，最终位置全部保持。

完整设计108561/108561可布线nets完成，0 routing errors。setup=0.000ns、hold=+0.010ns、TNS/THS及失败端点均0；setup余量很小，结论限当前冻结约束。8项bus skew均MET，最小余量1.550ns。26板脚/LVCMOS12、GTM X0Y9、REFCLK X0Y18、MRMAC X0Y3核验通过。112既有未约束内部端点与首轮逐项相同（原始check_timing中constant_clock=0，见C44复核更正），无no_clock寄存器；CDC仍5项CDC-10、11项CDC-11及48项CDC-15，未关闭CDC/RDC。

最终DCP SHA256：8e93972f9d0da569ff22a026033acb0d42047b9b64c960bc365f37db6161adc8。已从此DCP重新导出PL子树functional/timing网表和fast/slow SDF；原失败基线的SDF不沿用。导出仍不算仿真通过，后续须端口级功能与SDF验证。CSR build ID仍是原缓存源的88a641249468923e；具体物理版本由上述tag/DCP hash归属。

原HIFM/功能RTL/IP/时钟/uncertainty未改，未添加waiver。下一批先验证最终PL网表功能，再进行合法SDF用例；实际NoC/DDRMC/PCIe/光模块与标准2.0 Core均不由此关闭。标准AM原生组合仍在A7048运行，尚无最终结果。
