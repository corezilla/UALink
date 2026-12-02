# 完整综合/布局布线启动前 fullreview

输入：UALink main 84854411f30f156c8f885346941c0f3205cfb140、HIFM main 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4 / VERSION0.1.4；A7048 C23-r4准备工程。用户要求完整系统综合和布局布线，不是基座重验或叶子OOC。

L01 P1：create_fc4_noc_context仍实例化fc4_external_channels原业务。C23脚本仅add_files光口供体XCI，不实例化/连接UALink、MRMAC或GT。直接launch synth_1会给出错误范围的结果，即使成功也不能交付。

建议复核：接受先用真实Vivado查询全BD模块及MAC/GT实例；增加只读的必要条件检查，在缺失时明确失败且不启动综合。拒绝仅按XCI文件或IP清单判集成完成；拒绝把原业务基座综合替代用户要求。该检查只支持当前BD集成形式，必要条件通过仍需人工核对实际数据/控制/DDR/时钟/pin绑定，不是完整自动签核器。

本批清单：记录真实顶层和失败原因；保存实际运行证据；不屏蔽缺失模块/复位/时序问题；不修改HIFM原工程、不启动硬件编程、不终止现有作业。缺失的业务替换、CSR/DDR buffer owner、MAC/GT wrapper/CDC及实际pin连接仍需实现；本批诊断工具不表示这些设计已完成。

修改后验证：A7048 Vivado2025.2两次真实打开C23-r4 XPR/BD。第一次发现BD模块引用的TYPE同样是ip，不能用TYPE==module查找；修正为VLNV的module_ref段并再次运行。最终preflight.txt明确列出/core为fc4_external_channels，三个缺失条件全部命中；工具按预期exit1，综合和route没有启动。检查本身完成，工程启动门禁未通过，不计为综合失败或时序失败。本批不宣称完整用户目标已达成。

后续不能直接解除门禁：须实际完成UALink系统顶层、CSR/DDR数据与owner通路、真实MRMAC/GTM及板卡约束绑定，然后逐项验证。PHY/DL及完整协议尚未实现的能力继续禁止；不得用空壳实例、DONT_TOUCH孤岛或固定ready欺骗层级检查。通过必要条件后还需完整连接复核。
