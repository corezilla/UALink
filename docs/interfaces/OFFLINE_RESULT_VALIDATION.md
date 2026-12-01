# C14 离线结果记录检查合同

2026-12-02；二进制和语义直接引用[ABI§4/10](SHELL_HW_SW_ABI.md)。`inspect_result(result, descriptor, context, atomic_initial=None)`复用C13验证已归档配置，再用现有codec校验128B记录。它不读取设备、不合成硬件结果、不检查RESULT_SEQUENCE，也不能证明数据来源、搬运可见性/静默、权限或目标值。输入副本随输出归档，原codec不改变。

- run_id必须匹配；completed<=issued<=配置count，issued-completed<=unresolved<=issued。非零unresolved必须TIMEOUT_UNKNOWN，可靠硬件UNKNOWN记录须有未解决计数；主机失联且缺硬件结果时不允许调用本函数生成替代记录。
- 验证字节<=completed×transfer，mismatch事务数<=completed。verify=0或WRITE的verified/mismatch为0；ADD64集合错误不计普通mismatch。PASS必须实际issued=completed=配置count，无首错/不匹配/未解决；READ或ADD64 verify PASS需完整比较字节。
- compare_values_valid只可用于verify READ且地址有效、首错为DATA_MISMATCH、mismatch>0。地址须在已经issued可触达的槽内，允许已发请求乱序完成。窗口len=min(8,本事务末尾-首错+1)，短窗高位为0，首字节应不同。不根据文件中的expected字段宣称独立payload oracle已执行。
- timing_valid需issued>0且无counter_overflow，用现有模2^64差值并拒绝半周期歧义；无有效flag时不解释遗留tick。只输出elapsed_ticks和调用者给的timer_hz，不发布吞吐；0 tick也不做除法。无效flag的首错字段同样不赋予语义。

命令为`PYTHONPATH=sw/lib python3 -m ualtest inspect-result --descriptor <json> --context <json> --result <128B文件> [--atomic-initial <十进制初值>]`。描述符/context沿用[C13合同](OFFLINE_JOB_VALIDATION.md)；结果必须精确128B。

stdout schema_version=1、scope=offline_result_record_check、device_access=false、record_consistency=VALID；reported_job_status保持文件状态，verification_scope区分completion_only/read_return_bytes/atomic_return_set，workflow_data_integrity始终NOT_ESTABLISHED。WRITE仍需独立读回，ADD64仍需最终值校验。exit0只表示文件语义检查成功，**一致的FAIL/UNKNOWN记录也exit0**；不重用设备测试命令的PASS退出含义。格式/语义错误2、文件IO3、配置不支持6，stderr描述错误。完整设备报告schema与真实runner仍OPEN。
