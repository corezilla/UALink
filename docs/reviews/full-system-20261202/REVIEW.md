# C23 完整平台集成fullreview输入与执行清单

2026-12-02；UALink基线ec67c049895acf9f0f730988eace437197cb64d7；HIFM选已推送main 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4（以实际git核对的完整hash为准）、系统VERSION0.1.4。不得使用外层旧0.1.1脏工作树作为可复现主线。单代理；HIFM GitNexus根索引过期182提交，仅使用当前hifm-system-main索引并核对实际源文件，未修改HIFM函数。

|ID/级别|发现/证据|建议复核、清单与验收|
|---|---|---|
|FS-01 P1|C20—22只是注册边界OOC，未包含CIPS/CPM、双DDR/NoC、MRMAC/GTM/真实时钟；不能作为整板/后仿基础|接受，消费HIFM真正create_fc4_noc_context/物理时钟/CPM-NoC-DDR入口，不走仍为空的旧create_fc4_board配置；加入新光口与UALink业务后全顶层综合/route，记录全部硬IP及关联边界|
|FS-02 P1|外层HIFM脏工作树0.1.1管理窗口与0.1.4主线fc4_bar_window不同，C17旧group-window假设不适用当前主线|接受，以0.1.4主线8b2ec9da8锁定复用，资源/驱动访问合同先按真实管理路径核对，不直接接旧薄绑定、不新建PCIe/DDR/驱动平台|
|FS-03 P1|MRMAC示例XDC明确“未自动找到合适GT/refclk”，GTM111板卡连接与MRMAC必须同水平时钟区域，局部OOC未证明可放置|接受，先用精确VP1502封装核对厂家RX/TX/refclk pins、GTM及MRMAC相邻关系，生成真实可审核pin/site表；不照抄示例GT位置，不猜引脚|
|FS-04 P1|HIFM原时钟300/100MHz、C22仅250MHz收敛；MRMAC/GT另有原生时钟，不能把小样主时钟加到全系统绕过真实关系|接受，保留原PCIe/DDR时钟，新增Core时钟/复位及必要CDC必须是实际生成路径；只对真实同步器/原协议边界约束，完整STA含D/CE、setup/hold、CDC/RDC|
|FS-05 P1|A7048已有R15快慢角xelab长期运行，不得终止或覆盖；全后仿必须同版routed DCP/netlist/min-max SDF|接受，独立路径/源码版本/作业；从已推送主线标签构建，完整保留哈希、SDF注释与警告、快慢角与超时/未知结果；后仿不是功能RTL替代|
|FS-06 P1|完整UPLI codec/标准DL/光口承载仍未实现，不得为了连通发明“标准帧”或常量ready/success|接受，逐级闭合真实管理/DDR/光口绑定，能力与路径可观测；未完成的标准业务不计入通过，不能仅把硬IP并排实例化就称完整端到端系统通过|

执行：冻结两repo输入/目录→实际封装与硬IP可放置性核验→复用完整HIFM构建图并完成新增端口/资源绑定→必要低层复现/修正→全工程综合/布局布线→同DCP后仿导出/快慢角回归→fullreview复核、提交push与远端核对。原有HIFM业务按既有ADR在UALink验证构建中替换，基座硬IP全部保留；本文件不声称集成或全顶层已经完成。

FS-07 P2（实际工具失败）：首次probe仅create_project，没有open design，get_package_pins报No open design。接受先建最小一FF网表只供精确器件数据库查询，不拿这个网表时序当整工程证据；保留原失败，重跑pin/site查询。

FS-08 P1：精确器件查询证实100G bank111在GTM_QUAD_X0Y9/CR X0Y7，西侧MRMAC仅X0Y6；Wide同区域规则不满足。接受完整平台改用官方CAUI-4 Narrow候选，保留384b用户口并实际生成/回读，旧C16 Wide环回只保留原范围；必须进一步做指定site完整布局验证。

FS-09 P2：实际主线VERSION为0.1.4，与旧交接0.1.3不一致，source freeze已拒绝混用；修脚本/测试按真实0.1.4核对。真实IP准备r1已生成HIFM完整BD及Narrow示例，最后close_project自动恢复旧project，重复open报already open。接受核对当前project目录后按需open，不绕过IP/连接门禁，原失败留证并在新目录重跑。

FS-10 P1：旧示例MAC默认MRMAC_X1Y0（东侧）也不适用于西侧bank111。接受把新物理候选显式约束到MRMAC_X0Y3、GTM_QUAD_X0Y9和GTM_REFCLK_X0Y18，Narrow相邻CR规则，并对所有参数回读；实际完整place仍是最终验收。准备阶段IP配置/约束不是已经布通的整系统。


## 建议再复核与本批修改后结论

- FS-03/08/10 **修订**：PG314允许Narrow相邻一行CR。8组失败仅是EXDES GUI的GT位置枚举拒绝，不是place/route失败，不得推断器件不支持。撤销强行设置无效EXDES GT/refclk参数的建议，保留MAC_X0Y3/Narrow/384b，独立记录实际目标GT9/ref18。r3失败原文见before-example-location-fix.txt；r4真实生成成功。最终物理绑定由后续完整顶层route验收，仍OPEN。
- FS-11 P1 **接受**：UG900 2025.2不支持含Versal硬NoC/PS的完整设计SDF后仿；修正文档为完整物理实现与STA、同DCP的PL时序验证、受支持硬IP功能模型。混合模型未运行，不能宣称自动支持。
- FS-12 P1 **接受并保留OPEN**：完整基座生成有4条BD 41-1348 reset警告（critical_warnings.txt）。生成成功不等于RDC通过；后续真实时钟/复位绑定必须逐项分析，不降级或屏蔽警告。本批未修改HIFM复位模块。

本批清单验收：固定committed输入、拒绝旧VERSION/脏树泄漏/重复输出/源码漂移，3项回归PASS；上传源码逐文件SHA复核PASS；实际器件pin/site查询PASS；真实完整HIFM BD及MRMAC/GT/axis-clock IP生成PASS；示例CIPS未合并。完整系统业务/光口绑定、综合、route、STA、后仿均NOT_RUN。本批只交付可复现准备工具及准确范围，不关闭FS-01/02/04/05/06/10/11/12后续系统验收。DCMAC仅备选探测，不新增正式数据通路或许可要求。

修改后自审：核对原始工具日志、120个IP的status清单、主线VERSION/提交、官方仿真与选址规则；无HIFM源代码改动，无常量ready/完成，无生成二进制入库。此为单代理复核，不冒充独立同行审批。
