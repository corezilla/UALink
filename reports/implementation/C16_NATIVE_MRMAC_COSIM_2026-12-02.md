# C16 真实MRMAC/GTM与C12联仿

2026-12-02；与C17/C18为同一集成批次。正式入口为`ma_x3_native_mrmac_sim.tcl`，复用原AMD完整示例生成配置；只替换测试流源，连接已有C12双向buffer/真实XPM。生产RTL不变。接口及验收依据见[合同](../../docs/interfaces/NATIVE_MRMAC_COSIM.md)。

本轮Vivado2025.2、MRMAC3.2正式许可Purchased、VP1502、GTM CAUI-4 Wide、Independent384 Non-Segmented；真实GT四lane串行环回，不是板卡光信道。最终gt-r6显式fast模式在116.88us完成全部验收，退出0；真实MAC/XPM/GTM及C12路径通过。证据与源hash见[confirmation](native_mrmac_2026-12-02/confirmation.json)。

实测：52帧发送；50帧好数据交付，共5629字节独立模式比对，覆盖60..107B全部48种末拍与1514B最大帧。首帧warmup只用于RX重同步；另一128B帧显式设置TX ERR并配置翻转最后FCS字节，要求真实bad_fcs事件、整帧丢弃及后续107B好帧恢复；真实MAC total/good各为52/51。每七拍暂停两拍的应用反压通过C12缓冲吸收。bad_fcs管理域采得3个高样本，不将其说成3个坏包；C12隔离计数为1，MAC good比total少1。

[Fullreview](../../docs/reviews/native-mrmac-20261202/REVIEW.md)保留早期并行MAC/PCS CSR失败、完整示例夹具错误和实际超时证据。已修正路径漂移、XSIM时钟表达式、watchdog宽度、未连接状态线、FCS注入语义与状态采样域；不强制MAC/GT输出或伪造对齐/计数。

fast明确使用AMD SIM_SPEED_UP缩短AM间隔，默认full不继承该定义。实际full模式、生产MAC管理控制器、板级pin/refclk/Si5341/光模块、双板互通及正式UALink承载均未签核。既有C15物理结果只属于C12内部夹具，不外推整系统时序。
