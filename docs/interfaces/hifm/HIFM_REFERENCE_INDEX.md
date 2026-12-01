# HIFM 复用设计引用与新增连接边界

日期：2026-12-01。本文只记录引用与接入边界，不重新定义 HIFM 原模块。原文的版本/草案/实现状态照原文理解；进入集成时绑定 HIFM 交付版本，不能将历史候选端口自动视为当前接口。

| 引用 ID | 原设计/入口 | UALink 使用范围 | 本项目新增；原模块内部变更 |
|---|---|---|---|
| HF-01 | [FC4 总体设计](../../../../HIFM/firmware/acu-fpga/docs/architecture/ACU_FPGA_DESIGN_FC4.md) | 基座模块关系、平台边界 | 顶层将原业务实例暂时替换为UALink验证业务；内部不修改 |
| HF-02 | [RegBank 设计](../../../../HIFM/firmware/acu-fpga/docs/modules/fc4/FC4_REGBANK_DESIGN.md)、[现有寄存器接口](../../../../HIFM/firmware/acu-fpga/docs/interfaces/ACU_FPGA_REGISTER_INTERFACE.md) | 既有访问/分发/应答机制 | 只增加UALink字段与子窗口映射；不另实现管理桥/读写引擎 |
| HF-03 | [IO/CP 设计](../../../../HIFM/firmware/acu-fpga/docs/modules/fc4/FC4_IO_CP_DESIGN.md)、[平台绑定](../../../../HIFM/firmware/acu-fpga/docs/interfaces/FC4_PLATFORM_BINDING_V0_1.md) | DMA、完成/可见性、低频控制和既有访问合同 | 新业务适配只消费既有服务；不改变原DMA/驱动语义 |
| HF-04 | [板级连接与DDR端口](../../../../HIFM/firmware/acu-fpga/docs/interfaces/FC4_BOARD_CONNECTION_PLAN_20261109.md) | NoC/DDR业务口与板级资源描述 | 划定buffer区并连接既有业务接口；不设计新DDRMC/NoC或改原仲裁 |
| HF-05 | [板级调试入口](../../../../HIFM/firmware/acu-fpga/tools/board_debug/README.md) | 现有主机访问与调试资产 | 新UALink命令/测试仅转发现有API；具体绑定需按交付版本核对 |
| HF-06 | [FC4时序经验](../../../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/FC4_TIMING_LESSONS_2026-12-01.md)、[逐级开放方法](../../../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/INCREMENTAL_TIMING_BRINGUP.md) | 分阶段构建/时序收敛方法 | U0—U6作用于新增逻辑；不重做HIFM基础核对 |

上述链接以 UALink/HIFM 同级工作区为定位方式；交付/合入时改为接收仓库内路径并固定版本，不复制HIFM源码/设计作为UALink的第二权威版本。

## 允许的集成增量

- 顶层业务实例与连线、CSR地址映射/字段注册、DDR资源区和业务端口绑定。
- UALink新增模块及光口新增IP/约束/专用时钟复位接入既有构建入口。
- 既有软件接口之上的资源绑定、UALink命令与回归入口。

当前不计划修改原PCIe、DMA、DDRMC/NoC、驱动、管理访问引擎及原业务模块内部设计。若新增模块无法通过已有服务表达权限、完成或接纳需求，先保持该功能未开放并记录 OI-04/05；不得默认扩展原模块接口或重做平台。确需原模块变更时单独形成影响说明和设计决定，再纳入后续范围。

## 地址预算与接口差异不得隐式扩大原设计

UALink的8 KiB CSR是逻辑视图预算，不代表HIFM现有连续BAR空间已分配。历史平台绑定中的4 KiB窗口与当前交付版本须区分。应按HIFM既有地址/分组访问机制绑定，必要时缩减或分组投影视图；不得默认扩大BAR、增加新管理引擎或修改原访问协议。若无法容纳，OI-05保持未关闭，单列实际差异。
