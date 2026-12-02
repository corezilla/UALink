# C37 整工程活动DDR构建入口 fullreview

输入main afa471ca75f98f185b4f7f5cac7fb17cdf3d0ac5，已push核远端。冻结HIFM 0.1.4 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4及C34真实BD/C35原生IP，RTL/约束不改。

FB01 P1：旧C30 runner只检查optical_sources，未覆盖新增DMA且scope仍APP_QUIESCENT。接受新增C34专用构建入口，复用已有builder/真实原HIFM constraints；完整生成三路DDR接线，检查所有source receipt命名空间，未知路径失败，不沿用旧控制物理证据。

FB02 P1：receipt生成时的hash不是输入来源授权。接受冻结HIFM工具/约束和全部本工程消费RTL的local源hash，先与A7048消费树逐项核对；固定part/clock/地址和native donor，不修改HIFM。实际project再次回读审计并保存其sources与顶层。

FB03 P1：先把runner提交到main、push/核远端，打带注释远端候选tag，再从tag干净树生成/综合/布线。候选tag不等于验收；首轮建立实际setup/hold/CDC/DRC及路由基线，不能提前标PASS。失败保留日志和checkpoint，按新census复用HIFM方法，不预载旧2961 LOC或猜新的失败数量。

FB04 P1：NoC/CIPS/DDRMC不默认支持全硬IP网表后仿。接受引用HIFM现有ADR/后仿计划，先完整工程实现，再从同一DCP审查合法PL分区和源→目的实际布线；两角网表/SDF/标签hash必须对应。不能删硬核后声称完整系统后仿，不关闭timing checks或替身化MAC/DDR硬核。正式2.0 DL/PL正文仍待，明确这是工程光口壳与已实现通用模块，不能伪造标准Core。

清单：锁输入→参数/receipt单元负例与Tcl入口检查→静态回归→复核提交push/tag→A7048 fresh构建→实际报告及剩余问题。整机时序和后仿在结果产生前保持NOT_RUN。

## 运行前修改后复核

FB01—04建议复核接受并实现。5项专用测试PASS，51文件local指纹PASS。Tcl完整性不当Vivado执行；runner输出明确REQUIRES_REPORT_REVIEW而非PASS，不自动给STA/CDC/后仿签核。原HIFM/RTL/IP/约束未改，历史receipt未改。scope包含实际活动DDR/光口，正式标准Core仍等待DL/PL正文。静态合同和17幅原图hash另行核对，之后提交push/核远端并锁候选tag再执行实际构建。
