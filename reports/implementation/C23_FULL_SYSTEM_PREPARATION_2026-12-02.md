# C23 完整HIFM基座与A7048后仿准备

本批完成**源码冻结、完整基座和光口IP生成**，没有完成新增业务顶层绑定、整工程综合/布局布线或后仿。不能把生成IP、局部OOC与整系统实现混为一谈。

输入为HIFM main `8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4`、根VERSION **0.1.4**，UALink RTL `ec67c049895acf9f0f730988eace437197cb64d7`。外层HIFM旧脏工作树未被修改；A7048既有R15展开/仿真任务未被停止。新增编排脚本是本批调查输入，逐文件hash另见[provenance](../ma_x3/full_system_2026-12-02/provenance.json)，不把它们冒充已存在于旧RTL提交。

## 已验证

- 源码归档只消费committed文件，拒绝重复输出、错误版本、提交缺失及归档后源文件漂移；3项Python回归通过，实际上传包逐文件SHA复核通过。
- Vivado 2025.2在A7048实际生成HIFM `create_fc4_noc_context.tcl` 工程，包含CIPS/CPM PCIe、NoC、双DDR、原始时钟/复位及现有业务。原业务尚未替换为UALink。
- 同一工程增加MRMAC 3.2，明确100GE CAUI-4 Narrow、MRMAC_X0Y3、384b非分段用户口；生成真实光口示例，仅把GT及axis时钟IP作为供体加入基座，未合并示例第二套CIPS。IP清单共120项，不代表所有项都已连接在最终顶层。
- 精确封装查询确认100G bank111为GTM_QUAD_X0Y9、M8/M9为GTM_REFCLK_X0Y18。MAC在相邻CR；Narrow是候选，目标位置被EXDES枚举拒绝不能当作硬件不可路由证明。实际pin/LOC连接和完整place/route仍OPEN。
- DCMAC 3.1单100G CAUI-4、其余端口Disabled的备选IP/例程可生成；未切换生产数据通路，未取得或要求新DCMAC许可。

完整准备的实际结果见[preparation.txt](../ma_x3/full_system_2026-12-02/preparation.txt)、[IP状态](../ma_x3/full_system_2026-12-02/full_ip_status.rpt)、[物理站点](../ma_x3/full_system_2026-12-02/sites.tsv)；原始大日志保留A7048独立目录，hash已记录。4条BD复位critical warning保留为后续RDC整改项，不计通过。

## 复用方式与后续门禁

先用Python 3.12或更新版本归档并验证，再调用Vivado；输出必须是新目录。正式完整route/后仿须按已推送标签重新归档，不能直接把本批调查目录当发布构建。

```sh
python3 scripts/prepare_ma_x3_full_system.py --hifm /path/to/clean/HIFM --ualink /path/to/UALink --ualink-ref <committed-revision> --out /new/bundle
python3 scripts/prepare_ma_x3_full_system.py --verify /new/bundle
vivado -mode batch -source scripts/ma_x3_full_system_prepare.tcl -tclargs /new/bundle
```

必须继续：适配HIFM 0.1.4真实管理窗口（与C17旧group-window不同），分配新增CSR与DDR buffer/owner，替换业务并绑定光口wrapper/控制与真实CDC/复位、补实际板卡约束，再完整综合/place/route及STA。不能用固定ready/success或虚构标准帧补齐未完成协议。

A7048承担后仿。[完整仿真策略](../../docs/verification/FULL_SYSTEM_SIMULATION_STRATEGY.md)区分完整物理实现、PL双角时序、硬IP功能模型；不承诺工具不支持的Versal硬NoC/PS整设计SDF。当前上述后续阶段全部未运行。

[完整review、建议修订、修正清单与验证](../../docs/reviews/full-system-20261202/REVIEW.md)。
