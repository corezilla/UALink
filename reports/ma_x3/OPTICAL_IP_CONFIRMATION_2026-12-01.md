# MA-X3 光口 IP 确认报告

日期：2026-12-01。范围：板卡公开手册、现有HIFM源文件只读核对，以及a7048隔离Vivado工程实测。结论：**Vivado自带IP可作为现板光口打通的候选，不需要先假定购买第三方Ethernet IP；逻辑配置/生成/IP独立综合已通过，但硬件许可、板级映射和原生UALink PHY兼容性仍未闭合。** HIFM可构建基座直接复用，不再列为缺少交付。

## 1. 板上物理连接证据

来源：[MA-X3产品用户手册v1.4](../../references/vendors/MA-X3/snapshot_2026-12-01/MA-X3产品用户手册-v1.4.pdf)，SHA-256 `0546545a3ab873d4f27d49c39dd39df6bf62ca394dd2d0971d8c8041ea2fd662`。本次已渲染目视核对PDF第10及23页；页码从1开始。

| 项目 | 手册证据 | 对实现的含义 |
|---|---|---|
| 100G口 | PDF第10页/书页6：QSFP56，NRZ 4×25G | 应按四条NRZ host lane核对，不能因QSFP56名称便配置成2×50G PAM4 |
| 400G口 | 同页：QSFP-DD，PAM4 8×56G等级 | 候选400GAUI-8；400GE对应编码后的53.125 Gb/s每lane，56G是等级，不是400G有效载荷除8 |
| GT与refclk | PDF第23页/书页19：两口均标GTM；400G口两路156.25 MHz，100G口一路156.25 MHz，来自Si5341 | 不能照搬MRMAC默认GTYP/322.265625 MHz；仍须确认三路时钟各自的实际引脚与GT关联 |
| 型号标注差异 | 第23页100G口标QSFP28，第10页标QSFP56 | 本报告保留该差异；由板卡版本、原理图、实装模块确认，不自行更正 |
| 厂商性能 | PDF第29页/书页25列约399/398及99/99 Gb/s | 仅厂商示例数据，本项目没有复现测速或上板 |

手册没有提供完整光口TX/RX BGA pin、GTM dual/channel/site、极性或module控制管脚表。PDF没有可提取的附加寄存器表附件。HIFM基座已由用户确认可构建；本次只读检索未找到可直接复用的光口控制实现，不以此要求重做基座。

## 2. 精确器件实测

环境：a7048，Vivado2025.2，`xcvp1502-vsva2785-2MHP-e-S`。使用现有工具/许可路径，新建独立目录，maxThreads=1；不修改HIFM，不终止现有xsim任务，不执行下载或Flash。

| 候选profile | 显式配置及回读 | 实测状态 |
|---|---|---|
| mrmac_100g_gtm | `xilinx.com:ip:mrmac:3.2`；GTM；156.25 MHz；`1x100GE CAUI-4 Wide` | 创建、生成、r2 IP独立OOC综合成功；r3增加生成前后参数回读守卫并重新生成成功 |
| dcmac_400g_gtm | `xilinx.com:ip:dcmac:3.1`；GTM；156.25 MHz；port0=`400GAUI-8`，port4=`Disabled` | 同上；禁用默认额外200G口，不能原样照搬600G默认配置 |

MRMAC原默认参数是GTYP/322.265625 MHz，和手册光口不符；定制后GTM/156.25被工具接受。候选MRMAC用户接口回读为Independent 384b Non-Segmented，**尚不能把原设计工程边界的512bit/250MHz直接当作IP原生接口**。精确时钟、吞吐、ready/valid、RX不可停顿区间和FEC延迟须在最终IP生成接口与约束中登记。属性转储含未启用模式的旧参数（例如部分GT_CH字段）；不能将这些字段当作当前400GAUI-8实际线速。

400GAUI-8的模式定义参见[AMD PG369 DCMAC配置](https://docs.amd.com/r/3.1-English/pg369-dcmac/DCMAC-Configuration-Tab)。

目录同时存在`gt_quad_base:1.1`、`gt_bridge_ip:1.1`等；目录有GTM相关名字并不证明任意GTM wizard都适合Versal，也不证明已绑定本板GT。

证据层次：

- [r1目录与默认配置](optical_2026-12-01/catalog.txt)：两IP创建成功。原探针曾在空工程调用link_design取site而报错；该步骤不是板卡失败，不能把r1整体视作全部通过。已移除无效步骤，保留原证据。
- [修订目录探针r3](optical_2026-12-01/catalog_r3.txt)：创建成功，明确`SITES: NOT_REQUESTED`。
- [r2配置/生成/综合](optical_2026-12-01/r2/result.txt)、[DCP哈希与许可告警](optical_2026-12-01/r2/dcp_and_license_evidence.txt)：两个DCP实际存在，未复制二进制到仓库。远端目录`/home/a7048/ualink-optical-probe-20261201-r2`。
- [r3回读守卫配置/生成](optical_2026-12-01/r3/result.txt)：generate模式，明确`SYNTH_NOT_REQUESTED`，不重复冒充r3做过综合。
- 各轮properties和ip_status报告保留在同目录（仅清理尾随空白/末尾空行；摘要保留清理前下载字节hash）。[机器可读摘要](optical_2026-12-01/confirmation.json)记录状态与证据hash。

复现：先用Vivado2025.2环境运行 `vivado -mode batch -source scripts/ma_x3_optical_ip_probe.tcl -tclargs <fresh-output-directory>`；定制检查改用`ma_x3_optical_config_probe.tcl`，末尾可选`generate`或`synth`，默认generate。目录必须不存在。应检查逐profile结果文件及IP状态，不能仅据Vivado进程退出0判通过；脚本会保留各profile失败文本以便另一个候选继续核查。

## 3. 实际许可限制

r2和r3的`report_ip_status`将两者标为**Design_Linking**，r2生成时明确告警`mrmac@2025.11`及`dcmac@2025.11`。Synthesis/device许可获得和OOC产出DCP，并不能替代这两个IP的硬件许可。

AMD说明MRMAC和DCMAC随Vivado提供，无额外IP费用，但需生成对应的no-charge license key：[MRMAC许可](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Licensing-and-Ordering)、[DCMAC许可](https://docs.amd.com/r/en-US/dcmac/Licensing-and-Ordering)。引用的在线DCMAC文档当前为3.2，安装实测为3.1；功能配置仍以安装IP回读为准。

[AMD Licensing FAQ](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/licensing-faq.html)明确Design-Linking不能生成含该IP的bitstream。因此当前许可尚不能视为可上板；本次没有尝试PDI/bitstream生成，也没有声称实际遇到镜像生成失败。下一步由许可持有人取得适用版本/主机的mrmac、dcmac免费密钥，安装后刷新许可、**重新生成IP输出产品**并复核状态，再验证硬件镜像；旧netlist可能保留许可标记，参见[AMD 30517](https://adaptivesupport.amd.com/s/article/30517?language=en_US)。本任务未申请许可、接受新协议或读取/上传密钥内容。

## 4. 仍需厂家提供的光口增量资料

以下可以直接作为厂家核对清单；本次没有对外发送。

1. 当前MA-X3 PCB版本的QSFP56、QSFP-DD TX/RX到FPGA BGA pin、GTM dual/channel/site映射，lane顺序及极性；最好提供对应XDC。
2. 三路156.25 MHz光口参考时钟的引脚、GT关联、Si5341输出配置与启动使能步骤，是否需要CPLD/I2C操作。
3. 实测模块/线缆型号、host lane速率与FEC模式；modprsl/reset/lpmode/int/I2C连接和控制方式，以及QSFP28/QSFP56标注差异。
4. 如已有光口测试例程，请提供其`.xci`或IP Tcl、GT/时钟复位连接及光口增量约束；无需重新提供HIFM已具备的PCIe/DDR顶层。

## 5. 对UALink设计和时序的约束

这次证明的是**Ethernet光口候选IP的逻辑可生成性**。普通Ethernet MAC、PCS-only或FEC-only可配置，并不证明其帧边界、FEC交织、训练、编码或线速符合原生UALink；仍须正式规范/profile与一致性向量。本报告没有决定Ethernet隧道协议或新增自动回退路径。工程建议先把100G端口作为独立光口bring-up对象，再扩展400G，但这不等于选定Core承载。

沿用HIFM管理、PCIe/DMA、DDR和驱动。新增wrapper应在IP用户接口边界寄存，收发独立跨域；先仅管理和真实reset/lock状态，之后依次GT/PCS环回、固定帧、RX错误/满压、CDC、整单元buffer，最后才接DDR与Core。各级通过独立时序与拥塞检查后再开放下一层；IP OOC通过不是集成CDC/STA通过。

板上DDR只作可调试的大buffer，不承担光口不可停顿区间的即时吸收。片内RX暂存按实际速率、最长管理/DDR服务间隔、CDC延迟和完整接收单元计算；RX无ready时须始终接收，溢出/CRC/FEC错误按合同整单元丢弃并计数，不能发半单元。TX整单元预取至片内并满足IP连续发送条件后才启动，不能依赖逐拍DDR响应。占用/反压、DDR数据可见性及完成、DDR读响应路由仍保留在硬件边界；后续依据真实IP接口闭合具体容量。

本轮未运行：GT物理绑定、place/route、集成CDC/STA、PDI生成、上板链路/误码/吞吐、原生UALink互通。正式验收仍为OPEN。
