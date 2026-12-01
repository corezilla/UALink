# UALink 验证业务的 HIFM 资源绑定

日期：2026-12-01。定义设计合同，不分配实际 HIFM 地址，也不修改 HIFM 工程。

## 1. 固定的平台与可替换业务

同一个 HIFM 基座提供 PCIe/DMA、现有寄存器访问/分发、DDR 控制器/NoC、时钟复位和主机驱动。UALink 验证构建只替换原业务实例及其连接；新增协议核心和少量测试业务逻辑。

主机的设备打开、寄存器读写、DDR 上下传、通知和资源清理都调用现有 HIFM 接口。UALink 的软件绑定只选择资源、换算相对地址并组织测试，不自行 mmap BAR、封装一套新 ioctl 或重新实现 DMA。

## 2. 地址域和转换

| 名称 | 含义 | 当前值 |
|---|---|---|
| UALINK_CSR_BASE | HIFM 管理地址域中的子窗口基址 | 待 HIFM 资源表分配 |
| UALINK_CSR_BYTES | UALink 壳/核心诊断相对窗口 | 候选 8192 B |
| UALINK_DDR_BASE | HIFM 设备 DDR 地址域中的测试区基址 | 待分配 |
| UALINK_DDR_BYTES | 该测试区有效容量 | 待分配 |
| DDR_ALIGNMENT | HIFM 现有映射/搬运要求的对齐 | 沿用平台约束 |
| peer window | 对端自己的地址域/测试区 | 双端各自提供并记录 |

寄存器：`reg_address = UALINK_CSR_BASE + offset`，offset 必须在子窗口内且满足访问宽度/对齐。

本地 DDR：`ddr_address = UALINK_DDR_BASE + local_offset`。先检查 `local_offset <= UALINK_DDR_BYTES`，再检查 `length <= UALINK_DDR_BYTES - local_offset` 及地址加法不溢出，才允许访问。设备 DDR 地址、主机 CPU 指针和 DMA 地址不得混用。

remote_address 是对端声明的测试地址；不能把本机 DDR 基址直接当作对端地址。双端配置分别记录基址、范围和 profile。

## 3. 测试区用途

同一预留 DDR 区内再按配置划分目标数据、staged payload/期望数据和可选的取样预留区，区间互不重叠；首版锁存结果位于 CSR，不承诺完整 READ 回存。具体大小依据 HIFM 分配容量和测试配置决定，不硬编码新的固定 DDR 物理映射。

准备和读回均通过 HIFM 既有内存接口；原方案中 2 KiB PIO portal 与其复制状态机撤销。片内模型可用 RAM 作为 DDR 的仿真替身，核心内部必要的 FIFO/BRAM 保留，但它们不是另一套板级内存平台。

## 4. 收束与后续合并

测试提交、停止和结果只引用本次 UALink 测试区及其请求。已有 HIFM 搬运服务负责其缓冲/完成语义，UALink 根据它返回的完成事实判断自己的任务是否收束；不等待全设备所有 DMA 归零。

合并时只需在 HIFM 统一资源表绑定独立子窗口/DDR 区，并接入同一业务接口。原业务和 UALink 业务日后是否同时实例化属于后续产品配置；当前验证构建先不实例化原业务，保留其源码。

## 5. 最小调试闭环与原有光口

本轮最小硬件增量是 UALink IP Core、其控制/状态寄存器，以及从 HIFM 板上 DDR 划出的 buffer。HIFM 管理通道既能读写 UALink 寄存器，也能通过原有内存访问服务读写该 buffer，用于初始化、发流配置、状态观察和结果校验。DDR buffer 是通过 HIFM 读写服务访问的设备存储，不是另建 CSR 搬运门户。

另一个必需交付是新增光口子系统：`UALink Core ↔ 承载适配/CDC/暂存 ↔ 本项目集成的光口控制器/PCS/FEC/SerDes ↔ 板上光模块/线缆 ↔ 对端`。HIFM 当前未使用光口，不存在可直接复用的 HIFM 光口业务通路。硬件端口利用现板资源，相关控制器/IP 集成、时钟/复位、管理字段及独立收发测试由本项目完成；后续与 Core 一起合入 HIFM。见 [ADR-0003](../../architecture/decisions/ADR_0003_OPTICAL_SUBSYSTEM_OWNERSHIP.md)。管理通道用于控制和读回，光口承载板间测试数据。

实施顺序与出口：

1. 接入寄存器和 DDR buffer：通过 HIFM 管理通道读写寄存器、buffer 首尾和不同偏移，确认范围保护与数据一致性。
2. 接通原有光口：在复用 HIFM 基座的前提下新增光口控制器/IP、专用时钟/复位、CDC、收发暂存与管理状态，先完成独立收发/环回，再接 UALink 背压适配；用近端/远端环回或双板确认双向数据、链路状态和错误计数。此项是新增业务连接验证，不重复基础工程核对。
3. 跑完整闭环：管理通道写入 buffer/配置 → UALink 经光口发出 → 对端接收/访问 DDR → 返回完成 → 管理通道读回 buffer、状态和计数并校验。覆盖双向、连续传输、背压、断链和重连。

原有光口打通是板级调试的必需项。自定义开发承载与标准 UALink PHY 互通分别验收，前者可先推进核心和软件调试。

## 6. Buffer 与光口设计冻结

以 [协作合同](../BUFFER_AND_OPTICAL_CONTRACT.md) 为准。DDR 仅为业务 buffer，不能替代片内信用/replay/CDC 存储；管理访问须遵循区域所有权和可见性，peer-target 授权独立于本地发流状态。光口子系统由本项目新增实现，其 MAC/PCS/PMA 边界与容量预算由本项目冻结后再接通业务；不把管理通道、DDR 或串行 RX 当作可任意背压的接口。
