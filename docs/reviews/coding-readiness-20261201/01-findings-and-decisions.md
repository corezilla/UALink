# 编码准入 Fullreview：发现、建议复核与修改清单

日期：2026-12-01；基线 cdee654；单代理逐轮复核。输入指纹见 input-manifest.json。本轮不启动RTL实现、不改HIFM原模块、不提交或推送。

以下是对“编码是否仍需猜测”的新发现，不推翻此前9项修订；此前修订没有证明完整可编码。OI-01—06是已知依赖，单列为OPEN，不重复计为新缺陷。

| ID / 优先级 | 原位置及证据 | 具体后果 | 建议复核 / 接受的修改 | 验收 |
|---|---|---|---|---|
| CR-01 / P1 | P1_INTERNAL_INTERFACES.md §7、APP模块§6：称畸形数据一次错误结束，但没有早last/缺last/错tag后如何定位下一笔 | 收集队列失步，后续数据可能串事务；仅ready拉低会无限卡住 | 接受：按已接受长度确定拍数，已知头的字段错误进入有界丢弃；失去关联则通道故障/隔离，不扫描猜tag恢复 | CRV-01：早/缺last、错tag、缺beat、下一笔连续出现，绝不执行畸形写 |
| CR-02 / P1 | 工程接口§7仅限定wdata不交织；返回只列tag/beat/last，未定交织及非法返回处置 | 不同响应可混拍；错误tag可能退休无关槽 | 接受：每实例rdata整响应锁定tag，wrsp独立；错误身份/结构触发隔离，不能计completed或释放任意槽 | CRV-02：跨tag插入、重复响应、错误status/error组合 |
| CR-03 / P1 | ABI§3/4/6、测试模块§9：watchdog有us但无转换/起点；UNKNOWN后ACK回IDLE，未明确旧tag与迟到返回的门禁 | 超时实现分歧；旧响应污染新任务；未握手valid可能在结果发布后才发出 | 接受并限缩：明确ceil换算、半周期界限、job/drain起点；结果与资源回收分离；未撤出的offer不能发布可回收结果，主机可先报告UNKNOWN | CRV-03：停钟/无ready、timer回绕、迟到返回、ACK后重SUBMIT |
| CR-04 / P1 | ABI§4：首错前8B“有效长度不足时标明”却无长度字段；mismatch_count单位、error_code未定义；count64乘长度可溢出 | 主机和RTL无法一致解码/计数；吞吐或PASS结果可因溢出失真 | 接受：在现有v0.4草案布局内定义比较窗口/零填充/字段有效性、错误码与优先级、计数边界；不增加寄存器或假装已部署 | CRV-04：短尾首错、单事务多错、最大count、计数溢出 |
| CR-05 / P1 | 总体§8仅笼统允许“已定工程业务”；接口目录attrs/destination/IF-LINK/IP/HIFM均未冻结；没有逐单元开工清单 | 开发者可能把空参数自行补成私有协议，或等待全部依赖导致可做部分也停滞 | 接受：列明可开工叶子单元及最小交付、阻塞单元、能力/参数冻结与物理检查出口；未知参数保持OPEN | 检查机器准入表每个BLOCKED项都有依赖、STARTABLE不声称U阶段/标准通过 |
| CR-06 / P2 | 前轮checks有结果但检查器留在/tmp、输入原件及text-fit在ignored build，GitHub新克隆不能复现 | 无法从仓库复核“通过”结论 | 接受：入库可运行的静态检查入口/边界向量；历史报告保留原义；不伪造外部STD/HIFM或本机图稿字体测量可移植性 | 干净git归档加本轮候选文件执行同一检查；本机专属检查明确不在此入口 |

不采纳：自选CRC/VC/线上序号、为尽快发流新增Ethernet隧道、虚构HIFM API、强制定物理地址、把全部存储展开FF，或用新驱动绕过原接口。原因是超出当前决策/权威资料且会引入并行实现。光口/标准参数不是文档作者可以凭空“修好”的缺陷。

修改清单：CR-01/02 → 工程接口§9、接口目录、APP/测试模块；CR-03/04 → ABI§10、管理/测试/主机模块；CR-05 → operations/CODING_READINESS.md及coding_start_matrix.json、系统/模块入口；CR-06 → scripts/check_design_contracts.py和verification/vectors/coding_contract_vectors.json。每项新增CRV要求为NOT_RUN RTL。静态检查与规格算例结果另存，不冒充硬件验收。
