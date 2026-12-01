# C13 有限job主机校验与离线CLI

2026-12-02，原C02纯主机叶子增量。新增组合参数校验和`python -m ualtest validate-job`，不新增设备访问或HIFM接口。合同、输入与示例见[离线合同](../../docs/interfaces/OFFLINE_JOB_VALIDATION.md)。沿用ABI codec和既有算术，不改变序列化布局。

覆盖合法READ/WRITE/ADD64、数量/并发/transfer/能力与保留位、首末地址/计数字节溢出、staged静态子区、ADD64初值不回绕、watchdog ceiling、对齐步长；独立手工期望为slots=3、payload=455B、timeout/drain=1172/1954 ticks。子进程测试检查JSON输出无设备PASS、错误分类、重复key/非有限值/类型错误/缺文件及原子初值。

Fullreview实际复现并修正轮转步长对齐漏检，保留失败日志及合法单次/单槽反例，见[复核记录](../../docs/reviews/job-validation-20261202/REVIEW.md)。最终验证记录见[证据目录](job_validation_2026-12-02/confirmation.json)。

真实设备发现/授权/预取可见性、提交确认与锁、owner控制、结果一致读取/设备报告、双端runner以及BIST实现仍OPEN。离线VALID不代表任务已提交、数据正确或标准UALink互通，不生成硬件结果。
