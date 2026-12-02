# UALink FPGA IP Core 预研

本项目以在 FPGA 上实现 UALink IP Core 为目标，研究协议要求、实现可行性、架构、验证与工程实现，并评估未来在 HIFM 中使用的条件。

当前阶段：已完成首轮公开资料研究和 MA-X3 资料/工具核对。按用户决定，基础工程后续由 HIFM 验证，本项目已进入 P1，交付 [详细设计与参考模型](reports/ma_x3/P1_DESIGN_MODEL_2026-12-01.md)。事务模型 21 项测试通过；首期版本已按用户选择固定为[UALink 2.0](docs/architecture/decisions/ADR_0004_PROTOCOL_BASELINE_2_0.md)；Common2.0已取得，DL/PL2.0正文、详细profile、wire codec及标准互通仍未齐备或验收。历史平台证据见 [P0 核对报告](reports/ma_x3/P0_PLATFORM_AUDIT_2026-12-01.md)。

当前建议：优先评估 200G 规范族中的 100G/lane 单端口端点，先验证 PCS/RS/FEC 接口与标准码流，再决定完整 RTL 实现。完整依据见 [FPGA 可行性评估](docs/reviews/feasibility/FPGA_FEASIBILITY_2026-12-01.md)；该建议不代表已经实现或通过互操作验证。

当前开发路径：继续实现不依赖DL/PL2.0正文的HIFM、光口和buffer绑定，以及已有独立Common2.0条款支持的模块。依赖DL/PL2.0格式的协议部分等正文齐备，不使用1.0替代。

交付边界：IP Core 独立；HIFM 基座不变，验证构建暂不实例化原业务。寄存器读写、PCIe/DMA、DDR/NoC 和驱动/访问库全部复用，只增加独立 CSR/DDR 区和 UALink 测试业务，见 [业务替换决定](docs/architecture/decisions/ADR_0002_HIFM_BASE_BUSINESS_REPLACEMENT.md)。外围配套 [FPGA 调试测试壳、既有 HIFM API 绑定、CLI 与自动测试](reports/ma_x3/SHELL_SOFTWARE_HARDWARE_DESIGN_2026-12-01.md)。已补齐软硬件设计和私有 ABI；真实壳 RTL/CLI 尚未实现，驱动沿用 HIFM，不另建。

最新增量：[C28管理/DDR实际绑定](reports/implementation/C28_HIFM_CONTROL_BINDING_2026-12-02.md)完成独立诊断CSR、staged分区、真实HIFM服务及NoC读绑定，BD/NoC编译和控制叶子局部时序通过；[C27光口会话与buffer隔离](reports/implementation/C27_OPTICAL_SESSION_2026-12-02.md)保留其已验证范围。真实光口控制、capture写入、完整job ABI、系统STA和标准Core仍未完成。

图示：[OmniGraffle 统一架构与流程图册](docs/architecture/UALink_System_Architecture_and_Flows.graffle)，共 17 张画布；[PNG 预览与索引](docs/assets/README.md)。后续架构/流程图均维护原生可编辑文件。

接口补充：已完成 [各厂商板内、板间与设备间连接调查](docs/reviews/feasibility/VENDOR_INTERCONNECTS_2026-12-01.md)，找到 OCP OAC v0.9.0 的模块到底板规范及具体连接器资料，并区分 AMD UALoE、原生 UALink 和普通 Ethernet 端口。

实施计划：[MA-X3 上的设计、实现与调试计划](docs/operations/MA_X3_DESIGN_IMPLEMENTATION_DEBUG_PLAN.md)。先完成片内及现有接口上的功能调试，并行核对标准 PHY 条件，不等待 FC4 改板。

## 设计入口与目录

[设计文档总索引](docs/README.md)按HIFM ACU-FPGA组织；[系统总体设计](docs/architecture/UALINK_SYSTEM_DESIGN.md)和[新增模块设计](docs/modules/README.md)为当前入口。HIFM复用设计只引用，不重写或修改原模块内部设计。

```text
UALink/
├── docs/
│   ├── requirements/     # 新增需求、规范状态与平台输入
│   ├── architecture/     # 系统增量、设计决定、OmniGraffle原图
│   ├── modules/          # Core、光口、适配、管理、测试、软件
│   ├── interfaces/       # 工程接口、私有ABI、HIFM引用、buffer/时序
│   ├── verification/     # 模型、RTL、板级与时序验收分开
│   ├── operations/       # 增量实施、目录映射与文档裁剪
│   ├── reviews/          # 研究与设计复核
│   └── assets/           # PNG预览及图稿清单
├── references/           # 原始规范/厂商/公开来源
├── rtl/                  # 计划RTL，非已完成Core
├── models/               # 抽象事务/预算模型
├── verification/         # 测试、向量及仿真环境
├── fpga/                 # 目标器件、约束与IP配置
├── sw/                   # 私有ABI与计划软件
├── scripts/              # 模型/图稿等可复现入口
├── reports/              # 历史检查与验收证据
└── build/                # 本地生成产物
```

## 预研推进顺序

1. 明确目标场景、IP 边界及可获取的规范版本与使用条件。
2. 建立规范条款到需求的追踪，评估 FPGA、PHY、相关 IP 和板级实现的可行性。
3. 根据证据确定首版范围、目标平台、架构与验证验收标准。
4. 完成参考模型、RTL 与模块验证，再开展综合、布局布线和板级验证。
5. 评估互操作条件及 HIFM 集成，记录实际测得的能力与限制。

## 记录约定

- 区分规范要求、厂商声明、设计假设、模型估算与实际测量。
- 规范解读标注版本、条款和来源；未确认内容明确记为待确认。
- 需求使用 `REQ-0001` 等稳定标识，串联设计、测试和验证证据。
- 受限规范与第三方 IP 按其访问及授权条件处理；必要时仅记录链接和获取方式。
- 可复现脚本与关键报告进入版本管理，大型生成产物放入 `build/`。

光口子系统由本项目新增实现（HIFM 当前未使用光口），后续与 UALink 一起合入 HIFM，见 [光口职责决定](docs/architecture/decisions/ADR_0003_OPTICAL_SUBSYSTEM_OWNERSHIP.md)。
