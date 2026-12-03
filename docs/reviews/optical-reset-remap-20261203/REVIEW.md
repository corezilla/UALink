# C44 新增状态同步R脚修正 fullreview

冻结 main 047a1c6540693eeef43b0a0682349b5f4cb1e207；C39完整最终DCP 8e93972f...1adc8，C43 r2 fast/min字节正确但161条$width违规，slow/max也已复现同类违规，原日志保留。实际DCP核对8个状态FF：两组state[0..2]共6个R脚由LUT5/LUT2驱动；state[3]来自协调复位FF，不改。

RR01 P1：新增C25/C31状态译码复用到同步R脚，真实延迟产生窄脉冲。接受引用HIFM fc4_acc_alignment_opt.tcl（SHA cbfa2edfbab1e2bbb2d46efc679af13d843768f3210ac5ac018b4897a3088e74）的原CONTROL_SET_REMAP RESET/opt/GND验证正文，只替换目标作用域为这6个UALink新增FF；方法原文留在HIFM，拒绝关闭width/notifier或改SDF、改原HIFM RTL。

RR02 P1：映射修正使旧DCP/SDF失效。接受从已push注释tag、冻结C39最终DCP与4468个已修hold的位置输入，在新目录执行合法unroute/unplace/property-opt/place/route；逐一核固定capture LOC/BEL保留、全部板级port属性和clock profile不变、6个R脚GND、完整route/DRC/setup/hold/bus-skew，失败不称通过。保留旧DCP原件；功能RTL/原HIFM/许可/IP/时钟/uncertainty不改。

清单：提取方法边界/端点拒绝测试与Tcl结构→commit/push/tag→实际完整物理修正→完整报告复核；新DCP须另外合法导出并冻结新hash/实际cell计数再用同一C43端口oracle进行F_impl和两角。局部静态验证不是物理通过，C43两角失败不可因数据正确豁免。


## 提交前复核与必要验证

方法 loader 对原文件 SHA 和唯一边界检查，只读提取 property/opt/GND 断言正文，不复制或修改 HIFM 方法；开始时结束标记同时匹配 no-acc 分支，已收窄为真实非空结果标记并复测。2项专项通过，覆盖原方法正文执行、GND失败检出、方法篡改拒绝和 Tcl 结构；静态合同通过。六个端点driver/INIT按真实DCP冻结，两个state[3]协调复位FF不进入目标。完整输入源等价51+41和4468条LOC/BEL、全部port/clock及原生三个站点在工具运行时核验。未运行实际opt/place/route，不由mock测试宣称物理通过。生产RTL/HIFM模块零修改。


## 实际运行后复核

b09557b候选已push/tag，从干净tag运行。真实property-opt成功且六R接GND；4468固定capture逐项核对、全port/clock属性及原生站点一致；108602nets fully routed、0路由错误；setup +0.003/hold +0.010ns，TNS/THS和失败端点0；8个bus-skew均MET（最小1.665ns）。DRC规则/数量与C39一致（4+29+1 warning），check_timing类别逐项一致。原文件未覆盖，没有改约束或关闭检查。完整日志与SHA归档，物理任务exit0。

RR03 P2：C39文稿把112项写成constant_clock，实际原始报告是unconstrained_internal_endpoints=112、constant_clock=0。接受修正文稿并保留原始报告，明确112/5/4项及CDC/RDC仍需后续审查，不自动豁免。

新DCP ae8b019fec98c51568687f6259e88499f6bb8f98531a4d06130d2c79751e6668；旧C43时序失败保留。新DCP的功能/两角尚未运行，下一批须冻结新网表及计数再回放，不能将本次STA当作脉宽后仿通过。当前必要物理验证及文稿/指纹复核完成，未运行项单列。
