# C16 真实MRMAC MAC/PCS联仿 Fullreview

输入见input-manifest。单代理复核；与C17/C18同一集成批次。只在独立目录生成正式许可MRMAC3.2及真实XPM，不改HIFM或已有IP示例。早期范围为MAC/PCS并行环回，后按实际失败证据修订为完整AMD MRMAC+GTM串行联仿；始终不作板级签核。

- NM-01：用户口激励无法证明MRMAC/FCS接线。接受真实MRMAC生成配置与C12连接、原厂模式/收发/FEC寄存器顺序，逐字节独立oracle检查60..107/1514B、keep/last和buffer诊断；不得用收发计数相等替代payload校验。
- NM-02：原厂完整GTM示例加速仿真约50分钟CPU，且大部分启动等待不直接验证本增量。接受先用原生MAC/PCS并行接口同宽环回，明确排除GTM；fast仅显式指定、默认full，不将缩短AM间隔放入硬件。GT层仍保留原独立验证门禁。
- NM-03：生成端口随IP版本可能变动。接受从实际生成的模块头提取端口，严格验证核心数据/时钟口宽；未识别输入失败，禁用功能的输入显式0、未用输出空接，不复制厂商源码进公共仓库。

待实际工具、修改后复核与归档。

NM-04（验证入口）：首轮0.805us在首次CORE_VERSION读取时报错、尚未发帧。保留原日志与初版TB hash；增加AXI地址/resp/data诊断定位真实原因，不把父进程退出或运行时间打印当通过。最终脚本须检查初始化/对齐、完整字节oracle和非零CRC错误证据；空日志、0流量/CRC、缺对齐、Fatal负例均应拒绝。

首轮诊断确认CORE_VERSION读取resp=SLVERR而非payload问题。原AMD示例在GT/reset完成后等待400个管理周期；初版夹具仅30周期。接受仿真入口先对齐原示例启动间隔再读回；该固定等待只用于仿真，不作为生产控制器。CRC统计改在core域采样，避免390MHz采样丢失644MHz单周期脉冲。随后必须同版真实模型重测。

r3延长至400周期后仍SLVERR，故启动等待假设未证实，不能称修好。追加只读CORE_VERSION有界探测及APB响应诊断；写寄存器仍禁止错误后重试，所有正式数据验收仍要求响应成功。

r4诊断显示APB事务PREADY不应答，16周期桥超时。外部显式reset边沿实验仍未解决，启动边沿假设不成立。另发现诊断RO轮询在task返回后读取已撤销RRESP会误判，写检查仍抓到失败；最终删除诊断轮询，恢复在握手沿严格检查RRESP。原完整示例全局时间精度1fs，本夹具仅1ps；下一轮只对齐时间精度/时钟量化并保持严格CSR检查，验证是否为模型时基问题。

并行MAC实验在1fs仍失败，未证明模型可独立工作，转用完整AMD MRMAC+GTM仿真。保留旧入口为review文本，不作为备用成功路径。生产C16只使用同一完整GT示例及C12流替换，不force MAC/GT输出/计数或RX。首次完整生成后的入口因共享生成脚本cd导致相对info-script路径漂移，实际报找不到patcher；接受保存进入生成前的绝对源根，重新创建新目录运行，不覆盖失败证据。

NM-05：完整GT顶层中用层次隐式单bit clock net作为端口表达式，XSIM dataflow实际拒绝；接受改引用已显式声明的同一tx_axi_clk[0]/rx_axi_clk[0]向量元素，语义不变。
NM-06：full模式不能继承示例潜在SIM_SPEED_UP定义；接受两模式均先移除，再仅fast显式加入，记录实际defines；不将fast当标准线速。

NM-07 P1（夹具）：GTM展开实际报告watchdog的无尺寸3,000,000,000 literal被解释为负32bit delay，若运行会在0时刻触发watchdog。尚未开始数据验收。接受显式64bit延迟常量，保留诊断并重新展开；不得移除watchdog或把0时刻退出当通过。

调度修正：gt-r3旧内核仍在载入时误启动同项目重跑gt-r4，已按精确PID及本任务cwd停止这两个本任务进程，未触碰HIFM任务。两轮均标INTERRUPTED/SUPERSEDED，不作为运行通过；之后只用新目录顺序启动。

建议复核修订：NM-02/NM-03的原并行方案已撤销生产采用、仅归档。最终采用共享AMD完整示例生成入口、精确变换锚点与前后hash，数据/时钟采用原示例的显式向量端口；不维护两个生产仿真分支。C17/C18在原生模型展开期间作为同一集成批次推进，一起完成复核/提交/push。

NM-08 P1：gt-r5 在200us超时，tx/rx均0；发现示例exdes的stat_rx_aligned_0及stat_rx_bad_fcs_0仅声明而未连接，不能作为状态源。接受直接只读生成IP实例i_mrmac_100g_gtm_DUT的真实输出；不force状态。验收仍要求真实aligned/status及字节oracle，保存超时日志。
NM-09 P1：此前core域采样状态的建议错误，PG314 3.2明确bad_fcs属于s_axi_aclk，且不包含stomped FCS。TX ERR默认插入错误码也不保证bad_fcs脉冲。接受在生成TB显式设置TX CONFIG1 bits[22:21]=2（corrupt last FCS byte），回读0x00400c03，真实bad_fcs改在管理时钟采样；保留非零CRC门禁，不放宽验收。字段偏移由本次生成IP XML核对，模式含义依据AMD PG314 Aborting a Transmission。修改仅测试配置及夹具，生产RTL不变。
清单：修正真实IP层次路径→锚点/状态路径防回归；配置并回读corrupt模式→严格日志守卫；管理域统计→真实GT重测。先前core域描述是被本项撤销的历史建议。

## 修改后复核与验收

NM-01/04—09实际落实；NM-02/03原并行方案撤销，只作为失败探索归档，未增加第二套生产IP配置。gt-r6在真实AMD MAC/GTM/XPM、显式SIM_SPEED_UP下116.88us通过：tx52、rx50、独立5629字节、bad1、warmup1，真实MAC total52/good51各方向一致。bad_fcs管理域高样本3，不冒充精确坏包数；负帧后107B好帧恢复通过。所有8个远端消费源hash与本地一致；生产RTL未改。

本地全量96项中94通过、2项缺Vivado跳过；不是以跳过证明真实IP通过，真实IP证据另存C16日志。静态合同、ABI生成漂移检查通过。默认full仍未运行，本轮fast不是标准AM间隔/板级/整系统STA或正式UALink协议互通签核。HIFM/DDR薄绑定另见同批HB复核；无实卡访问或HIFM源修改。

归档仅去除工具文本日志的行尾空白/多余EOF空行；原始下载hash与仓库存储hash均保留于C16 confirmation，未修改错误/通过内容、源RTL或生成TB。

厂商示例仍有MMCM fractional模式BANDWIDTH警告、secureip位宽及未用端口警告，原日志保留；它们未阻止本轮真实字节/错误验收，但不据此认可板级时钟配置或消除综合/STA门禁。没有为消除警告修改厂商模型。
