# C33 fullreview：TX/RX调试管理与组合

输入main 0d1d8b1a36c990ed6ee9f05b8ac6186da279228b已push核远端；HIFM与C25—32原模块不改。冻结UDMA独立身份，实际NoC/原生光口/host下一批接线，标准2.0 Core仍等待适用正文。

编码前建议复核/清单（接受）：
- DM01 P1：配置冻结按引擎，不能全局冻结导致RX arm后无法发送warmup+实际帧。命令检查实际ready并当拍握手，无额外未完成命令队列；拒写可读sticky，不以posted CPU返回当成功。
- DM02 P1：复用C31/C32的所有权/UNKNOWN/consume，CSR不能清fault或强制释放；TX/RX physical base/size静态分区且不交叠，host/PL地址分开引用。
- DM03 P1：GO/结果、部分WSTRB/对齐、独立AW/W与B/R保持均经实际HIFM axil_register；零WSTRB无副作用，非法高位不截断。对照各helper真实握手及计数验证，不造done。
- DM04 P1：输入rst必须同clk同步；实际薄wrapper同步reset作为后续绑定门禁。独立组件局部时序不代替整板，不能新增async普通CE或跨域ready链。
- DM05 P1：app尾计数是本地事实且饱和；首次RX tail resync和进程中断不能靠固定sleep猜测。独立app夹具与真实MRMAC后续组合分别验收，绝不把模型写成真实链路。

验证：实际HIFM来源SHA→CSR/双向数据/错误及变异→100MHz/0.100ns注册边界物理→文档/引用与源hash复核→提交/push/远端一致后下一批。HIFM驱动/API复用、实际原生IP及NoC系统绑定不得用私有假接口替代。

## 修改后复核

DM01—05为编码前接受的约束/风险检查项，不能伪称为已经复现的RTL缺陷。本批按清单新增组合RTL，C25—32、HIFM及原图稿未改。

- DM06 文档精确性：零WSTRB与未知地址的优先级原措辞不清；复核实际解码后明确“不对齐优先DECERR；对齐0WSTRB成功无副作用”。接受以现有RTL规则修正文档，不引入新命令。
- DM07 验证选择器：第一轮两项mutant匹配TX/RX公共字符串两次，测试构建拒绝而非检出DUT。原失败日志保留，改为限定TX/RX条件的唯一匹配后重跑；不将该失败算成RTL缺陷。
- 逐项复查命令和结果所有权：不包含局部reset/clear，UNKNOWN consume不解锁；RX waiting时TX配置/发送/consume独立；CSR posted拒写可读sticky。原生MAC统计/ACK不由此生成。

必要验证的最终结果、物理证据和未运行项见本批报告。独立APP模型不是原生光口，内部注册夹具不是实际NoC/HIFM顶层时序；完整标准Core仍OPEN。

- DM08 P1 物理首轮：`baseline-r1/result.txt`记录setup +3.986ns、hold -0.065ns，不能作为通过。接受先用只读census核对真实端点/余量，再引用冻结HIFM pair-placement方法，仅适配端点白名单与census；不复制算法、不沿用旧LOC、不放松clock uncertainty。出口为最终全部布通、无setup/hold负余量、固定捕获位置逐项核验；原失败基线保留。

DM08 census已确认：641个失败端点全部为同Slice RAMD32→FDRE/D，577个C25 payload捕获与64个原DMA keep捕获，47组、0未知/拒绝端点。捕获输入setup +5.910ns、输出+3.986ns；仅该白名单进入HIFM原算法，输入DCP/map/方法SHA固定，未按旧LOC手写放置。最终route/assignment复核仍为交付门禁。

最终修改后复核：DM01—08在本批范围关闭；功能/10个mutant/136项回归与注册夹具物理通过，setup +3.968ns、hold +0.010ns、641位置保持及全布通；原HIFM与既有RTL未改，图稿hash不变。原生光口/NoC/host/SDF/板卡与正式Core仍未运行，不在本批关闭。11项源码Mac/A7048与8项HIFM源码hash一致；提交push后必须核远端一致才进入下一批。
