# C20 UPLI单port单通道发送信用叶子

日期2026-12-02；输入基线4db038ec792705da98cf89bcd0a8f1ff876900f0。按fullreview、建议复核、实现、失败修正、修改后验证交付。规范来源Common2.0 §2.6 PDF pp43—44、§2.7.8 p71，来源/hash见[规范清单](../../references/specs/download_manifest.json)。原文和全文提取不入Git。

## 实现与标准边界

新增[RTL](../../rtl/endpoint/ualink_upli_tx_credit.sv)按[冻结合同](../../docs/interfaces/UPLI_TX_CREDIT_CONTRACT.md)实现四VC+共享Pool五bank。初始信用为零、Num+1译为1..4、InitDone连续大于1周期资格确认后冻结各bank容量；资格完成后忽略InitDone变化至reset。同拍返回/发出合并更新，发出只能用旧信用，合法返回无ready反压。非法发出/溢出整组拒绝并sticky fault、保留计数，需要外层隔离已发生副作用。

默认MAX255、Init2只是本叶子包络；计数40bit、初始容量40bit、资格与状态少量寄存，无payload RAM、无DDR/CDC或HIFM接口。Pool不能用于覆盖某VC非法记账；Pool时VC字段忽略。多通道/port由集成侧分别实例化，不能按当前TDM选择器丢掉其他port的合法返信用。

不是完整UPLI连接、整事务WRITE/Atomic准入、标准编码/TL信用/DL或生产RAS；can_issue不是最终Vld。同步高有效rst由外层转义标准接口复位。故障下冻结以供错误隔离，不宣称能够继续正常传输或撤销已发beat。

## 验证与实际修正

- [单元日志](upli_credit_2026-12-02/unit.txt)：4个测试方法通过，MAX1/2/7/255 × Init2/3 × 并行port1/4共16组真实Icarus RTL配置。独立整数事件oracle有手算检查，包含Pool-only、VC-only及混合初始化、1..4返回、毛刺/资格/忽略后续done、同拍更新、空bank不旁路、初始化与运行溢出、fault保持/reset和多port并行。
- 4项受控变异（Num译码、提前初始化、借用同拍新信用、去掉冻结容量检查）全部由同组向量检测失败；不把人为变异当原RTL故障。
- 实际首轮失败：Icarus不接受二维数组目标的fscanf，修正夹具为标量读取；初轮变异上界等于初始化容量，掩盖容量检查删除，修正为MAX255/初始化7以区分两个上界。失败证据与建议复核见[评审记录](../../docs/reviews/upli-credit-20261202/REVIEW.md)。未改DUT绕过失败。
- [回归日志](upli_credit_2026-12-02/suite.txt)：100项，98通过、2项因本机缺真实Vivado/XPM仿真工具SKIP；C11/C12原远端证据不变，本批没有重跑未变化的MRMAC/GTM原生联仿。

## 物理测量

真实a7048 Vivado2025.2、xcvp1502-vsva2785-2MHP-e-S；[可复现Tcl](../../scripts/ma_x3_upli_credit_ooc.tcl)和[注册边界夹具](../../verification/physical/upli_credit_probe.sv)，一个默认实例，250MHz。综合/布局布线和内部setup/hold以[确认记录](upli_credit_2026-12-02/confirmation.json)及原始报告为准。未使用false_path、多周期豁免或异步时钟；所有计账反馈均在受约束的寄存器路径中检查。

外部IO未给输入/输出延迟，故意保持未签核而非假设板级约束。器件速度等级来自现有候选，不能替代封装/实际板卡核验；250MHz只是内部小样目标，不宣称冻结真实UPLI频率。新增代码没有生产调用者，也未集成/更改现有HIFM模块。

实测：setup +0.777ns、hold +0.074ns；DUT107 LUT/83 FF，含边界夹具138 FF；无RAM/DSP，228个可路由net全部已布通、routing errors=0。内部无no_clock/未约束端点。最终DRC检查项0，但OOC明确提示并非全部连接DRC已运行；route driverless警告逐项为12个外部输入及OOC clock，不是悬空内部计账节点。12个输入/43个输出未加IO delay，保留板级未签核状态。没有修改/豁免约束来压住这些警告。
