# C35 真实MRMAC/GTM与DDR引擎组合

输入main bd6bd17970f925c251fbd605b6cc7df385c7fe8f，已push核远端。[合同](../../docs/interfaces/OPTICAL_DMA_NATIVE_COSIM.md)、[fullreview](../../docs/reviews/optical-dma-native-20261202/REVIEW.md)。全部功能RTL、HIFM与原生IP配置保持冻结，仅新增真实原生组合testbench/runner/黄金参考负例，并澄清原writer raw计数的生命周期。

显式fast模式（SIM_SPEED_UP缩短AM，其他真实MAC/GTM/XPM/HIFM服务保留）通过：117360ns仿真完成，XSim CPU 948530ms。只有原厂16个integer serial bridge force，无MAC/ready/数据/完成force。真实MAC寄存器初始化和MODE/TX/RX/FEC回读、实际GT done与POR监测、真实统计均保留。

4个原生帧全部为好帧：60B warmup、60B实际帧、1514B帧和下一60B帧；C27仅首尾resync一次。APP RX与DDR逐字节校验1634B（含以太测试头，非UALink payload），并检查每次向上64B取整后的全部padding。TX APP也按独立已知源地址检查keep/last/字节。1514B跨源4KiB/chunk读取；RX写者AW/W受阻时下一帧由真实C27保持，解除写阻塞后fence R仍被故意延迟，未提前VISIBLE；完成后依次交接，scratch未被覆盖。

最后对真实MAC做soft-reset，触发C31/C32 UNKNOWN和C27未发布帧引用保持；consume不释放目标/源、不重开epoch，后续GO/START被拒绝。新capture尚未writer start时原W/B raw诊断仍64/1，而独立模型本次W握手增量为0；已明确不能将旧raw计数归因于新tag或用作释放依据。

黄金参考负例只将RX期望源地址加1，数据/配置/真实IP均不改：91795ns在RX第0字节触发唯一预期Fatal，未报DUT PASS（CPU 651890ms）。新模型还在任何int数组下标前检查完整64bit地址、65bit burst结束/4KiB和精确fence地址；独立固定向量验证32/40bit别名、溢出及上下界均被拒绝。pre-DN07旧模型两轮在核对自身PID/cwd后停止并保留记录，未算通过；最终证据来自fresh r2。

本批142项本地回归132 PASS、10 skip。真实原生正例与黄金参考负例分别留原始console/sim日志；原有Clock Wizard fractional BANDWIDTH模型warning保留，不关闭XPM检查。标准AM full模式本批尚未运行，不沿用C30的60B full结果冒称本组合full通过。

未运行：实际NoC/DDRMC/PCIe事务、host设备访问、本新整机STA/CDC/RDC/SDF、板卡互通、持续100G RX、UALink2.0完整Core。这里DDR是明确AXI memory模型；真实HIFM客户端和MAC/GTM不替换，不能把此组合称作全硬IP系统后仿。
