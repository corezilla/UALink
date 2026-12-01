# 100G完整示例与接口接线 Fullreview

基线/初始脚本hash见input-manifest；单代理，复核生成范围、板卡隔离、配置回读、仿真oracle与时序边界。沿用现有HIFM基座，不提交AMD生成源码/缓存或许可。

| 发现 | 建议复核及修改清单 | 可观察验收 |
|---|---|---|
| ME-01 P2：生成脚本只有生成前回读，缺生成后回读；默认接口/FEC可能被回调变更 | 接受：生成前后读回关键配置，显式冻结本批用户接口模式，记录GT实例/时钟/FEC实际值 | Vivado修订探针实际通过；配置与接口表相符 |
| ME-02 P1（验证证据）：launch_simulation返回不等于厂商loopback测试通过，TB失败也可能$finish正常结束 | 接受：要求真实Test PASS和Test Completed Successfully，拒绝FAILED、AXI错误及缺结束标记；对同一生产判定函数做失败/截断负例 | 实际仿真结果如实归类，正常/失败/缺标记测试通过 |
| ME-03 P2：厂商示例带CIPS/GPIO/SmartConnect和示例XDC，直接合入会重复HIFM管理并误用示例板引脚/异步例外 | 接受：示例只作GT/时钟/复位与独立验证依据；报告逐项标出移植边界，board_pin_validated保持false | 不改变HIFM、无板级下载，GT/refclk未冻结项仍OPEN |

ME-04 P2（运行资源）：首轮XSim的xelab --mt auto实际启动78线程，general.maxThreads=1不限制xelab。接受：仿真脚本显式xsim.elaborate.mt_level=8；修订轮记录实际命令，避免与HIFM现有任务争用。首轮不据此称单线程。

ME-05 P1（oracle）：检查厂商TB发现仅比较TX/RX相等，0==0也可Test PASS。接受：额外要求四项PACKETS/GOOD_PACKETS/BYTES/GOOD_BYTES为十进制非零且收发相等，缺统计/X/零/不匹配一律失败；不把厂商PASS字符串当独立充分证明。

首轮完整速率运行已到GT复位序列，尚无MAC收发统计；仅停止本任务r1目录内xsimk，保留partial log，不标PASS。首个smoke按PG314显式选择fast模式，缩短AM间隔，禁止外推完整速率/硬件；脚本默认full，fast必须显式请求。完整速率验收仍OPEN。

ME-05二次复核补充：仅逐项非零/收发相等仍可允许total>good。先加手工负例并实际复现失败（[修改前失败](oracle-total-good-before-fix.txt)），再修正生产oracle要求total==good；该predicate修订只需对实际日志后验校验，不需要重新运行未改变的GT模型。未隐去中间失败。

## 修改后复核

- ME-01：r2修订生成脚本在Vivado2025.2实际完成，精确器件/4项配置生成前后回读通过；生成MRMAC+gtwiz_versal和clock wizard的实际清单已归档。
- ME-02/05：r3生产脚本实际通过fast环回；RX aligned，TX/RX各28帧、8624字节，total==good且非零，真实PASS/完成标记齐全。实际运行脚本与本地候选hash一致。保留中间失败复现与修正后负例，不仅看父进程退出0。
- ME-03/06：新增合同/厂家清单与活动入口一致，明确HIFM复用和真实板级pin/clock/module OPEN；没有将示例CIPS/SmartConnect替换为新基座或改原HIFM。
- ME-04：r3实际xelab命令为--mt 8；r1完整速率和r2单线程试验均主动中止并留证，未标通过。
- 60项unittest通过；check_design_contracts、generate_shell_abi --check与diff空白检查通过。未运行外部STD完整schema/批准；仅9条metadata基本一致性。
- 修改后单代理自审未发现新的必须修正项。没有新增Core/光口产品RTL、硬件下载或HIFM改动；本批是可复现的完整IP示例生成、真实接口合同和集成仿真支持。

仍OPEN：完整速率仿真、真实GT/pin/refclk与module控制映射、板级clock告警/约束确认、生产buffer/CDC、Core承载、集成STA/DRC/PDI、双板链路及原生UALink互通。fast不会替代这些验收。

线程复核补充：实际查询2025.2支持auto/off/2/4/8/16/32。r2为off，单线程编译耗时较长，仅中止本任务elaborator；r3修订为固定8线程，仍禁用自动扩展。r2不标仿真通过。

ME-06 P2（活动入口一致性）：平台README仍写“补齐板级工程”，baseline中的P0未枚举路径也容易被当作缺少HIFM基座。接受：入口明确复用HIFM既有top/BD/基础XDC；baseline增加现行复用说明，不篡改P0历史测量/未知实物字段；IP目录增加生成入口链接。验证仓库链接和声明一致性，不重验基础工程或修改HIFM。

告警复核：AMD生成模型存在MMCME5-25启动警告和位宽/未用端口告警。接受保留证据、限定功能smoke范围；不无依据改供应商模型或屏蔽告警，板级clock/STA正确性继续OPEN。
