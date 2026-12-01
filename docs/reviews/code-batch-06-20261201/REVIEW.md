# C08 ADD64旧值集合 Fullreview

基线1eebf9b。单代理复核：配置包络、64bit边界、RAM初始化/同步RMW、乱序唯一集合、计数/错误优先、finish竞争、结果稳定与未知引用。输入hash见manifest。

## 发现/建议复核/修改清单

CB6-01/P2：当前TB覆盖4096项乱序/反序、bank边界、重复/越界/缺失、响应UNKNOWN、wrap拒绝及finish同时值，但缺高64bit初值、最后合法无回绕范围、已有首错后再遇UNKNOWN，以及结果已公布后迟到异常的独立负例。接受补充固定向量，保证不是32bit索引偶然通过，且unknown聚合不覆盖首错或修改已发布结果。只补测试，不为制造改动改变正确RTL。

未确认功能缺陷：计数实际接受一次；位图逐字清空、读后更新无双写竞争；value优先finish防双向等待；extra不计入responses并使审计失败；missing/配置错无伪造tag；状态5单独unknown聚合；result稳定，expected_final只是期望。需要父级先核对tag所属和实际引用收束，bitmap结果不是全job/最终内存PASS。finish可形成缺失审计，但不能授权回收DDR/未知槽。

清单CB6-01→四类固定场景→局部/full回归、lint、静态/生成检查→提交push。范围仍不含标准原子实现、真实内存互斥、ADD64最终READ、job控制或多tag数据路由。

## 修改后复核

CB6-01四类补充向量通过；54项完整回归、0 skip，Verilator --Wall lint无告警，生成物/静态合同/git diff --check通过。未确认功能缺陷。物理映射/STA/CDC/板卡仍NOT_RUN。
