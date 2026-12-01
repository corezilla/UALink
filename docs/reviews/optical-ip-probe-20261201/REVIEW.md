# 光口IP实测脚本 Fullreview

基线1df2135，输入hash见input-manifest；单代理，复核隔离范围、状态标记、配置一致性与证据边界。

| 发现 | 级别/证据 | 建议复核与修改清单 |
|---|---|---|
| OPF-01 | P2：catalog探针无结构网表却调用link_design取sites，产生可预见错误；不能据complete标记称全部检查通过 | 接受：移除此无效步骤，明确SITES_NOT_REQUESTED；保留r1实际失败文本，不把它覆盖成成功 |
| OPF-02 | P1（证据）：set_property未抛错便标CONFIG_OK，缺回读；定制回调可能改变参数导致错误配置被误标 | 接受：生成前后回读请求参数，数值规范化比较；不一致立即停止该profile并标错误。OOC后检查新鲜DCP存在，不用单纯退出0当硬件就绪 |
| OPF-03 | P2：默认总做OOC不利于重复纯配置核对；catalog许可列不能推导写PDI许可 | 接受：明确generate/synth模式，默认generate；OOC显式请求，仍不声明place/route/bitstream或原生UALink通过 |

原始r1两个IP创建成功；sites步骤失败仅是无网表。r2为精确器件的GTM/156.25配置、生成/OOC，不含真实GT引脚、模块或板级测试。HIFM基座/任务未改，现有xsim进程未终止。新增脚本不包含板卡下载、Flash、全卡实现或下载许可申请动作。

## 文档建议复核与修改清单

OPF-04（P2，一致性）：候选清单仍写“未在精确器件生成”，与新增实测证据冲突。接受更新清单、光口设计及metadata版本和依赖清单；保留selected_optical_IP_config=null，因为候选逻辑验证不等于最终板级承载选定。验收：链接和metadata检查通过，报告明确许可、物理实现、上板、原生协议仍OPEN。报告新增的工程建议仅作为建议，未引入新的传输机制。

## 修改后复核

- OPF-01：修订catalog探针在a7048实际运行，r3两IP创建成功，SITES: NOT_REQUESTED；原始r1失败证据保留。
- OPF-02：r3在Vivado2025.2生成前后回读GTM、156.25和对应模式，两个profile均CONFIG_OK/GENERATE_OK。r2实际OOC成功且两个DCP存在，远端DCP哈希已取回。r3仅generate，综合明确NOT_REQUESTED。新增Tcl守卫负例覆盖错误频率、错误GT、缺属性；这不模拟IP本身或许可。
- OPF-03：默认generate、显式synth；修正注释，不再把OOC当硬件许可验证。report_ip_status与告警实际为Design_Linking；报告结合AMD官方许可说明，不声称已测试PDI失败或已获得可上板许可。
- OPF-04：已更新4个现有文档/metadata文件；新增确认报告与机器可读证据清单。没有改HIFM、Core RTL或驱动。
- 修改后检查：59项unittest全部通过（包含2项本批Tcl脚本测试）；check_design_contracts通过（9条metadata基本一致性、17画布hash、399个仓库链接）；generate_shell_abi.py --check通过；git diff --check通过。首次staged diff检查发现工具导出文本的尾随空白，已仅规范化空白并在摘要保留下载原文hash，之后通过；初次链接检查在confirmation.json尚未创建时失败，补齐真实摘要后通过；未将该中间失败写成通过。
- 二次自审核对报告与原始配置/许可/DCP证据、范围及未运行项，未发现新的必须修正项。本轮为单代理review，不声称独立同行审批或外部STD完整合规。

未运行/未闭合：真实板级pinout、GT/clock放置布线、集成CDC/STA、PDI/bitstream、光口模块控制、链路误码/吞吐、原生UALink profile兼容性。独立OOC成功不放行这些门禁。
