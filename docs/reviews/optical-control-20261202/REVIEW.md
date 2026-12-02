# C29 fullreview：真实光口控制

冻结222a282（已push且核对远端）。HIFM源不修改，C28诊断银行保留；新增真实光口模块/管理绑定。

- OC01 P1：MAC/GT原生AXI-Lite没有WSTRB，直接舍弃会扩大部分写。接受HIFM注册级后的整字guard；部分写拒绝、零strb无副作用、AW/W独立保持。真实端口fixture/错误变异验证，后接原生模型。
- OC02 P1：IP轴时钟、用户reset/Core reset和aligned不可用假ready替代。接受原生wrapper导出并分别同步/快照；初始化配置/回读使用实际生成同版供体。无MAC层force。
- OC03 P1：例程GT8/ref16不等于板上bank111/GT9/ref18。接受真实管脚/GT子IP配置与物理约束验证；不强制无效的例程GUI枚举，不waive placement错误。
- OC04 P1：例程ClockWizard fractional BANDWIDTH=LOW有真实primitive warning。先检查实际配置/官方限制，再修正生成配置并回归；不能直接删warning或修改仿真模型。
- OC05：模块LPMODE/RST默认沿余工0/1，PRESENT/LOS保留原始电平，不猜active polarity；RX不可暂停，沿用整帧buffer。

清单：冻结guard/管理窗口→真实XPM+HIFM寄存级验证→实际MAC/GTM绑定和初始化→真实模型/BD验证及接口时序检查→post-review/提交/push。尚缺2.0 DL/PL编码不在本批填空。

OC04建议复核修订（真实最小复现已通过）：不改变合法LOW配置。Vivado2025.2 MMCME5.v中BANDWIDTH_REG为72bit字符串寄存器，BANDWIDTH_LOW为数值枚举1，而fraction warning条件直接比较二者；后续fraction GetMultVal实际使用数值LOW。原生Clocking Wizard实测100个周期均2560ps，层级读取确认实际参数LOW、上述比较条件仍误触发，未force/修改模型。官方[AM003 fractional说明](https://docs.amd.com/r/en-US/am003-versal-clocking-resources/Using-Fractional-Divide)说明Clocking Wizard自动设置fraction所需配置；保留原始warning并记录模型源hash，不以改OPTIMIZED或删告警“修好”。当前仅关闭“未查明配置”的疑点，完整物理clock DRC仍须运行。

OC06 P1（建议复核后补充）：无限直通原生AXI-Lite可能让相同PCIe/NoC请求顺序下的后续健康读取长期阻塞。接受独立方向进展watchdog：默认65536管理周期后上游SLVERR，但原生AW/W/AR不撤回；独立保留pending/expected并允许迟到B/R排空。quarantine保持到系统协调reset，新原生访问拒绝；超时不证明原生写未执行。不是自动重试/自动释放引用，迟到写可能实际发生。清单：增加本地timeout/隔离输出、验证两个方向的停止/迟到响应与不重开，重做物理检查。拒绝以超时清valid或简单reset下游来解堵。

范围复核：本批划为C29前置接口交付，实施OC01、OC04核查与OC06保留引用的进展隔离；OC02/03/05在后续实际光口platform/BD批次中验证，不把前置叶子测试冒称完整光口连接通过。这样先收敛新增控制接口，再绑定硬IP，沿用逐级开放要求。C28已交付不改，后续才把保留的MAC/GT窗口实际连入。

C29修改后复核：真实XPM/HIFM仿真通过，包含128/65536周期timeout、迟到写/读排空和6种变异。源/数据、各独立pending及expected保留，不以native_pending下降解除quarantine；每方向最多一个原生引用，隔离标志置位前同拍已接管的另一方向也必须排空/隔离。没有软件force clear或自动重试。两个方向默认参数的局部物理setup +8.045ns/hold +0.053ns、370 LUT/750 FF通过，保留OOC warning。实际Clocking Wizard/Unisim100周期测量与模型诊断通过，无模型补丁；完整PHY/NoC/板卡/CDC/RDC仍未验证。128项本地回归通过、8项skip，新增2项已在A7048执行。OC02/03/05后续平台批次继续，不提前关闭完整绑定门禁。
