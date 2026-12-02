# MA-X3 100G MRMAC独立调试接口增量

日期：2026-12-01。状态：逻辑示例生成与仿真取证阶段，非板级冻结。父设计：[光口设计](../modules/platform/UALINK_OPTICAL_DESIGN.md)。本合同只冻结已核对的100G候选接口；不定义UALink wire format，不复制HIFM管理/PCIe/DDR实现。

## 1. 已生成的真实IP与时钟

| 边界 | 实际生成结果 | 集成约束 |
|---|---|---|
| MAC | MRMAC3.2，1x100GE CAUI-4 Wide，Independent 384b Non-Segmented | 仅port0有效；不改成segmented解释同名tkeep_user |
| GT | gtwiz_versal1.0，GTM-NRZ_Ethernet_25G，4条lane；25.78125 Gb/s/lane | 真实MA-X3 GT site/pin与极性尚OPEN，不套示例LOC |
| GT参考 | 156.25 MHz | 来自板上Si5341；具体refclk引脚/输出使能待映射 |
| 独立AXIS | 示例clk_wizard输入100 MHz、请求输出390.625 MHz | 与GT core/SerDes时钟分开；这不是MA-X3已实现频率或时序签核 |
| GT用户时钟 | 示例GTM PROGDIV请求644.531 MHz级，MBUFG_GT分发core/alt_serdes时钟 | 精确频率/复位依生成GT关系，不用OOC默认时钟代替，不从AXIS clock反推 |
| 管理 | 示例AXI4-Lite初始化；实现示例另带CIPS/GPIO/SmartConnect | 移植时使用HIFM既有管理服务连接新增寄存器窗口，不合入示例CIPS或照搬其绝对地址 |

生成配置证据在[实测目录](../../reports/ma_x3/mrmac_example_2026-12-01/selected_config.txt)。AMD对该示例的连接说明见[PG314](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Example-Design-with-GT-Wizard-Subsystem-gtwiz_versal-IP)。

## 2. Non-Segmented用户数据口

每方向6×64bit数据组成384bit，以word0为最低64bit；每个word有11bit tkeep_user。低8bit是相应8字节keep，第8bit为ERR，第9/10bit为preempt/resume；本阶段不启用preemption，不将未使用能力当作实现。tlast/valid/ready归port0。最终wrapper还须按PG314校核错误合并、合法末拍和FCS是否包含在帧长度中的配置。

| TX | RX |
|---|---|
| tvalid且tready才消费当前拍；ready低期间data/keep/last等保持 | 无tready输入，不能因Core/DDR阻塞让IP“等一等” |
| 非末拍给完整有效数据；末拍按从LSB起连续有效字节，不接稀疏BE | 只有收完末拍并检查ERR/长度才发布整帧；错误或溢出隔离整帧并计数 |
| 整帧片内可发且满足IP发送合同后启动；DDR不逐拍供给MAC | 接收中的帧空间必须预留；即使丢弃也持续消费至帧结束，不向Core泄漏半帧 |

依据：[PG314 Non-Segmented信号定义](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Non-Segmented-Mode?contentId=URidFCnG2j2wy9xeUFymIw)。不要误用相同标题的segmented信号页。384×390.625 MHz=150 Gbit/s仅总线理想容量，不能据此发布100G payload线速。

## 3. 初始化与逐级开放

复用生成示例的真实顺序：设置GT速率/配置→请求GT复位→等待GT reset_done→通过AXI4-Lite初始化MAC速率/FEC/收发→检查RX对齐→允许测试发生器启动。示例TB显式将FEC配置寄存器写0；该环回模式的结果不能外推到需要FEC的真实模块/对端。

真实新增控制按状态握手/轮询并设有界超时；厂商测试台的300 μs加速对齐等待仅是仿真测试写法，不复制为真实控制器的固定等待策略。

实施增量按以下出口逐级开放：

1. 管理/状态：实际reset_done、锁定、RX alignment、首错与超时可观察，ENABLE不是link_ready。
2. GT/PCS/MAC环回：非零TX/RX帧与byte统计一致；仿真通过和真板通过分列。
3. 新增固定帧源/检查器：再验证坏帧、短尾、超长、重置中断，先留在光口用户域。
4. 跨域整帧buffer：用真实输入速率和有界在途量定容量，登记每个存储的写/读域、commit/release和延迟。
5. DDR/Core：消费既有HIFM数据可见性/完成合同；Core承载协议冻结后再接线。

按[HIFM逐级开放合同](../../../HIFM/firmware/acu-fpga/docs/operations/timing-closure/INCREMENTAL_TIMING_BRINGUP.md)验证；新wrapper的IP边界先寄存，ready链要切断，不能把390.625 MHz控制/地址/CE跨大量模块组合贯穿。setup、hold、CDC/RDC分别留证。示例RX有3级重定时，可作为阅读依据，不能据此宣称新设计已收敛。

## 4. Buffer仍需闭合的参数

本阶段选100G不等于已确定M_UNIT/MTU或Core承载。每1 μs名义100 Gbit/s为12,500 B（约12.21 KiB），无界DDR停顿不能靠有限FIFO吸收。片内RX须覆盖已承诺到达量、控制反应尾流、不可暂停帧余量与CDC余量，互不重计；不以旧2×640B算例替代。双时钟FIFO实际RAM、读延迟和满压策略未完成前不开放持续业务。

GT/refclk封装pin/site及模块侧IO绑定核验、独立新增CSR资源分配、正式Core帧/CDC容量、完整HIFM集成和Core承载仍OPEN；已确认的上电/IO电平和FEC原则见§5，模块选型/对端互通属于后续实板验证。此处不生成猜测的XDC，不采用示例宽泛clock_groups掩盖实际跨域路径。

## 5. 余工回复补充（2026-12-02）

[统一归档](../../references/vendors/MA-X3/yu_reply_2026-12-02/README.md)含三张原理图及用户转述：100G为4×25G NRZ，400G为8×56G级PAM4；100G图可读GTM bank111及Fiber_CLK2参考输入。Si5341和模块不要求额外寄存器初始化，新增控制只需落实RST/LPMODE等实际管脚；第二次回复已确认两路上电LPMODE=0、Fiber_RST=1及八个IO均LVCMOS12；具体pin/site由本项目继续核对，不新增额外复位脉冲。该图不等于封装pin/site/XDC已验证，也不外推示例FEC配置到实物。

不要求厂家为提供例程重新开放工程版本；以已有AMD生成例程和本项目C16真实联仿为基础自行接板，只补必要参数。原§1的候选频率及§3的状态握手、超时和逐级开放要求继续有效。

第二次回复补齐FEC原则：100G 4×25G厂家测试未开FEC，本项目独立调试先沿用关闭；以后与真实对端匹配。400G 8×56G要求开启FEC，后续400G实施核对所选profile的默认/实际配置确为开启，不以“IP支持/默认”替代回读验证。八条LVCMOS12约束原文及独立片段见统一归档，未自动接入工程。模块/对端/FEC和RST/LPMODE均归底层光口子系统管理，对Core屏蔽；当前无额外必须问余工的阻塞项。
