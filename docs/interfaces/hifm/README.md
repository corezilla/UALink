# HIFM 基座上的 UALink 验证业务

当前方案固定复用 HIFM 的寄存器读写/分发、PCIe/DMA、DDR/NoC 和驱动/主机访问库。验证构建先不实例化原业务模块，接独立 UALink 核心、必要业务适配及测试发生/校验逻辑；原业务源码保留。

- [业务替换与复用决定](../../architecture/decisions/ADR_0002_HIFM_BASE_BUSINESS_REPLACEMENT.md)
- [独立 CSR/DDR 区与资源绑定](RESOURCE_BINDING.md)
- [软硬件架构](../../architecture/DEBUG_TEST_SHELL_ARCHITECTURE.md)

本目录不另建基础平台或驱动，也不在未分配前猜测实际基址。

光口子系统由本项目新增实现（HIFM 当前未使用光口），后续与 UALink 一起合入 HIFM，见 [光口职责决定](../../architecture/decisions/ADR_0003_OPTICAL_SUBSYSTEM_OWNERSHIP.md)。

现行复用入口：[HF-01—06引用表](HIFM_REFERENCE_INDEX.md)。本项目只定义新增业务接线与资源，原模块内部设计不在此次修改范围。
