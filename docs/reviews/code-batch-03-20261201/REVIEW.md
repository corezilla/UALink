# C05 READ校验叶子 Fullreview

基线91cbc7f，输入hash见input-manifest.json。单代理复核；本批仅单事务READ，独立期望输入/比较/首错结果，不含多tag scoreboard、pattern生成器、原子bitmap或job管理。

## 发现、建议复核与清单（修改前冻结）

| ID | 级别/位置 | 证据和影响 | 接受的修改 / 验收 |
|---|---|---|---|
| CB3-01 | P2，verification/tb/ualink_read_checker_tb.sv | 已覆盖771种数据案例/参数，但独立checker的未知status、status/error矛盾、错beat、最终缺last及成功前缀后错误等接收分支缺直接负例；不能仅消费C04测试假定本模块也正确 | 补齐独立非法刺激，检查ready不接受、fault隔离和无结果；补边界地址及短上下文参数例；两参数重跑 |
| CB3-02 | P2，rtl/test/README.md容量说明 | 仅列expected/actual RAM各256B，未单列512bit actual_q/expected_q复用流水保持，共128B逻辑寄存；若按512B作为总暂存会低估资源 | 明确RAM512B、流水128B及结果/状态额外，实际映射/取整/吞吐仍待综合；不新增重复缓存 |

不采纳自动清fault/未知事务重试、宽比较直返ready、以serial RX backpressure代替容量预算、绕过prepared提早发请求。它们违反冻结合同。输入捕获/同步期望读、比较/定位、跨beat首错窗口、valid保持和重入清理复核未确认新的功能缺陷；prepared与r字段无组合依赖，父级仍负责唯一发起和tag生命周期。

## 修改后复核

CB3-01/02已修正：独立非法返回/地址/参数负例通过，文档单列128B流水保持，无新增重复缓存。最终全套46项测试通过、0 skip；两参数各771数据案例及负例通过；Verilator --Wall lint无告警、生成器--check、静态合同和git diff --check通过。窗口偏移在首错..min(末字节,首错+7)内，不存在8bit回绕索引；verify=0/错误响应不读未初始化期望；fault不撤已公布结果。未确认新的功能缺陷。Vivado综合/STA/CDC/板卡均NOT_RUN。开发阶段Verilator位宽/未使用信号警告已在本次冻结前修正，无抑制告警；结果对照独立TB字节oracle，不以接收数据反推期望。
