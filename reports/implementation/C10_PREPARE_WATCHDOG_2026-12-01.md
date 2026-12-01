# C10硬件预计算/计时事实

实现64步unsigned divider、测试任务准备算术和同域watchdog。源码分别为 [udiv64](../../rtl/common/ualink_udiv64.sv)、[prepare](../../rtl/test/ualink_prepare_arithmetic.sv)、[watchdog](../../rtl/test/ualink_watchdog.sv)；[fullreview](../../docs/reviews/code-batch-08-20261201/REVIEW.md)。

prepare先锁存us/Hz/span/length，分阶段乘法、迭代ceil ticks与floor slots；共享divider不放进发流ready组合路径。除0明确error，结果保持到消费。ABI拒绝码引用生成包，不另写数字表。它只算冻结数值，不验证完整descriptor/资源/权限，也不绑定实际频率。

watchdog按模tick差判断原阈值，正常expired不取消业务。active期间ack置fault但继续原计时；排队arm到旧episode expired/ack后才可能接管。tick回绕合法；半周期歧义/timer失效均fault，clk停止需主机UNKNOWN。

测试2009组divider整数向量、209组prepare向量，含u64/u32最大值、余数ceil/不整除、除0/非法长度/span/Hz；Pythondivmod/整数公式独立计算。watchdog测阈值前/等于、回绕、非法阈值、计时有效性、歧义、错误ack、tick停顿、queued arm交接。没有标准DL超时或真实板级时钟证据。

lint命令对共享生成ABI包单独使用 [abi_exports.vlt](../../verification/lint/abi_exports.vlt) 豁免UNUSEDPARAM；仅因为同一包导出的其他消费者常量在本模块未使用。消费者/普通RTL的位宽/算术等告警仍保持--Wall失败。未关闭时序路径或屏蔽数据告警。

实际DSP/FF映射、延迟/II、STA、CDC/板卡及完整job管理仍NOT_RUN，不将57项单元回归等同全部编码完成。
