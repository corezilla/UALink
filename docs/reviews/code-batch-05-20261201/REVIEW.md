# C07本地tag拥有权表 Fullreview

基线e070876。范围：caller选tag拥有权、状态/计数、未知事务隔离、同步初始化和反压，不是正式UPLI/multi-tag payload admission。单代理复核，冻结hash见input-manifest。

## 发现/建议复核/清单

CB5-01/P2：TB使用与RTL相似的命令case计算预期，且随机非法命令后fault会阻止新reserve，减少后续状态覆盖。接受：增加5种旧状态×8种动作×2种隔离事实的独立重置预条件遍历，以固定状态转换表作oracle；保留真实在途在fault后仍可更新的定向场景。不是已确认的RTL行为缺陷，不通过增加自动复位/回收“修复”。

复核未确认功能缺陷：拒绝命令不改槽/计数；UNKNOWN不因迟到COMPLETE解除；RECOVER须外部隔离事实，fault不因RECOVER自动清；新reserve在fault后禁止，但既有真实事件仍可推进；初始化每拍只清一个3bit槽；响应到消费前稳定。owner必须缓冲不可暂停真实事实，不把本接口接串行RX。单命令多拍吞吐限制仍需后续物理/生产参数评估。

清单：CB5-01→固定矩阵oracle与穷举预条件→TAG_COUNT1/3/128仿真、lint、全量回归/静态检查→提交push。标准身份/attrs与信用关联继续OPEN，无HIFM修改。

## 修改后复核

CB5-01已修正：固定矩阵80种状态/动作/隔离组合逐项重置预条件，并保留每参数1000随机及真实在途定向测试。最终53项unittest通过、0 skip；tag表lint无告警、生成器漂移/静态合同/git diff --check通过。综合/STA/CDC/板卡NOT_RUN。没有用本表取代响应buffer、replay、DDR返回路由或通用软件恢复。
