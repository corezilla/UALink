# 软件配套

软件属于独立 IP Core 外面的调试测试壳，不是协议核的依赖。

- 总架构：[既有 HIFM API 绑定、控制库、CLI 与测试](../docs/architecture/DEBUG_TEST_SHELL_ARCHITECTURE.md)
- ABI：[HW/SW 合同](../docs/interfaces/SHELL_HW_SW_ABI.md)、[机器可读定义](abi/shell_abi_v0_4.json)
- 验证：[端到端测试计划](../docs/verification/SHELL_END_TO_END_TEST_PLAN.md)

拟实现 `platform/`（HIFM 现有 API 的资源绑定）、`libualtest/`（公共控制库）、`ualctl/`（薄 CLI）。复用既有平台驱动，不预设新内核模块、设备节点或 ioctl 编号；不新建寄存器访问、PCIe/DMA 或 DDR 搬运实现。

已实现 [ABI编解码与算术叶子](lib/README.md)，常量由scripts/generate_shell_abi.py生成到Python/C/SV；既有核心Python参考模型保持原范围。尚未实现HIFM API资源绑定、设备控制流程、CLI或完整壳RTL。文档中的命令均为计划接口。

验证构建沿用 HIFM 基座，暂不实例化原业务模块，接 UALink 及测试业务；CSR/DDR 各占独立子区，详见 [ADR-0002](../docs/architecture/decisions/ADR_0002_HIFM_BASE_BUSINESS_REPLACEMENT.md)。
