# 余工回复：MA-X3 光口

收到日期：2026-12-02。统一归档原始截图、用户转述文字及工程整理。不是板级绑定或上板通过证明。

- [400G原图](400g_gtm_schematic.jpg)
- [100G原图](100g_gtm_schematic.png)
- [模块控制原图](module_control_schematic.jpg)
- [回复原文（含第二次回复）](REPLIES.md)
- [八口LVCMOS12约束片段](vendor_sideband_iostandard.xdc)（未自动接入工程）
- [原件来源与SHA-256](manifest.json)
- [本批复核](REVIEW.md)
- [剩余问题及不索取例程的处理](PENDING.md)

## 已确认与可读连接

| 内容 | 当前结论 | 依据 |
|---|---|---|
| 100G主机侧 | 4×25G级NRZ | 用户转述及100G图中文字 |
| 400G主机侧 | 8×56G级PAM4；不采用图中4×100G标注配置 | 用户明确转述优先，原图完整保留 |
| 100G GT连接 | GTM bank111、RX/TX lane0..3，对应FIBER_TSC1_RD/TD0..3 | 100G截图目视；未经过封装pin/site核验 |
| 100G参考输入 | Fiber_CLK2经串联电容进入GTM_REFCLK0 bank111 | 100G截图；频率/Si5341来源另见原手册，不能从本图独自推得 |
| 400G GT连接 | 可见bank211/212合计八条收发lane、Fiber_CLK0/1参考输入 | 400G截图局部可读，尚非经复核的完整pin表 |
| 模块控制 | 可见PRESENT0/1、LOS0/1、Fiber_RST0/1、LPMODE0/1 | 第二次回复确认两路上电LPMODE=0、Fiber_RST=1；LOS/PRESENT/LPMODE/Fiber_RST各两路均LVCMOS12，完整pin绑定待本项目核对 |
| 上电配置 | 按余工回复，Si5341和模块不要求额外寄存器初始化；关注LPMODE和RST | 用户转述，不再要求厂家另给Si5341初始化程序 |

既有100G候选为GTM CAUI-4、四条NRZ lane，与新回复方向一致；实际编码线速和模块模式仍按选定IP/对端配置核对；FEC按下文第二次回复落实，25G/56G是等级表述。原手册的156.25MHz信息见[历史报告](../../../../reports/ma_x3/OPTICAL_IP_CONFIRMATION_2026-12-01.md)，新截图补充其连接，不自行更改时钟频率。

红字“VP1202 Not Included”不是本板已装VP1202的证据，不据此改变现有VP1502目标器件。截图不替代完整XDC；只归档厂家明确给定的IOSTANDARD，不猜测pin、极性或控制时序。

软件/硬件沿用HIFM；本资料归档不改变buffer、管理、PCIe和DDR边界，不触碰硬件。

## 后续处理决定

用户说明例程可能需要厂家重新开放版本；当前不索取例程，不把它作为阻塞。本项目基于已生成的AMD例程与通过的100G真实联仿自行完成板级接入，目前无必须继续问厂家的开发阻塞；本项目自行核对pin/site及FEC配置。

## 第二次回复的实施依据

- 两路上电输出：`LPMODE[1:0]=2'b00`、`Fiber_RST[1:0]=2'b11`。这是输出逻辑值，不是FPGA配置前电平/板上拉阻证明，也不是复位脉冲极性/时长定义；本次不新增额外复位脉冲。
- 两路LOS/PRESENT输入、LPMODE/Fiber_RST输出共八口使用LVCMOS12。附带片段只登记IOSTANDARD；不含PACKAGE_PIN，也不自动接入HIFM或Vivado工程。
- 100G 4×25G：厂家测试关闭FEC，当前独立调试先沿用关闭；与真实对端连接时双方匹配，由光口子系统配置，不要求Core识别模块。
- 400G 8×56G：厂家要求FEC开启，并建议使用IP默认。后续实施必须核对选定profile实际默认/配置确为开启，不能把任意IP的bypass默认当成满足；未据此宣称400G已验证。
- 具体模块/线缆型号属于未来选型和互通验证，不作为当前Core/光口设计编码阻塞。
