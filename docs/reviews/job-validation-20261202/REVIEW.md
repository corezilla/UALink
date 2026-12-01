# C13 主机job参数校验与离线命令 Fullreview

输入见input-manifest；单代理复核。本批归原C02主机叶子，不关闭完整B05/B06，不新建HIFM API、设备节点或协议。

## 发现、建议复核和清单

- JV-01：现有codec只校验二进制包络，未落实完整有限任务参数组合检查。接受在独立job_validation函数复用codec、范围与watchdog算术，明确输入构建/静态资源事实；检查数量/字节乘法、能力/并发/对齐、staged子区和ADD64固定包络。不把参数合法当作权限/预取完成或设备接纳。
- JV-02：离线校验可能被误解成执行成功。接受仅实现validate-job文件命令，stdout JSON scope=offline_parameter_validation与device_access=false、status=VALID；stderr错误和ABI规定退出码，不能输出任务PASS或吞吐。
- JV-03：JSON解析默认接受重复key与非有限值，可能导致提交配置与展示不一致。接受严格拒绝重复key/非有限值；拒绝未知context字段、bool-as-int，并保留原codec行为。使用独立边界/负向及子进程CLI测试。

后续设备提交/锁/资源授权与可见性、BIST语义、真实report/双端编排仍OPEN，不在此推测。

JV-04 P1：修改后复核发现只校验首地址对齐会漏掉轮转地址。独立反例base=0x1000、size=65、span=200、address_alignment=8，首地址合法而第二笔不合法；新增测试实际FAIL，保存失败日志。接受仅当READ/WRITE实际会访问第二槽（count>1且slots>1）时额外要求stride满足地址对齐，固定地址ADD64和单次/单槽不受误拒；随后全量重测。

## 修改后复核与验证

JV-01—04已完成：同一库实现供CLI复用；检查副本与调用输入隔离、单槽/单次/ADD64不误拒、staged未使用时不制造DDR读取；CLI严格JSON且stdout不输出设备结果。新10项参数/子进程测试通过；全量72项中70通过、2项本地无Vivado明确跳过。ABI生成、合同/链接/metadata与暂存差异检查通过。验证证据见C13实施目录；不关闭B05/B06。
