# 100G MRMAC许可生效与继续实施

日期：2026-12-01。本记录补充而不覆盖[之前光口候选报告](OPTICAL_IP_CONFIRMATION_2026-12-01.md)中Design_Linking的历史实测。

用户已选择第一阶段只打通100G光口，并取得MRMAC免费许可。文件安装在a7048既有许可目录；现有Vivado试用许可保留。许可正文、签名和下载文件不进入仓库。

## 本次执行

- 工具/器件：Vivado2025.2，xcvp1502-vsva2785-2MHP-e-S。
- 组合搜索路径包含既有工具试用许可与新MRMAC许可；不更改其他会话的环境或许可文件。
- 新工程：`/home/a7048/ualink-mrmac-full-license-20261201-r1`，重新创建/定制/生成MRMAC3.2；配置GTM、156.25 MHz、1x100GE CAUI-4 Wide；生成前后参数回读。
- 复用仓库`ma_x3_optical_config_probe.tcl`，只移除foreach配置表中的DCMAC条目后运行synth模式；该一次性MRMAC-only探针副本保留于远端`/home/a7048/ualink-ma-x3-p0-20261201/scripts/mrmac_only_license_probe.tcl`，内容hash见证据摘要。未修改公用探针，未引入新集成实现路径。
- 独立OOC，单线程限制；不改HIFM、不操作已有构建/仿真任务、不下载板卡。

结果：**许可状态已从Design_Linking变为Purchased；重新生成与IP独立OOC综合通过，新的非空DCP已验证存在。** Purchased是Vivado报告的授权级别名称，本次许可仍为用户从AMD取得的免费许可。MRMAC许可阻塞已解除，不能据此宣称完整硬件镜像/上板验证通过。

证据：[执行结果](mrmac_license_2026-12-01/result.txt)、[IP状态](mrmac_license_2026-12-01/ip_status.rpt)、[综合与DCP哈希](mrmac_license_2026-12-01/synthesis_evidence.txt)、[摘要](mrmac_license_2026-12-01/confirmation.json)。导出文本仅规范化尾随空白，摘要同时保留下载原文hash。

## 首阶段范围与下一步

100G MRMAC是本阶段独立光口bring-up对象。400G DCMAC不作为本阶段许可或实现门禁，原生UALink PHY与Core承载仍待规范及接口冻结，未自动选Ethernet隧道。这个选择不代表已经完成光口wrapper或GT集成。

生成端口摘录见[实际接口摘录](mrmac_license_2026-12-01/generated_interface_excerpt.txt)：数据由6个64bit接口构成384bit；TX具有tx_axis_tready_0，RX没有对应rx_axis_tready_0端口，tkeep_user是专用11bit字段，不能按48bit逐字节keep直连。摘录仅作接线核对，具体有效字节/错误编码/吞吐语义仍依PG314冻结。IP OOC默认时钟文件不是已实现的板级时钟方案，不把1.5515 ns默认约束直接当作本板运行频率。

下一步先闭合板卡光口GT/pin/refclk、Si5341和module控制映射，再生成含真实GT与时钟复位的最小独立100G工程；按管理状态→GT/PCS环回→固定帧收发/错误统计→CDC与完整帧buffer→DDR/Core的顺序开放。RX不可停顿、TX连续供给、跨域与buffer容量按实际接口计算，保留HIFM基座。厂家所需资料清单见原确认报告第4节。

本次不包括place/route、PDI/bitstream、硬件镜像许可完整检验、GT引脚约束、板级链路/误码/吞吐、原生UALink互通。许可生效与OOC通过不能替代上述验收。
