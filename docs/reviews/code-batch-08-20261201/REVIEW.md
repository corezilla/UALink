# C10预计算/计时 Fullreview

基线321f79d。单代理复核：unsigned64除法、ceil乘积/除法、包络拒绝、epochless tick模减法、暂停/回绕/歧义、同域准备结果保持、旧episode不可被确认/重arm取消。输入hash见manifest。

| 发现 | 位置/后果 | 建议复核与修改清单 |
|---|---|---|
| CB8-01/P2 | prepare_arithmetic手写9/4/5虽然与当前ABI一致，后续源定义变化易漂移 | 接受：仅测试壳模块引用生成的shell ABI拒绝常量；公共divider不依赖调试ABI，修复编译依赖顺序 |
| CB8-02/P2 | TB没有active期间queued arm与expired/ack同拍交接场景 | 接受：保持新arm有效但先验证旧deadline按原阈值到期；ack后才接管新episode，新阈值不回溯改变旧计时 |

未确认计算功能缺陷。恢复除法使用65bit比较、64bit有界余数，正常每次移入一位，除0明确带error；Python整数divmod作为独立oracle。prepare在发流前计算，不给运行期ready加64bit组合除法。watchdog只报告计时事实，tick停止不发明进度，clk停止须主机UNKNOWN；不退休业务tag/DDR。输入时钟/Hz/驱动仍需实际绑定。

修改后CB8-01/02通过：ABI常量依赖已统一、queued arm不改变旧阈值且需expired/ack后才接管。最终57项unittest通过、0 skip；准备算术与watchdog lint通过（仅生成ABI包UNUSEDPARAM按CB8-03限定豁免）；生成器--check、静态合同、git diff --check通过。没有用局部仿真代替DSP/RAM映射、STA、CDC或标准DL timer。

追加建议复核CB8-03/P2：引入ABI包后，Verilator将当前消费者没有引用的266个导出常量报UNUSEDPARAM并阻断lint。这些是刻意供其他消费者使用的常量，不应伪造使用或恢复手写值。接受仅针对生成包文件的UNUSEDPARAM规则豁免；位宽、算术和消费者RTL的告警仍按--Wall失败处理。此工具级配置不关闭路径/时序检查，不宣称完全零豁免。修改后用实际配置命令取证。

用户澄清：HIFM已有MA-X3可构建顶层。撤销此前重复补交顶层/基础验证要求，更新remaining/dependency清单为直接复用HIFM；仅光口新增配置/连接及UALink资源/服务适配保留。官网核对了MRMAC/DCMAC候选，未声称已生成IP或原生UALink兼容。
