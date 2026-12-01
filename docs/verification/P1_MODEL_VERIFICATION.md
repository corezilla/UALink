# P1 模型验证与需求映射

日期：2026-12-01。验证对象为 [事务参考模型](../../models/endpoint_model.py) 和 [缓冲预算](../../models/buffer_budget.py)，没有调用 Vivado、远端主机或实板。基础工程验证按用户决定交给 HIFM，不阻塞本阶段。

## 执行入口与独立判据

```sh
python3 scripts/run_p1_model.py --report build/ma_x3/p1/model_result.json
```

需要 Python 3.10+；随机流量使用固定种子 0—7，每种子 200 笔，包含读、字节掩码写及 ADD64，随机请求/响应背压和错误。种子固定并不表示覆盖所有可能时序。

三个判据分别为：手工事务向量的字面量响应/最终内存；不调用目标执行函数的 bytearray scoreboard；模型内资源守恒/身份/容量不变量。当前没有 RTL DUT 或第三方 VIP；这些是将来对比的参考合同，不能称为独立厂商互通验证。

| 需求 | 工程合同 | 对应 test 方法后缀 |
|---|---|---|
| REQ-0011 | 请求、数据和响应预留必须原子成功或整体不消费 | request_and_data_admission_is_atomic、response_budget_rollback |
| REQ-0012 | 响应消费前不复用 tag、不归还响应空间；复用后旧 DL 重放不串到新事务 | completion_backpressure_holds_tag_and_response_storage、tag_reuse_after_completion_while_old_link_ack_is_pending |
| REQ-0013 | 每个数据资源单位按 64 B 边界计账 | credit_units_64_byte_boundaries |
| REQ-0014 | outstanding 与 replay 窗口独立限制 | outstanding_and_replay_window_are_independent_limits |
| REQ-0015 | 抽象损坏/丢弃/重复/ACK 丢失不重复执行原子副作用 | corruption_drop_duplicate_and_lost_ack_do_not_repeat_atomic |
| REQ-0016 | 响应重放只上交一次完成 | response_replay_delivers_one_completion |
| REQ-0017 | 丢失前序交付后，测试窗口仍保持有序 | gap_preserves_same_address_order |
| REQ-0018 | reset 不自动重发、不声称回滚已提交内存 | reset_before_remote_commit、reset_after_commit_does_not_claim_rollback |
| REQ-0019 | 重试耗尽停止准入并等待显式恢复 | retry_exhaustion_requires_explicit_reset |
| REQ-0020 | 非法测试访问不修改内存、不泄漏资源 | errors_do_not_modify_memory_or_leak_credit |
| REQ-0021 | 重复归还信用可被检测 | double_credit_return_is_detected |
| REQ-0022 | 手工向量覆盖掩码写、原子回绕及边界错误 | hand_written_vectors |
| REQ-0023 | 混合事务与随机背压下结果和独立内存一致 | randomized_transactions_with_independent_byte_scoreboard |
| REQ-0024 | 两方向独立停顿仍可推进 | two_directions_progress_with_independent_stalls |
| REQ-0025 | 配置/可变 payload 非法输入被拒绝 | invalid_config_and_mutable_payload_rejected |
| REQ-0026 | 重放预算、事务下界和容量计算可复现 | BudgetTests 三项用例 |

这些 ID 延续 P0 的项目需求编号，不冒充 UALink 规范章节。状态以回归报告为准，正常测试通过不覆盖尚未实现的层级。

## 模型简化与未覆盖项

- Request/Completion 是 Python 对象，没有 UPLI beat、opcode、标准位域或 TL/DL codec；长度上限 256 B 是项目模型边界，不是完整合法事务表。
- CreditPool 是本地容量，初始可用容量不等于标准初始授信；未实现四 VC/pool、线上 credit 初始化、延迟/合并归还和 reset 后重新协商。
- ReplayChannel 使用未回绕的整数序号、抽象 ACK/超时与完整性注入。未计算 CRC，未实现真实 DL 控制消息、640 B 布局或 FEC。
- tick 是无量纲时间，ACK 在对象回调接受后生成；不用于估计实际链路延迟、吞吐或 PHY 误码率。
- 目标立即完成并可见，没有 DDR/AXI 异步完成、响应重排或内存一致性模型。
- reset 清除双方模型事件；不是单侧 reset、热插拔或标准 link-down 的实现。已提交但未收到响应的业务可能处于 UNKNOWN，模型不自动恢复系统状态。
- 两方向测试使用各自资源，不证明共享端口仲裁的无死锁或实际带宽。

## 进入 P2 后必须新增

| 层级 | 必需测试/向量 | 当前状态 |
|---|---|---|
| 应用组装器 | 元数据与数据交错、缺失/重复 last、tag 错配、error/byte-enable 逐 beat 传播 | 待 RTL/接口实现 |
| UPLI | 正式初始化、每通道 credit、parity、合法/非法命令与字段 | 待正文与端口冻结 |
| TL | 四 VC/pool、半 flit/sector packing、byte-enable side buffer、排序、poison、必要压缩/特性 | 待正式条款与黄金向量 |
| DL | header/segment、CRC 多项式和初值/位序、CRC 手工 known-answer、序号回绕、标准重放/控制 FSM | 待正式条款与黄金向量 |
| 存储 | 异步提交、不同读响应延迟、错误、中途复位、完成可见性 | 工程 RTL 可先推进 |
| 管理 | 寄存器访问、跨域快照、首错、清除与故障竞态 | 待 RTL |
| PHY/板卡 | 标准码字、PCS/FEC、训练、通道、实板流量 | 独立阶段/平台集成 |

标准 CRC 和位序向量当前没有被伪造为“已通过”。获得目标正文后由人工复核或独立 VIP 生成 known-answer，DUT 与参考侧不共用同一个编码实现作为唯一判据。
