# HIFM 基座复用设计修订

日期：2026-12-01。范围：设计文档、接口定义和 OmniGraffle 图稿；未修改 HIFM 源码。

验证构建沿用 HIFM 基座，暂不实例化原业务，接入独立 UALink IP Core、必要的业务适配及发流/校验逻辑。原业务源码保留。寄存器访问、PCIe/DMA、DDR、主机驱动和平台服务复用 HIFM。

UALink 使用独立 CSR 子窗口和 DDR 测试区，以基址加相对偏移绑定；实际地址、容量和对齐待 HIFM 集成时分配。撤销尚未实现的独立 PIO portal 与搬运状态机，停止/复位只覆盖 UALink 测试资源。

- [架构决定 ADR-0002](../../docs/architecture/decisions/ADR_0002_HIFM_BASE_BUSINESS_REPLACEMENT.md)
- [资源绑定合同](../../docs/interfaces/hifm/RESOURCE_BINDING.md)
- [ABI v0.3](../../sw/abi/shell_abi_v0_3.json)
- [静态定义检查](shell_architecture_2026-12-01/abi_layout_check_v0_3.json)：地址区间无重叠，描述符/结果覆盖完整，撤销的 PIO 不在活动接口中。
- [OmniGraffle 图册](../../docs/architecture/UALink_System_Architecture_and_Flows.graffle)：九张画布已同步更新并经原生应用打开、保存及导出；新增画布文本尺寸检查通过。

这些检查不代表 RTL、驱动、CLI 或板上验证完成；HIFM 基础工程核对仍由 HIFM 负责。
