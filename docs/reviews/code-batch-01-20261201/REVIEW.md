# C01—C03代码 Fullreview

输入：3224cff之后的首批工作区；逐文件hash见input-manifest.json。单代理复核，不称独立审批。范围：生成器/编解码、主机算术、资源计账RTL及测试/交付状态；保留标准/光口/HIFM绑定门禁。

## 发现与建议复核（先于修正）

| ID | 级别/位置 | 证据与后果 | 接受的修改 / 验收 |
|---|---|---|---|
| CB1-01 | P2，scripts/generate_shell_abi.py products() | CAPABILITIES是64bit，生成器却一律发UINT32_C与logic[31:0]；合法高位能力会被C/SV截断。当前bit0..13未触发，但接口生成能力不完整 | 接受：CAP mask按64bit生成，bit index仍32bit；验证bit0..63边界、拒绝重复/越界位与重复常量名；用隔离fixture bit40实际编译C/模拟SV |

代码/合同复核未确认其他功能缺陷：C01只验证包络，不冒充设备能力/状态检查；C02明确仅主机算术；C03使用旧状态耦合准入、同一更新者、保留故障占用。非法事件的真实arrival由调用者保留/隔离，不把ready接物理RX。reset只在协调初始化边界使用。现有穷举/乱序算术覆盖有效但不能替代STA或完整协议。

不采纳提前补CRC/VC/对端线上编码、假HIFM绑定或全局复位。原因是非本批范围且权威接口仍OPEN。

## 修改清单

CB1-01→生成器数值宽度/完整性校验→重新生成三个产物→高位能力独立C/SV编译/执行负例→全套回归/lint/静态检查。将用户每批review/修正/提交/push后才进下一批的要求写入项目AGENTS.md；交付记录改为本批修订状态，但历史首轮测试日志/hash保留，不伪称原输入已经修好。

## 修改后复核

CB1-01已修正：CAP值/掩码生成64bit，索引32bit，源重复/越界/常量重名明确拒绝。bit40/63隔离fixture通过C编译和SV仿真。最终43项unittest通过、0 skip，包含此前40项；生成物漂移检查、静态合同检查、Verilator --Wall lint、git diff --check通过。编码开工表不升级任何完整U阶段或物理签核。

早期首批报告保留40项测试和当时hash，属于修正前证据；当前版本以本目录verification.json为准。没有运行Vivado/布局布线/STA/集成CDC/板卡。下一批只有在本批commit/push且远端hash核对后才启动。
