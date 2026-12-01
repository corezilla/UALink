# C13 离线job参数校验合同

2026-12-02。归原C02主机叶子；二进制字段、标志、固定ADD64包络引用[ABI](SHELL_HW_SW_ABI.md)。不修改现有codec的“仅包络校验”语义；新增`validate_job(descriptor, context, atomic_initial=None)`执行组合参数检查并返回输入副本和计划。调用者仍负责从实际构建/绑定读取事实；合法参数不能证明权限、初始化、数据可见性或设备接纳。

`descriptor`使用现有64B字段名，只有format_version/descriptor_bytes允许由codec默认。`context`须精确含以下整数，不接受额外/缺失字段或bool：

| 字段 | 含义与范围 |
|---|---|
| capabilities | ABI已知能力掩码；READ/WRITE或ADD64能力及TEST_MAILBOX必须存在；使用staged数据另需HIFM_DDR_REGION |
| max_outstanding / max_transfer_bytes | 实际构建上限，工程实现仅接受1..128 / 1..256；不是128并发或256B已集成承诺 |
| timer_hz / drain_timeout_us | 持续计时域频率/有限排空超时，均1..2^32-1；按现有向上取整公式算ticks |
| remote_span | 与描述符一同锁存的远端测试范围；正数，首末地址及count×transfer不得u64溢出 |
| staged_offset / staged_bytes | 相对已分配UALink本地窗口的静态staged子区；可为0大小，仅在本任务不用staged时允许 |
| address_alignment / length_alignment | 调用者提供的实际profile约束，各为1..256的2次幂；READ/WRITE若会访问第二槽，步长也须保持地址对齐 |

READ/WRITE的slots=floor(span/transfer)。仅当use_staged_payload时检查并引用local_offset处transfer字节；生成模式不访问该offset。ADD64固定单地址、自然8B对齐、operand=1、count<=4096；不论staged flag都需local_offset的8B初值及显式atomic_initial，初值+count不回绕；初值由调用者从一致预取数据获得，本函数不代读、不证明远端已初始化。非ADD64必须operand=0，且禁止atomic_initial。LOCAL_RAM_BIST执行合同尚未冻结，本入口返回不支持。

运行示例（仓库根）：

```sh
PYTHONPATH=sw/lib python3 -m ualtest validate-job \
  --descriptor verification/vectors/job_validation/descriptor.json \
  --context verification/vectors/job_validation/context.json
```

示例只是离线假设，不分配实际硬件地址。输出schema_version=1、scope=offline_parameter_validation、device_access=false、status=VALID和plan，计划含完整输入副本、slots/payload_bytes/watchdog ticks/staged需求/原子初值；不是设备结果或测试报告，无PASS、吞吐或data_integrity结论。stdout只供JSON，stderr为错误；exit0表示参数校验成功，2为参数/格式非法，3为文件I/O错误，6为能力/包络不支持。严格拒绝重复JSON key、NaN/Infinity，不自动修正参数或回退模型。
