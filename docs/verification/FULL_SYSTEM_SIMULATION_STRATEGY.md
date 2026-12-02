# 完整MA-X3/HIFM工程与A7048后仿范围

2026-12-02；按用户要求，完整物理工程必须包括HIFM CIPS/CPM PCIe/DMA、AXI NoC、双DDR/DDRMC、实际时钟/复位、光口MAC/GTM及新增UALink/测试业务，不得使用C20—22注册小样代替整工程。原HIFM业务按既有ADR在验证配置中替换，基座服务复用。后仿执行机器为A7048。

## 真实工具限制与验收矩阵

AMD [UG900 2025.2](https://docs.amd.com/r/2025.2-English/ug900-vivado-logic-simulation/Post-Implementation-Simulation)明确：Versal实现后仿真只支持PL，含NoC/AIE/PS硬块的设计不支持整设计后综合/后实现仿真。因此不能承诺“所有硬IP全部SDF门级后仿”。[UG1388 2025.2](https://docs.amd.com/r/2025.2-English/ug1388-acap-system-integration-validation-methodology/Simulation-Flows)列出按PS、PL及NoC等组件划分的支持模型；NoC行为模型不等价于实际物理路由延迟模型。

|层级|必须包括什么|真正可归属的结论|
|---|---|---|
|完整硬件实现|全部基座硬IP、真实generated clocks、板卡pin/site、新增业务、光口实际IP|全工程综合/place/route与D/CE、setup/hold、CDC/RDC/约束覆盖；非小样|
|PL实现后双角|从上述同一routed DCP取得PL网表、min/max SDF，覆盖源/目的两端及实际连接|仅对应PL的真实延迟采样/协议行为；不能把硬IP内延迟计为已模拟|
|完整平台功能仿真|AMD支持的CIPS/NoC/DDR/MAC/GT功能模型及真实新增RTL、host/peer激励|协议、数据/占用/回收和错误行为；不是硬块门级时序签核|
|硬件板测|真实PCIe枚举、DDR可见性、光口模块/对端与控制|真实设备/对端结果，当前没有该证据|

混合模型是否能共同展开、哪些IP只支持独立功能仿真，必须按实际工具运行验证；本表不假设自动支持任意混合。仅导出叶子cell可能丢掉跨层边界route，不能据此声称已覆盖接口；PL到硬IP边界按完整STA及支持的功能模型另行记录。保留SDF覆盖/未注释和模型限制，禁止把unsupported/blackbox/未跑写成PASS。

## 版本与执行所有权

选HIFM已推送main `8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4`，真实根VERSION为0.1.4，不能采用旧交接文档0.1.3或外层脏工作树0.1.1。UALink及新增构建输入按每批main提交固定；正式完整route/后仿从已推送标签展开，记录两repo提交、工具/IP/XDC/原始输入、routed DCP、PL网表及双角SDF哈希，沿用[HIFM ADR-0003](../../../HIFM/docs/90_decisions/ADR-0003-fc4-post-route-timing-regression.md)。

独立目录，不修改或停止A7048 `ext-closure-r15/DATA/postsim-r1`原有作业，不混用原R15网表为新UALink证据。长仿真严格区分展开中、运行中、失败、超时、完成；测试断言、实际payload/计数/资源恢复闭合后才能判通过。

## 当前集成事实与未完成项

C20—22只证明局部叶子；C23完成源版本冻结、实际器件/GT站点核对与完整HIFM/光口IP准备工作，不称完整顶层已连接/已route。HIFM现有完整CIPS/CPM/NoC/双DDR入口可复用，禁止重复要求用户交付基座。

板载100G来自bank111，GTM_QUAD_X0Y9、refclk M8/M9对应GTM_REFCLK_X0Y18；MRMAC西侧在相邻X0Y6。旧Wide示例不符合相同CR规则；Narrow候选符合[PG314相邻CR规则](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Transceiver-Selection-Rules)，但例程GUI位置参数拒绝目标站点。该拒绝只证明示例自动选址受限，**不能单独证明硬件不可路由**。完整设计须依官方规则落实真实board pin/site并实际place/route；不能把生成例程当物理通过。DCMAC单100G配置已做实际目录探测，只作备用研究，未静默切换现有MAC/CDC接口或要求新许可。

当前必须继续闭合：真实管理窗口版本适配、UALink CSR/DDR资源分配与owner绑定、业务替换顶层及光口硬件wrapper/寄存器初始化/CDC、实际pin约束、完整构建/STA，再进入上述后仿。缺少的标准codec不以自创“UALink帧”或常量ready补齐；未完成业务能力必须明确禁止并保持OPEN。
