# 新增接口与引用边界

- [HIFM复用设计](hifm/HIFM_REFERENCE_INDEX.md)：原接口只引用；[资源绑定](hifm/RESOURCE_BINDING.md)只规定新增区域和接线。
- [工程接口目录](UALINK_INTERFACE_CATALOG.json)与[语义合同](P1_INTERNAL_INTERFACES.md)：不是标准UPLI位表。
- [私有HW/SW ABI](SHELL_HW_SW_ABI.md)与[唯一JSON](../../sw/abi/shell_abi_v0_4.json)：新增寄存器/命令/结果。
- [核心诊断视图](P1_DEBUG_REGISTERS.md)：由壳映射，不给Core内置BAR。
- [Buffer/光口协作](BUFFER_AND_OPTICAL_CONTRACT.md)、[时序合同](INTERFACE_TIMING_CONTRACT.md)：新增模块的容量/所有权/流水/CDC门槛。

无新增HIFM底层驱动、管理桥或DDR控制器设计。原服务无法满足需求时先单列接口差异，不在本文自动扩展。

C19已下载规范复核：[标准UPLI与工程边界](UPLI_STANDARD_BOUNDARY.md)、[单port单通道UPLI发送信用叶子合同](UPLI_TX_CREDIT_CONTRACT.md)。它们补充标准适配和下一叶子实现依据，不把已有工程信号表升级为完整UPLI。
