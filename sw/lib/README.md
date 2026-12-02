# UALink 主机工程叶子

`ualtest/abi.py`：v0.4显式LE编解码/严格身份检查。输入必须完整；格式头自动填写，未知字段/保留位/宽度非法拒绝。这里只验证序列化包络，**不替代设备能力、目标权限、任务状态或结果语义检查**。结果需由未来控制库先按sequence/run_id一致读取，再解码。

`ualtest/arithmetic.py`：三种测试模式、轮转地址计划、范围检查、watchdog换算和模计时差。纯函数不访问设备；不支持实际计时域控制、HIFM绑定、完整job/run_ctrl或CLI。

`_abi_generated.py`、`../include/ualink_shell_abi.h`与RTL package由同一个ABI JSON生成：

```sh
python3 scripts/generate_shell_abi.py
python3 scripts/generate_shell_abi.py --check
PYTHONPATH=sw/lib python3 -c 'from ualtest import decode_descriptor'
```

命令在仓库根执行。库采用Python标准库；C头和SV package只是相同常量/offset声明，不是另一套序列化实现。HIFM服务函数和设备访问实现继续由原项目提供。

`ualtest/byte_plan.py`：C06规划/scatter/gather oracle，支持显式native粒度；不进行设备访问或检查未输入的内存响应状态。

`ualtest/job_validation.py`：有限READ/WRITE/ADD64参数组合校验；`python -m ualtest validate-job`为离线文件入口，使用与库相同逻辑。输入与使用见[离线合同](../../docs/interfaces/OFFLINE_JOB_VALIDATION.md)，没有设备访问或测试PASS。

`ualtest/result_validation.py`与`python -m ualtest inspect-result`校核归档结果的计数/首错/计时语义；见[合同](../../docs/interfaces/OFFLINE_RESULT_VALIDATION.md)。文件检查成功不会将FAIL/UNKNOWN转成PASS，工作流完整性始终未建立。

`ualtest/hifm_binding.py`为既有HIFM服务之上的GroupWindow/DdrRegion适配，入口和约束见[薄绑定合同](../../docs/interfaces/HIFM_DEBUG_THIN_BINDING.md)。需要实际构建资源与既有独占上下文；不产生新的设备访问实现或真板通过结论。

C28在同一`hifm_binding.py`增加`control_status`和`ControlProbe`，直接访问当前诊断银行，复用HIFM Mmio/DMA及调用方owner。旧GroupWindow只适用于其冻结的旧portal协议，不能用于HIFM 0.1.4板级scanner访问新诊断银行。诊断与shell job ABI分开识别，详见[实际管理/DDR绑定](../../docs/interfaces/HIFM_CONTROL_BINDING.md)。`control-status`是显式设备只读CLI；bulk写入/probe API必须在上层持有真实owner时调用，异常后不自动重试/解占用。文件fixture上的实际HIFM服务测试不代表真板成功。

C36 `optical.py`/`optical-status`/`optical-loopback`复用真实HIFM低层服务，提供C34新增银行的只读状态及限定工程自环编排；见[合同](../../docs/interfaces/OPTICAL_HOST_CONTROL.md)。仅进程锁不能提供真实全局owner，UNKNOWN不解除外部owner。
