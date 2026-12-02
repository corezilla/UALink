# MA-X3 P0 剩余输入与执行清单

日期：2026-12-01。与 [P0 实测报告](../../reports/ma_x3/P0_PLATFORM_AUDIT_2026-12-01.md) 配套。此清单用于继续实施，未向厂家发送消息。

后续用户已决定由 HIFM 验证基础工程，见 [职责决定](../architecture/decisions/ADR_0001_PLATFORM_VALIDATION_OWNERSHIP.md)。下列平台事项作为交接记录保留，不再阻塞或作为 UALink P1 的待执行工作。

## 实物接入信息

需要当前 MA-X3 所在主机/访问入口、PCB revision/板号，以及 JTAG 适配器型号和接入主机。历史记录已有“板卡和 JTAG 收到”，不再将采购或到货作为前提。a7048 当前可访问，但本轮枚举没有确认 FPGA 或常见 JTAG 设备。

接入后先核对手册中的电源、风道、JTAG 跳帽/线序和参考电压，再扫描器件记录 ID；不通过猜测 PCIe BDF 或加载未知镜像查找板卡。

## 最小板级工程所需连接

| 内容 | 接受的最小资料 | 已知部分，不重复索要 |
|---|---|---|
| 可用 PL 时钟与复位 | pin/bank、频率、电平、极性、时钟 buffer 和复位生成来源；或可重建 Tcl/XDC | DDR c2/c3 refclk pin、手册时钟图、CIPS REF_CLK 33.333 MHz |
| CIPS/启动与调试 | 与当前板对应的最小 CIPS 配置、启动模式、生成 PDI 的依赖和 JTAG 加载顺序；可读 smoke 状态的 debug 路径 | 配置截图、现有板卡机制负责初始化的历史说明 |
| PCIe（若作为控制入口） | 实际 controller、GT/lane/refclk/reset 配对、BAR 与 AXI 连接 | 厂家截图为两路 DMA x8，reset 为 PMC_MIO24/25 |
| 光口（可并行，不阻塞片内） | MGT bank/pin、模块主机侧模式、时钟、retimer/gearbox 型号及可重建端口例程 | 一个 400G QSFP-DD、一个 100G QSFP56 的额定说明 |

不要求完整网络转发业务源码；可重建的最小 CIPS/时钟/复位/debug 工程或等效连接表即可开始板级绑定。FPGA 完整料号、c2/c3 DDR 组织和现有 XDC 已取得，不再次笼统列为“全部缺失”。

## 补齐后的验收顺序

1. 登记实物与工具版本，扫描 JTAG 器件并保存结果。
2. 构建最小 board top/BD/XDC，连接已通过仿真的 smoke 核心及真实 debug 访问路径。
3. 运行完整综合/实现，审查板级 DRC、setup/hold 和时钟/复位约束，生成 PDI。
4. 按确认步骤通过 JTAG 加载自有 PDI；不做 Flash 更新。
5. 读取 smoke 标识 `0x55414c30`，确认心跳推进、RAM 自测完成且无错，复位后重复。
6. 保存工具/源文件 hash、PDI hash、下载日志和读回数据，关闭 REQ-0003/0004/0005/0008 的实板部分并验收 M0。

PCIe、DDR 和光口业务验证在对应连接与基础步骤完成后分项开展。当前 OOC 使用假定 100 MHz 时钟，不能直接据此填写实际 pin、时钟约束或下载结果。

2026-12-02：本次向余工同时核对100G和400G光口，统一使用[厂家清单](MA_X3_OPTICAL_VENDOR_QUESTIONS.md)，开发仍先推进100G。
