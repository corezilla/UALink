# MA-X3 平台入口

平台事实和未知项见 [platform_baseline.json](platform_baseline.json)，来源核对见 [P0 报告](../../../reports/ma_x3/P0_PLATFORM_AUDIT_2026-12-01.md)。

`p0/ma_x3_smoke.sv` 是工具/片内功能冒烟核心：固定构建 ID、心跳、32×32-bit 小 RAM 写读自测和首错地址。它尚未绑定 CIPS、板级时钟、复位、VIO 或物理引脚，不是可直接下载的 MA-X3 顶层，不含 UALink 协议。

## 仿真与 OOC 复现

在已加载 Vivado 2025.2 的 Linux shell 中，设置适用的 locale 和许可证环境。所有命令在新建的生成目录执行，避免覆盖旧失败记录：

```sh
task_repo=/path/to/UALink
mkdir -p "$task_repo/build/ma_x3/reproduce"
mkdir "$task_repo/build/ma_x3/reproduce/sim"
cd "$task_repo/build/ma_x3/reproduce/sim"
bash "$task_repo/scripts/ma_x3_p0_sim.sh"
mkdir "$task_repo/build/ma_x3/reproduce/ooc"
cd "$task_repo/build/ma_x3/reproduce/ooc"
vivado -mode batch -nojournal -log vivado.log -source "$task_repo/scripts/ma_x3_p0_ooc.tcl"
```

仿真应打印 `PASS MA-X3 P0 smoke`；OOC 应打印 `P0_OOC_PASS` 并生成 `ooc.complete`。仿真还验证中途复位、失败清除及注入 RAM 损坏后的首错定位。OOC 约束为假定的 100 MHz 输入，仅验证内部逻辑；没有 I/O delay、封装 pin 或标准 PHY 时序结论。

本轮独立执行位置为 a7048 的 `/home/a7048/ualink-ma-x3-p0-20261201/`，没有修改 HIFM 工程或重编其业务逻辑。

## 复用HIFM基座的后续板级验证

1. 核对实物 PCB/序列号、JTAG 型号和接入主机；按手册确认供电、风道、JTAG 跳帽及线序。
2. 读取 JTAG 器件标识并记录；PCIe 枚举缺失不能单独证明板卡不存在。
3. 复用HIFM现有可构建top、BD、基础XDC及管理机制，接入smoke/光口增量；仅补充新增模块的时钟复位、GT及光口约束。
4. 完成完整实现、板级 DRC/时序及镜像生成后，按已核对步骤加载 PDI；本轮没有生成或加载 PDI。
5. 经真实 debug 接口读取 BUILD_ID=`0x55414c30`、心跳和 RAM done/failed，执行复位重测。当前这些是 RTL 信号，尚未承诺寄存器地址或 JTAG VIO 已存在。

HIFM基座已由用户确认具备，不再要求重新交付或重复基础验证。厂家光口例程只用于新增GT/时钟/模块控制参考；当前等待的是[100G光口增量资料](../../../docs/requirements/MA_X3_100G_VENDOR_QUESTIONS.md)。

100G独立示例与复现入口见[实施报告](../../../reports/ma_x3/MRMAC_100G_EXAMPLE_2026-12-01.md)；生成示例不等于已经绑定MA-X3管脚或打通真实光口。
