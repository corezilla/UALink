# C14 结果记录语义检查 Fullreview

输入见input-manifest，单代理复核。只实现原C05/主机叶子的离线结果检查，不读取设备、不合成硬件结果，不关闭B06。

## 发现、建议复核与清单

- RV-01：codec解码只证明128B包络，不能发现run_id、实际issued/completed/unresolved或PASS范围自相矛盾。接受复用C13计划与现有codec，拒绝已知不可能的计数/状态，保留原始状态，不把文件合法转换为真实任务成功。
- RV-02：WRITE完成、READ比对、ADD64旧值集合及工作流完整性不同。接受WRITE verified/mismatch=0、verify=0统计为0、ADD64普通mismatch=0；原子返回集合不证明最终值，始终不发布workflow完整性PASS。
- RV-03：首错窗口与计时常见误读。接受仅在compare flag有效时校核READ字节首错、可达事务范围、最末短窗高位补0及首字节不同；计时仅按有效flag和持续timer事实计算模差，无首笔/溢出不能发布有效性能。用独立固定向量与边界/负向测试，不以接收payload产生期望。

设备一致快照/sequence、真实数据来源、DMA引用和目标权限仍由既有控制层/HIFM负责；本函数无法证明。

RV-04 P1：首错可达范围若按请求总数而非实际issued计算，会接受尚未发出的第二槽错误。独立用例count=3、issued=completed=1、size=65、first_error=base+65实际FAIL，保留原失败。接受改为min(issued,slots)×size，不要求响应按序完成；有多个已发槽时仍允许其乱序响应首错。

## 修改后复核

RV-01—04全部落实。复核不把文件内expected当独立正确性证明、不把文件检查exit0当硬件PASS；首错范围按实际issued，允许乱序；只解释有效flag，未获取结果不造128B记录。新增9项独立测试通过；全量81项中79通过、2项本地缺Vivado跳过。合同/ABI、暂存差异与范围检查通过；真实设备结果获取和完整runner仍OPEN。
