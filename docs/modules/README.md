# UALink 新增模块设计

只定义新增Core、光口、业务适配与调试测试。HIFM原有模块引用 [HF索引](../interfaces/hifm/HIFM_REFERENCE_INDEX.md)，不在这里重写。

| 编号 | 模块设计 | 新增范围 | 图册画布 |
|---|---|---|---:|
| M01 | [应用准入/UPLI](endpoint/UALINK_APP_ADMISSION_DESIGN.md) | 本地资源、组装、响应保持及标准接口适配边界 | 11 |
| M02 | [TL](endpoint/UALINK_TL_DESIGN.md) | 关联/信用/排序/codec | 12 |
| M03 | [DL/replay](endpoint/UALINK_DL_REPLAY_DESIGN.md) | 完整性、序号、控制与重放 | 13 |
| M04 | [DDR buffer适配](platform/UALINK_DDR_BUFFER_DESIGN.md) | 静态区权限、staged预取、target与完成路由 | 14 |
| M05 | [光口子系统](platform/UALINK_OPTICAL_DESIGN.md) | 新IP/控制/CDC/收发暂存/专用初始化 | 15 |
| M06 | [管理增量](platform/UALINK_MANAGEMENT_DESIGN.md) | 新字段、mailbox、结果、快照 | 16 |
| M07 | [测试引擎](test/UALINK_TEST_ENGINE_DESIGN.md) | 有限发流、独立校验、故障与停止 | 17 |
| M08 | [主机库/CLI/runner](host/UALINK_HOST_TEST_DESIGN.md) | 既有HIFM API之上的新增流程 | 05 |

FPGA模块均按HIFM十二章结构，含端口、存储、私有状态、逐拍动作和周期例子；软件按十五章。当前为Draft，缺失标准/光口/真实HIFM绑定的项以OI标明，不代表已批准编码。系统入口见 [总体设计](../architecture/UALINK_SYSTEM_DESIGN.md)，机器索引见 [module_design_index.json](module_design_index.json)。

编码开工范围以 [编码准入](../operations/CODING_READINESS.md) 为准，完整模块不因叶子开工而视为冻结。
