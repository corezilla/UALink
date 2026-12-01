# MA-X3 第一阶段：资料、现有工程与基础工具核对

日期：2026-12-01，Asia/Hong_Kong。对应 [实施计划 P0](../../docs/operations/MA_X3_DESIGN_IMPLEMENTATION_DEBUG_PLAN.md)。

## 结论与验收边界

资料核对、来源留存、DDR 约束比对、基础自测核心、XSim 仿真及确切 VP1502 的 OOC 综合/布局布线已完成。**完整 P0/M0 尚未验收**：还没有可重建的 MA-X3 板级 top/BD/XDC，也没有本轮 JTAG 器件识别、PDI 下载与板上构建标识/心跳自测结果。

MA-X3 的现有资料足以启动通用模型、RTL 和片内功能开发；不足以直接生成可下载板级镜像或确认原生 UALink 100G/lane。当前缺项不要求等待 FC4 改板。

## 1. 文件与来源核对

只读源目录：`/Users/ben/work/HIFM/firmware/acu-fpga/reference/MA-X3/`。

9 个原始文件已复制到 [厂家资料快照](../../references/vendors/MA-X3/README.md)，保存文件大小、SHA-256、ZIP 成员 hash，并逐文件回读核对一致。原始 HIFM 文件没有修改。

| 材料 | 核对结果 | 不能由此推断的内容 |
|---|---|---|
| 产品用户手册 v1.4 | 修改记录为 2025-03-31；核对规格、前面板、JTAG、时钟图和软件附件名称 | 手册不是完整原理图或 Vivado 工程 |
| 独立 `x3s卡.doc` | 完整器件料号、c2/c3 DDR、CPM 说明 | 正文未给出所有 PCIe/GT 连接 |
| `x3s_readme.zip` | 2 个文件：旧 Word、DDR XDC | 无 RTL、BD、XPR 或工程生成 Tcl |
| `x3s_readme20261109.zip` | 2 个文件：新版 Word、同一 DDR XDC | 不是完整工程压缩包 |
| 新版 Word 的 5 张截图 | 已逐图核对 DDR 组织/时序、PCIe reset MIO、CIPS REF_CLK、QSPI、CPM5 DMA | GUI 截图不能代替可重建 IP 配置与实际板级连接 |
| 四张 HEIC 实物照片 | 标注为 MA-X3；可见前面板两接口及后端电源/JTAG 区域 | 未确认当前 PCB revision、序列号、模块型号及接线 |

新版 Word 中的 PNG 已在生成目录提取，逐块 CRC 与图像解码校验通过后查看，避免只读取文字遗漏配置。两个 ZIP 的 `ddr4.xdc` 均为 53,624 bytes，SHA-256 为 `07e5598ab23ccf0980b782433dc208c5d606eee62c54f7aab78e91c903a15db4`。

检索范围包含 HIFM 的 firmware 目录、相关 DATA 产物及本机 Downloads/Documents 中相关文件名。本轮未找到独立的厂家完整参考工程、完整原理图、光口 XDC 或匹配的驱动/寄存器附件。该结论限于已检索位置，不表示厂家从未提供。

## 2. 平台基线

机器可读记录：[platform_baseline.json](../../fpga/targets/ma_x3/platform_baseline.json)。

| 项目 | 已知内容 | 证据与限制 |
|---|---|---|
| 板卡 | 恒扬数据 / Semptian MA-X3 | 手册与历史照片；当前实物 ID 待登记 |
| FPGA | `xcvp1502-vsva2785-2MHP-e-S` | 厂家 Word；本轮 Vivado part 可用 |
| 首选 DDR | c2/c3，各 64-bit 数据 + 8-bit ECC，3200 MT/s，单 rank | 厂家正文和截图；非本轮 DDR 读写结果 |
| DDR 容量 | 厂家原文各“8 GB”；按 4 颗 x16、每颗 16 Gbit 数据组织推导各 8 GiB | 推导值 8,589,934,592 bytes，不是板测容量；颗粒料号待补 |
| DDR refclk | c2 K26/K25，c3 BL9/BK8，图示 300 MHz | XDC + 手册；不是可直接借用的 PL 业务时钟定义 |
| CPM | 厂家截图为控制器 0/1 各 DMA x8 | 实际选哪个 controller、GT/lane 与当前协商结果待定 |
| PCIe reset/refclk | PMC_MIO24/25；Edge 两路 100 MHz | 截图和时钟图；实际接线仍需等效连接表 |
| PMC/系统时钟 | CIPS REF_CLK 33.333 MHz；手册另示 SYS 100 MHz | 未冻结通用 PL 时钟 pin 和复位极性 |
| 光口参考时钟 | 图示 156.25 MHz | 不等于已知 GT bank、pin 或运行参数 |
| 前面板 | QSFP-DD 400G（8×56G 级 PAM4）；QSFP56 100G（4×25G 级 NRZ） | 模块型号、MGT 映射和现板 106.25G 可用性未确认 |
| 时钟初始化 | HIFM 11-09 记录为厂家既有机制负责 | 历史沟通，未在本轮重新测量；不自行增加初始化程序 |

时钟图与接口说明有不同命名，例如 100G 口在时钟图标为 QSFP28、正文称 QSFP56；作为资料差异保留，以当前实物和完整连接表收敛，不据此擅自改规格。

## 3. DDR XDC 静态审计

只解析有效 `PACKAGE_PIN/get_ports` 行，不执行厂家 XDC。

| 分组 | 有效绑定数 |
|---|---:|
| c0 | 131 |
| c1 | 131 |
| c2 | 130 |
| c3 | 130 |
| 合计 | 522 |

未发现重复 port 声明或同一封装 pin 被多次分配。HIFM 的 `ma_x3_ddr_pins.xdc` 中 260 条 c2/c3 绑定，与本轮从厂家原件解析的 `(pin, port)` 集合完全相等。

完整四组约束的存在不能证明四路均为本次实装配置，更不能直接作为 UALink 约束。后续按实际使用通道选择，不照搬整份 XDC。详细原行号见 [pin 清单](../../references/vendors/MA-X3/snapshot_2026-12-01/ddr_pin_inventory.csv)。

## 4. 现有 HIFM 工程检查与复用范围

GitNexus 查询未返回相关 Tcl 构建流程，故直接检查当前文件，并执行现有只读 board preflight；未据不相关索引命中作推断。未修改 HIFM 源码，也未运行 HIFM 综合/实现。

| 现有文件/组件 | 可参考的内容 | 当前边界 |
|---|---|---|
| `constraints/fc4/ma_x3_provisional.tcl` | 器件 ordering code、DDR 参数、已知时钟及来源 | `part` 仍为空；不是完整物理绑定 |
| `constraints/fc4/ma_x3_ddr_pins.xdc` | 已核对的 c2/c3 DDR 引脚 | 不含光口、完整时钟/复位/板级连接 |
| `tools/vivado/fc4_cips_noc.tcl`、`fc4_ddr_noc.tcl` | CIPS/NoC 配置和构建子图 | 不能视为完整可下载平台 |
| `create_fc4_board.tcl` / `fc4_board_check.tcl` | 缺项检查、真实实现报告及镜像生成流程 | 当前 preflight 在真实工具构建前拒绝不完整输入 |
| FC4 业务/调试模块 | 本地背压、完成语义和诊断的设计参考 | UALink P0 不导入整个 FC4 业务核 |
| 11-10 Vivado trial 报告 | 最小 OOC 后来已取得评估许可并通过 | 旧版初始“无许可”结论已被后续 r2 成功更新 |

本轮 `tclsh .../fc4_board_check.tcl` **退出 2，未通过**，输出 7 项：`part`、`active_pcie_controller`、`pcie_gt_selection`、`external_clock_pins`、`board_top`、`board_bd_tcl`、`board_xdc`。完整结果保存在 [board_check.txt](p0_2026-12-01/board_check.txt)。

其中 ordering code 已知，但完整构建字典中的 `part` 未绑定；不能把此软件配置缺项误报为厂家未提供器件料号。新 UALink OOC 直接采用已确认的确切 part，不修改 HIFM 字典绕过其检查。

HIFM 的 11-10 历史 probe 曾遇到 DDR `MC_INPUT_FREQUENCY0` 期望 300、回读 800 的错误。本轮没有重跑或修复该工程，后续复用其 DDR 子图必须重新验证此问题，不能因为本轮纯逻辑 OOC 成功而视为已解决。

## 5. 当前主机与板卡可见性

2026-12-01 本轮 SSH 已连通 a7048；当前 Linux `7.0.0-44-generic`，内存约 251 GiB，存在 Vivado 2025.2 和 2026.1.1 安装目录。只使用独立目录 `/home/a7048/ualink-ma-x3-p0-20261201/` 执行本轮任务，未终止已有任务。

当前 `lspci -nn` 未列出 Xilinx/10ee FPGA，`lsusb` 未见常见 Xilinx/Digilent/FTDI JTAG 适配器，未见 `/dev/xdma*`、`/dev/qdma*` 或 `/dev/xilinx*`。原始枚举见 [host_inventory.txt](p0_2026-12-01/host_inventory.txt)。

这不证明板卡物理上不存在：未配置的 Endpoint、未上电、不同 VID/PID 或 JTAG 接到其他主机均可能造成该结果。当前实际接入主机、板号和 JTAG 型号仍待确认；未声称已做 JTAG IDCODE 扫描。

## 6. 工具实测结果

独立自测核心为 [ma_x3_smoke.sv](../../fpga/targets/ma_x3/p0/ma_x3_smoke.sv)，提供固定标识 `0x55414c30`、心跳、32×32-bit 小 RAM 自测、sticky failed 和首错地址；不是 DDR 测试，也不含 UALink 协议。构建标识是本轮 smoke 标记，源码身份另由 hash 清单确定。

仿真由 [XSim 入口](../../scripts/ma_x3_p0_sim.sh) 和 [独立检查 testbench](../../verification/tb/ma_x3_p0_smoke_tb.sv) 执行。最终 sim-r3 打印 PASS，仿真时间 4,140 ns，覆盖构建 ID、存储内容、心跳、测试中途复位、内存损坏注入及失败后复位重测。

首次 sim 因 `xelab -mt 1` 非法失败，改为 `-mt off`；sim-r2 因设计模块缺少 timescale 失败，补齐 timescale 后 sim-r3 通过。两次失败记录保留，不覆盖成成功。

初次未设置用户 locale 时 Vivado 启动失败；设置既有 `LOCPATH=/home/a7048/tools/fc4-python/locales` 后 `vivado -version` 正常。未修改系统 locale、工具脚本或 shell 启动文件。当前工具流程显式使用既有评估许可，不复制或展示许可内容。

OOC 由 [独立构建 Tcl](../../scripts/ma_x3_p0_ooc.tcl) 执行，使用确切 part、单线程设置及假定 100 MHz 内部时钟。2026-12-01 11:05:10 完成，进程退出 0，打印 `P0_OOC_PASS` 并写入 `ooc.complete`。当前 Synthesis/Implementation 均成功取得既有许可；不代表 DCMAC 或其他未使用 IP 已获授权。本脚本不生成 PDI，不执行下载或 Flash 更新。

| 本轮结果 | 数值/状态 | 结论边界 |
|---|---|---|
| XSim sim-r3 | PASS，4,140 ns | 基础核心功能；非 UALink 或实板 |
| synth/opt/place/route | 均实际完成 | 仅 smoke 核心 OOC |
| 最终 setup | WNS +8.449 ns，TNS 0 | 假定 100 MHz 内部路径 |
| 最终 hold | WHS +0.040 ns，THS 0 | 内部路径，非板级 I/O |
| 路由 | 62/62 可布线 net 完成，routing errors 0 | OOC 边界不计作板级连接 |
| 资源 | 50 LUT、52 FF；BRAM/URAM 0 | RAM 映射为优化后分布式存储；不能外推 UALink 资源 |
| default DRC | 1 项 RTSTAT-10 Warning：first_bad_address[4:0] 无可布线负载 | 不写成“零告警完整板级 DRC” |
| 边界限制 | 1 个输入无 input delay，39 个输出无 output delay；内部未约束 endpoint 0 | 外部 I/O 时序尚未定义 |

路由另有 OOC 的 rst、clk_BUFG_LOPT_OOC driverless 警告，完整平台仍需真实驱动与约束。本轮未执行独立 CDC/RDC 报告或板级 DRC/镜像验收。原始仿真/工具日志与报告保存在 `build/ma_x3/p0/results/`，其 hash 和远端 DCP 信息见 [证据清单](p0_2026-12-01/evidence_manifest.json)。四份远端执行源码已逐份与本地 SHA-256 对比一致；见 [源码清单](p0_2026-12-01/source_manifest.json) 及 [远端 hash](p0_2026-12-01/remote_source_hashes.txt)。

## 7. 关闭 P0 的剩余动作

| 优先级 | 缺项/动作 | 关闭证据 |
|---|---|---|
| P0 | 确认当前板卡/JTAG 所在主机、板号、PCB revision 和 JTAG 型号 | 实物登记、可访问的硬件服务器和器件识别记录 |
| P0 | 补齐最小平台时钟/复位、CIPS 初始化/debug 接入、top/BD/XDC | 可重建工程；不要求厂家网络转发源码 |
| P0 | 完整镜像构建和 JTAG 下载 | 真实 PDI、板级 DRC/时序报告、下载日志 |
| P0 | 读取自有标识/心跳与自测结果并复位重测 | 板上 BUILD_ID、心跳变化、done/failed 和复测记录 |
| P1，可并行 | 光口等效连接表、模块/线缆型号、GT bank/pin 与参考时钟 | 可复现现有接口例程及通道测试 |
| 协议冻结前 | 取得目标版本正文/profile、勘误和独立对端/VIP 输入 | 正式条款追踪和 feature matrix |

已建立 [项目需求追踪初稿](../../docs/requirements/spec/P0_REQUIREMENTS_TRACE.md)，明确区分已确认的平台事实、项目工程要求和未冻结的协议要求。可重复的基础核心/仿真/OOC 入口见 [MA-X3 平台说明](../../fpga/targets/ma_x3/README.md)。

接入和最小工程需要补齐的内容及执行顺序见 [P0 剩余输入清单](../../docs/requirements/MA_X3_P0_REMAINING_INPUTS.md)。机读验收状态见 [p0_acceptance.json](p0_2026-12-01/p0_acceptance.json)。

本轮没有发消息给厂家、更新 Flash、加载板卡或修改 HIFM。后续若当前实物不在 a7048，应连接实际主机继续核对，不依据猜测强行下载。
