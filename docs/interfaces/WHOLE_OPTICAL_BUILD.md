# 完整HIFM光口工程构建与后仿边界

C37沿用C34真实顶层：HIFM 0.1.4 CPM/双PCIe、NoC/双DDR、C28诊断、C30 MRMAC/GTM/C27、C33/C34活动DDR TX/RX与新增CSR。基座业务模块不实例化；原HIFM源码不改。正式UALink2.0 DL/PL正文仍未取得，不能将此100G工程壳称作完整标准Core；已有Common叶子的局部通过也不代表标准链路。

入口 `scripts/ma_x3_optical_dma_full_build.tcl` 接收冻结HIFM、原生IP目录、原厂example源、fresh输出和带注释候选tag。先核干净源码HEAD/tag、51份HIFM消费RTL/工具/约束输入，再复用C34 builder重新生成实际工程并审核完整dma_sources命名空间。保存地址/build、输入指纹和compile-order清单，然后完整综合、继承原HIFM约束与光口板脚约束、place/route、输出DCP及setup/hold/CDC/DRC/约束覆盖报告。

输出目录在tag源码树之外；原IP不落入项目源码树。候选tag先push并核远端解引用，A7048从该tag干净工作树执行。版本归属使用HIFM VERSION=0.1.4、完整HIFM commit、UALink tag与commit；raw工具日志保留真实服务器时间。tag不是稳定验收。综合成功、NoC compiler成功或route完成均不能替代实际STA/CDC/RDC审查；首轮setup/hold不通过保留失败DCP，再按实际census调用HIFM既有时序方法，仅适配当前端点范围，不复制旧LOC/调低uncertainty/加豁免。

后仿遵循[HIFM ADR-0003](../../../HIFM/DATA/hifm-system-main/docs/90_decisions/ADR-0003-fc4-post-route-timing-regression.md)及[PL后仿计划](../../../HIFM/DATA/hifm-system-main/firmware/acu-fpga/docs/verification/FC4_PL_POST_IMPLEMENTATION_SIMULATION_PLAN_20261110.md)。先审查实际工具可合法导出的PL分区，保留源到目的真实布线；同一最终DCP导出网表与快/慢角SDF，并逐项记录hash、标注绑定/覆盖与测试结论。CIPS/NoC/DDRMC的训练/初始化与实物接口不默认支持全硬IP时序网表仿真；不得删除后冒称完整系统后仿。原生行为联仿、RTL、网表功能、SDF时序及板卡结果分别记录。没有实际导出/执行之前统一NOT_RUN。
