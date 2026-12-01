# MA-X3光口IP候选核对

本轮按用户确认：MA-X3可构建顶层/BD/构建脚本/基础约束直接复用HIFM，不要求厂家重新交付同一基座，不重复基础验证。HIFM当前没有光口业务，新增IP/GT连接/时钟复位/CDC/缓存/管理仍由本项目实现。

Vivado有光口相关IP，不能将“未选定本项目配置”写成“Vivado没有IP”。AMD官方资料列出：

| 候选 | 用途/边界 | 官方依据 |
|---|---|---|
| MRMAC | 集成100G多速率Ethernet MAC/PCS/FEC，可评估100G口；可选PCS-only/FEC-only不自动证明符合UALink | [PG314](https://docs.amd.com/r/en-US/pg314-versal-mrmac)、[PCS/FEC-only](https://docs.amd.com/r/en-US/pg314-versal-mrmac/PCS-Only-and-FEC-Only) |
| DCMAC | 600G channelized multirate Ethernet，可配置100/200/400G等；用于本板哪一GT/口仍需核对 | [PG369介绍](https://docs.amd.com/r/en-US/dcmac/Introduction)、[Versal Premium资源表](https://www.amd.com/en/products/adaptive-socs-and-fpgas/versal/premium-series.html) |
| DCMAC许可 | 官方提供no-charge许可申请；有IP条目不等于当前机器已装对应许可/可生成 | [Licensing](https://docs.amd.com/r/en-US/pg369-dcmac/Licensing-and-Ordering) |

已在a7048的Vivado2025.2、精确器件xcvp1502-vsva2785-2MHP-e-S上完成MRMAC3.2与DCMAC3.1候选配置生成和IP独立OOC综合；初次两者均为Design_Linking；随后100G MRMAC免费许可已安装并重新生成，Vivado状态变为Purchased，OOC再次通过，见[许可生效报告](../../reports/ma_x3/MRMAC_LICENSE_ACTIVATION_2026-12-01.md)。第一阶段按用户选择只做100G独立光口bring-up，400G及DCMAC许可暂缓。尚未完成引脚绑定、硬件镜像或板级验证。详见[光口实测确认报告](../../reports/ma_x3/OPTICAL_IP_CONFIRMATION_2026-12-01.md)。不能直接用普通Ethernet MAC/PCS通过推断原生UALink PHY已兼容，也未因此决定Ethernet隧道方案。

向厂家询问的重点：现有光口例程/IP配置、端口到GT quad/lane/pin的映射、refclk/模块/I2C与reset连接、已验证的模式/速率。无需预设必须购买第三方光口IP。优先核对Vivado自带IP是否覆盖精确板卡与目标模式；缺少的UALink专有协议仍按正式规范决定。
