# C05单事务READ校验叶子

基线91cbc7f，日期2026-12-01。实现 [ualink_read_checker](../../rtl/test/ualink_read_checker.sv)，冻结端口/周期/资源合同见 [说明](../../rtl/test/README.md)，review见 [第三批fullreview](../../docs/reviews/code-batch-03-20261201/REVIEW.md)。沿用OmniGraffle画布17的校验分支，不引入新协议或HIFM接口。

已实现单事务READ：独立期望先冻结、512bit响应按真实fire收集、逐字节比较且屏蔽尾字节、整笔完成后结果保持、首错最低逻辑偏移及跨beat最多8B窗口/高位零填充。verify=0或非OK响应不虚增verified_bytes。prepared不依赖响应字段，父级在发起前必须预留该槽并等待准备事实。

覆盖TAG_COUNT=1/128，每参数771种数据场景：长度1..256正确值及末字节错误、长度256所有首错偏移、多差异取最低偏移、verify=0、目标错误；另含背压、缺响应、坏期望边界、错tag/beat/错误状态/错误标记、截断/缺last/晚错误、重复响应和结果保持、地址溢出/末合法地址及新上下文隔离。结果由TB独立字节公式/预置破坏位置计算，不用RTL比较结果生成预期。

实际存储expected/actual各256B，加共128B流水保持及状态/结果；实际RAM/FF映射/取整未验证。比较/首错定位分级，输入ready不组合经过宽比较/结果ready；首错窗口逐字节同步取数，不将宽barrel shift放到准入链。暂不承诺线速。

完整多tag scoreboard、READ模式/staged源硬件预取、WRITE工作流验证、ADD64 bitmap/最终值、job计时与管理绑定尚未实现。本批不将C05整体标为完成；只是已有C04响应保持之后可独立测试的READ校验叶子。Vivado综合/时序/CDC/板卡仍NOT_RUN。
