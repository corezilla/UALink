# C04代码 Fullreview

基线6b346e2，本批输入hash见input-manifest.json。审查单槽所有权、输入/输出握手、错误与故障后保持、tag/metadata、整笔发布、浅存储/时序边界及测试判据。单代理复核。

## 发现、建议复核与修改清单（修正前冻结）

CB2-01 / P2 / verification/tb/ualink_request_collector_tb.sv、ualink_response_hold_tb.sv：现有长度1..256、早/缺last、错tag、响应尾错和故障后保持测试已通过，但w_error/错误beat_index/ADD64错误BE、返回status/error矛盾/未知status/最终缺last、DATA阶段故障后的既有valid保持分支缺少直接负例；这些字段即使被意外忽略，现有测试可能不失败。这是验证缺口，未确认当前RTL有对应功能错误。

接受建议：补充独立刺激并检查零执行/无部分响应、fault和输出稳定/恰好一次消费；不通过修改预期来迁就实现。不采纳增加自动重同步或超时撤valid。

清单：CB2-01→两份RTL testbench扩展→TAG_COUNT=1/128参数仿真→全套回归、两模块lint、静态/漂移检查→提交push核对。首次开发中TB任务名context与SV关键字冲突，已在进入本次review前改名；记录为编译问题，不称数据通路缺陷。

本批没有完整admission/N槽路由/标准UPLI、目标保护、watchdog或CDC。单槽反压限制和父级tag所有权已明确，不能据此关闭CRV-01/02完整Core验收。rst须协调隔离；fault不撤销已公布合法输出；坏关联保持占用而非猜测退休。原生图册11结构仍适用，无新增架构/流程图。

## 修改后复核

CB2-01新增负例均通过；TAG_COUNT=1/128各完成两模块256种长度与错误/背压测试。全套45项unittest通过、0 skip；两模块Verilator --Wall lint、生成器--check、静态合同检查、git diff --check通过。没有确认新的功能缺陷。本批不声称综合/STA/CDC或板卡通过。
