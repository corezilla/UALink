# P1 详细设计与参考模型交付


更新：当前平台方案按 [ADR-0002](../../docs/architecture/decisions/ADR_0002_HIFM_BASE_BUSINESS_REPLACEMENT.md) 收敛为 HIFM 基座上的业务替换；原 v0.2 PIO portal 等设计已撤销，使用 [v0.3 ABI](../../sw/abi/shell_abi_v0_3.json)。下文历史模型/布局结果不扩大为新接口已实现。

日期：2026-12-01。范围：MA-X3 UALink 端点工程设计与可执行事务模型。按用户明确决定，基础平台验证交给 HIFM，本轮不访问 a7048、不重跑 Vivado、不再等待接板。

后续设计补充：用户明确核心保持独立，并配套软硬件调试测试壳。完整设计见 [壳/驱动/CLI/测试报告](SHELL_SOFTWARE_HARDWARE_DESIGN_2026-12-01.md)。本报告中的 21 项模型结果不扩展为这些新增部分已实现或通过。

## 本轮交付

| 交付物 | 内容 | 状态 |
|---|---|---|
| [端点详细设计](../../docs/architecture/MA_X3_ENDPOINT_DESIGN_P1.md) | 模块划分、资源所有权、事务生命周期、排序、错误与缓冲预算 | 工程草案 v0.1 |
| [内部接口合同](../../docs/interfaces/P1_INTERNAL_INTERFACES.md) | 应用四通道、背压/准入、存储提交、TL/DL/PHY 边界 | 项目内部语义已定义，非标准端口表 |
| [诊断寄存器](../../docs/interfaces/P1_DEBUG_REGISTERS.md) | 控制、状态、首错、跨域快照与统计地址 | 草案，未实现 RTL |
| [事务模型](../../models/endpoint_model.py) | 读、掩码写、ADD64、资源预留、有序交付、重放/故障与 reset | 可执行 |
| [缓冲计算](../../models/buffer_budget.py) | 单方向 100G/时延场景、重放和事务下界、候选存储表 | 可执行估算 |
| [手工向量](../../verification/vectors/p1_transaction_vectors.json) | 掩码写、旧值返回、64-bit 回绕、地址/对齐错误 | 字面量判据，非 wire 向量 |
| [测试与需求映射](../../docs/verification/P1_MODEL_VERIFICATION.md) | REQ-0011—0026、测试覆盖和待补项 | 已建立 |
| [职责决定](../../docs/architecture/decisions/ADR_0001_PLATFORM_VALIDATION_OWNERSHIP.md) | P0 由 HIFM 负责、P1 不再等待基础验证 | 按用户指令执行 |

## 设计中的关键选择

- UPLI/TL 信用、本地事务槽和 DL replay 三种资源分别记账；DL ACK 不作为远端写完成或应用消费的证明。
- 完成出口停顿时继续保留响应容量和 tag，不能让接收成功但未被应用取走的响应覆盖后来的事务。
- 写/原子副作用依赖明确的存储提交事实；重放去重发生在再次触发副作用之前。
- link-down/reset 保守报告未解决事务，目标内存不假定回滚；FPGA 不自行建立通用业务恢复框架。
- 项目 ready/valid 通道经 adapter 映射到标准 UPLI；不把工程应用接口和标准 credit 信号混为一层。

## 实际验证结果

最终执行：

```sh
python3 scripts/run_p1_model.py --report reports/ma_x3/p1_2026-12-01/model_results.json
```

共 **21 个测试方法通过，0 failures、0 errors、0 skipped**。其中随机混合负载使用 8 个固定种子，每种子 200 笔，共 1,600 笔；数据、响应和最终内存与独立 bytearray scoreboard 对账。

定向用例覆盖请求/数据资源原子预留、响应空间不足的回滚、应用背压、tag 生命周期、64 B 计账边界、outstanding 与 replay 窗口独立限制、损坏/丢弃/重复/ACK 丢失、原子不重复生效、响应不重复交付、有序间隙恢复、复位前后提交差异及重试耗尽。

额外检查了一个容易混淆的边界：**应用已消费响应并复用 tag，但旧请求的链路 ACK 仍丢失**。模型验证旧序号的重放不会再次执行原子操作或串到复用 tag 的新事务。

预算场景输出：100 Gbit/s、确认往返 2 μs、余量 2；原始在途 25,000 B，最少 79 个 640 B 重放单元，取 128 个为 80 KiB。候选存储表合计 161.375 KiB；这是表内工程估算，未包含全部实现开销，不是 BRAM 利用率或硬件实测。事务往返若也假设 2 μs、每笔 256 B，则理想下界 98 笔；实际事务和 DL ACK 时延必须分开。

机读结果：[model_results.json](p1_2026-12-01/model_results.json)、[buffer_budget.json](p1_2026-12-01/buffer_budget.json)、[源码清单](p1_2026-12-01/source_manifest.json)、[阶段状态](p1_2026-12-01/acceptance.json)。

## P1 的验收边界

| 项目 | 本轮结论 |
|---|---|
| 可审阅的工程架构、接口、寄存器和预算 | 已交付 |
| 可执行事务模型、独立判据、异常测试 | 已通过本轮测试范围 |
| 正式 UALink profile/mandatory feature matrix | 未冻结 |
| 标准 UPLI 信号/位宽、TL/DL 编码、CRC known-answer | 待正文核对与向量，不计为已通过 |
| 四 VC/pool、线上信用初始化、序号回绕、单侧 reset | 当前模型未实现 |
| 独立厂商 VIP/真实对端 | 未使用 |
| RTL、协议核心 STA、板级流量与标准 PHY | 本轮未执行 |

因此，本轮完成 P1 的工程草案和模型交付，但**尚未达到“全部规范义务均已冻结”的完整 M1 验收**。没有用对象模型替代标准 Flit/CRC，也没有将模型 tick 换算成硬件性能。

## 下一步可直接进入的实现

P2 可先实施 FIFO/资源计数、outstanding、请求/数据组装、本地响应缓存和测试存储适配，再以本轮合同与模型对比。正式 UPLI/TL/DL codec、真实 CRC/重放控制和 PCS/FEC 须在对应条款与独立向量到位后实现。

基础平台证据由 HIFM 提供后，本项目接入时钟/复位、存储完成、管理和物理通道服务，不重新开展平台核对流程。当前设计不要求等 FC4 改板后才能继续功能 RTL。
