# C15 双向MRMAC通路物理小样 fullreview

输入见input-manifest，单代理复核。本批不改功能RTL，只补组合级夹具和真实工具证据。

- MP-01：不能用C11单方向时序数字代替C12双向组合。接受默认16槽、app约300MHz及独立TX/RX 390.625MHz的三时钟注册边界夹具，保留D/CE、RAM、setup/hold原报告与源hash；不模拟功能，不冒充板卡顶层。
- MP-02：新增RX复位链与两方向FIFO不能因局部STA通过就视为CDC/RDC通过。接受保留原CDC警告、核对各复位链3级ASYNC_REG与时钟和FIFO reset第3级来源；不加blanket clock_groups/false path，不关闭整系统门禁。

输出范围为registered_fixture_internal_only，外部IO/reset、真实MRMAC/GT、板卡及post-route SDF不签核。修改后工具完成：WNS/WHS +0.342/+0.030ns，DUT 2073 LUT/5236 FF、10 RAMB36+2 RAMB18。九链27个ASYNC_REG FF及四FIFO reset第3级来源审计通过。实际CDC48条FIFO CE Warning、9条arst到reset首级Warning保留，不按CDC-26摘要误归类；8条Info。DRC一条虚拟输出无负载，原始console的厂商原语/BRAM提示不屏蔽。

MP-03：静态门禁原只允许C12 NOT_RUN；接受仅增加C12有同版证据/真实XPM通过且内部setup/hold非负的物理状态，不放宽B01—07或其他叶子门禁。按单独physical.duplex与scope检查。

## 修改后复核

MP-01—03落实；核对三域输入/输出捕获、状态域归属、数据及诊断保留、测量夹具不宣称流握手正确。三项光口脚本测试、ABI生成、静态合同/链接/metadata与暂存差异检查通过。生产RTL未改，沿用同版C12真实XPM四参数功能证据；本批未重复运行功能仿真，未跑post-route SDF。整个Core、真实MAC/GT与板级STA/CDC/RDC仍OPEN。
