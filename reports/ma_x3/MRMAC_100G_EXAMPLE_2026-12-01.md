# 100G MRMAC完整示例与接口接线确认

日期：2026-12-01。范围：在a7048使用Vivado2025.2、精确器件xcvp1502-vsva2785-2MHP-e-S、新MRMAC正式许可，生成完整AMD示例并开展独立行为环回。现有HIFM工程、运行任务、基座、许可文件均未修改；不执行上板下载。

## 生成结果

原轮目录`/home/a7048/ualink-mrmac-example-20261201-r1`；修订轮`/home/a7048/ualink-mrmac-example-20261201-r2`。两轮完整示例均已生成，修订轮增加前后配置回读及显式Independent 384b Non-Segmented配置。

与之前仅MRMAC core OOC不同，这次实际生成了MRMAC+gtwiz_versal、AXIS clock wizard、MBUFG_GT连接、复位逻辑、帧发生/检查器，以及厂商示例CIPS管理BD。[原轮清单](mrmac_example_2026-12-01/example_inventory.txt)、[修订轮清单](mrmac_example_2026-12-01/r2/example_inventory.txt)、[修订配置](mrmac_example_2026-12-01/r2/mrmac_config.txt)。不将生成物或整套CIPS合入HIFM；管理继续复用HIFM。

从生成XCI核对：GTM-NRZ_Ethernet_25G，4条lane，线速25.78125 Gb/s/lane，refclk156.25 MHz；AXIS clock wizard请求390.625 MHz。详见[提取配置](mrmac_example_2026-12-01/selected_config.txt)。原手册只给25G等级，这次补充了GT实际编码线速；板级pin/site仍未绑定。

## 接口/时序落实

[100G独立调试接口增量](../../docs/interfaces/MRMAC_100G_BRINGUP_CONTRACT.md)记录真实IP/GT/时钟、用户口及初始化顺序。重要边界：

- Independent AXIS为384bit，不把512bit/250MHz工程边界直接连上；6个11bit tkeep_user中低8bit为byte keep，其他位是错误/抢占相关，必须按Non-Segmented语义处理。
- TX有ready，RX无ready；片内整帧缓存和CDC要吸收有界停顿，DDR不能直接逐拍喂TX或作为RX即时FIFO。
- 示例RX有3级重定时；本项目新增边界先局部寄存/验证，实际setup、hold、CDC/RDC和RAM映射仍须分别取证，不能据示例或OOC签核集成。
- 厂商示例引脚大多注释，含默认GT位置/异步时钟例外；不能直接复制成MA-X3光口XDC。
- 示例TB按GT速率设置→复位完成→AXI4-Lite初始化MAC/FEC→RX alignment→发生器发送→统计比较运行。该TB将FEC写0，未证明实际模块/对端所需FEC模式。

依据：[AMD PG314完整示例](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Example-Design-with-GT-Wizard-Subsystem-gtwiz_versal-IP)、[Non-Segmented信号定义](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Non-Segmented-Mode?contentId=URidFCnG2j2wy9xeUFymIw)、本机生成文件。

## 仿真和复核

首轮完整速率运行已到GT复位序列，主动仅停止本任务目录内xsimk以先完成增量smoke；[部分日志](mrmac_example_2026-12-01/full_rate_partial.txt)保留，结果为INTERRUPTED，不是PASS。Vivado父进程仍打印simulation ran for 3 ms及正常返回，再次证明不能据父进程summary判通过。修订脚本显式fast模式使用AMD SIM_SPEED_UP；默认full模式不定义该宏，完整速率仍是独立未通过门禁，真实硬件禁止使用其缩短AM间隔的参数。[AMD加速说明](https://docs.amd.com/r/en-US/pg314-versal-mrmac/Simulation-Speed-Up?contentId=GK8cZUGOR6HHCP2tZIbQFA)。**r3 fast环回通过**：TX/RX均28帧、8,624 B（约8.42 KiB），good计数与total计数相等且非零，RX alignment通过。生产脚本确认PASS及完成标记，输出`MRMAC_EXAMPLE_LOOPBACK_PASS mode=fast`。实际模拟在378,440 ns结束；含编译/elaboration的launch耗时56分47秒，不能把工具打印的“ran for 1 ms”当作实际$finish时刻。证据：[完整仿真日志](mrmac_example_2026-12-01/fast_loopback.txt)、[各轮结果摘录](mrmac_example_2026-12-01/trial_results.txt)、[机器摘要](mrmac_example_2026-12-01/confirmation.json)。该结果验证独立Ethernet基础环回计数，不代表完整payload oracle、Core承载、标准原生UALink或板级通过。不能仅根据编译完成或Vivado退出0称PASS。厂商TB可能$finish报告失败，且仅比较相等会允许零计数；新增脚本要求明确PASS+完成标记，四项收发统计必须非零并相等。首轮xelab默认auto实际启用78线程，修订脚本显式mt_level=8，并复核属性；general.maxThreads不能代替该限制。

脚本：`scripts/ma_x3_mrmac_example.tcl <fresh-output-directory>`由Vivado batch执行；仿真使用`ma_x3_mrmac_example_sim.tcl <generated-example-xpr> ?full|fast?`，默认full，fast必须显式指定。两者不操作硬件。仿真限定实际VP1502与示例TB top，不接受普通HIFM工程当示例。

未运行/未闭合：真实MA-X3光口pin/GT/refclk映射、Si5341/module控制、完整新增wrapper/CDC/整帧buffer、HIFM薄绑定、真实双板、place/route/CDC/STA、PDI、板级误码/吞吐和原生UALink互通。资料需求沿用[光口确认报告§4](OPTICAL_IP_CONFIRMATION_2026-12-01.md#4-仍需厂家提供的光口增量资料)。本轮独立示例不改变Core承载协议仍未选定的状态。

线程复核补充：实际查询2025.2支持auto/off/2/4/8/16/32。r2为off，单线程编译耗时较长，仅中止本任务elaborator；r3修订为固定8线程，仍禁用自动扩展。r2不标仿真通过。

用户确认本地没有光口原理图/XDC/厂家例程，最快次日取得回复。可转发的[厂家核对清单](../../docs/requirements/MA_X3_100G_VENDOR_QUESTIONS.md)已保存，实际板级接线等待资料；独立仿真继续。

模型告警：启动时存在Unisim MMCME5-25 fractional/BANDWIDTH警告，elaboration存在厂商模型位宽及未用端口告警。未屏蔽或改写AMD模型；本轮仅核对功能环回及计数，不能据此称板级时钟/约束或厂商告警全部闭合。真实时钟配置及物理签核仍OPEN。

修改后验证：60项unittest通过（包括Tcl判定函数的空日志、缺完成标记、错误、零流量、X、不相等和total/good不一致负例）；合同/链接/9条metadata基本一致性与ABI生成检查通过。完整review见[本批记录](../../docs/reviews/mrmac-example-20261201/REVIEW.md)。
