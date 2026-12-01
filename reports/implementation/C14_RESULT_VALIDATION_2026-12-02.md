# C14 归档结果语义检查

2026-12-02；原C05主机叶子增量。新增`result_validation.py`与离线inspect-result命令，复用C13配置检查与既有codec。合同见[离线结果检查](../../docs/interfaces/OFFLINE_RESULT_VALIDATION.md)。不访问设备或创建HIFM接口。

独立向量覆盖run_id/数量/假PASS、UNKNOWN与ABORTED、WRITE/verify关闭不得声称数据校验、ADD64集合与最终值范围、1B首错窗口和padding、有效flag、计时回绕（2^64-5→7=12tick）及半周期歧义、未发请求、CLI保留FAIL与精确128B。Fullreview实际复现并修正未issued槽被误认为合法首错地址，保留失败证据，并允许实际已发的乱序响应。见[复核](../../docs/reviews/result-validation-20261202/REVIEW.md)及[验证证据](result_validation_2026-12-02/confirmation.json)。

该输出只判断记录内部与归档参数的关系；不是结果一致读取、实际数据正确、DMA排空或工作流完整性证明。真实设备库/CLI/runner、HIFM绑定、正式Core及板级验证仍OPEN。
