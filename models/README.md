# 参考模型

存放协议行为与性能模型，标明模型假设及覆盖范围。

- `endpoint_model.py`：事务语义、资源预留、抽象有序重放与故障/复位模型；不含标准 wire codec、CRC、PCS/FEC。
- `buffer_budget.py`：速率/时延场景下的缓冲与 outstanding 量级计算。

运行 `python3 scripts/run_p1_model.py --report build/ma_x3/p1/model_result.json`，需要 Python 3.10+ 和标准库，无第三方依赖。模型 tick 无物理时间单位；输出不是硬件吞吐或符合性结果。详细范围见 [P1 验证说明](../docs/verification/P1_MODEL_VERIFICATION.md)。
