# C21 fullreview与执行清单

基线9c428075edf263d0fab661d6d6a10ce1a8dd1627，初始worktree干净；单代理。规范Common2.0 §4.1—4.3 pp101—104及§2.7.8 p71逐段复核。

|ID/优先级|发现/风险与证据|建议复核及执行/验收|
|---|---|---|
|CN-01 P1|UPLI_STANDARD_BOUNDARY表把所有信用同数据一样统称握手完成，但§4.3明确方向信用与双向beat资格不同，集成可能产生等待环|接受，修成两个方向信用许可和四信号beat许可；RTL测试单方向先信用、不等另一方向，不改C20计数语义|
|CN-02 P1|§4.1解除reset后至少一周期不能ClkReq；直接start跟reset解除容易同沿重连|接受，armed空周期、Req/Ack寄存保持；测试最早请求和再次reset|
|CN-03 P1|§4.3 Ack之前必须真实准备接收，控制信号保持到reset；不能用disable撤回|接受，rx_prepared门控Ack，准备下降/peer控制回落只fault隔离，Req/Ack不撤销；start下降无断开|
|CN-04 P1|Originator等对方连接违反§4.3且会死锁，Completer可以等|接受，角色参数与可选Completer等待，Originator请求路径不依赖peer；三种顺序/延迟随机测试和变异|
|CN-05 P2|控制路径不能把peer combinational信号直接扇到发送有效/ready；同步域不能任意增加CDC同步器|接受，单域、寄存许可、注册物理夹具250MHz，只验内部路径；外部IO/生产控制保护仍OPEN|

清单：冻结本合同→实现新leaf与自检RTL/负例→真实VP1502综合/place/route及setup/hold→按实际失败修正→变更后复核/回归→提交push确认远端，再开始发射控制。无HIFM改动，不新增时钟门控/复位恢复协议；图逻辑连接不变，现有OmniGraffle图不充当标准周期图。

CN-06 P2（实际夹具错误）：首轮占位符替换误改WAIT_FOR_ORIGINATOR标识符；修成唯一占位符。随后布尔向量输出True/False导致fscanf失败；修成显式整数。保留两轮失败，不把编译失败当功能通过。RTL未以修改行为绕过。增加两侧真实RTL相连三种启动顺序×Completer等待/独立两模式，验证无死锁及start回落后握手保持。

CN-07 P1（真实接口失败）：初稿credit_rx_q在本地Ack后再晚一拍，合法对端可在Ack高后立即组合公布信用，C20沿采样时旧许可0，丢第一笔；before-first-credit-fix复现count=0。修订CN-05：发送许可可保守寄存，接收许可必须从保持型本地Ack直接给出（Ack承诺对端Req已看到且接收路径已准备），不串peer原始输入、不额外延迟。接受并先修合同/oracle，再RTL；新增C20真实计账联接立即返回反例，旧结果不得用于新版物理证明。早期物理r1若完成仅调查证据，最终必须r2新源码重跑。

CN-08 P1（真实物理警告）：r2小样规模低于自动全局时钟插入门限，Timing38-242指出OOC clk未设置HD.CLK_SRC，无法估计真实clock delay/skew；即使setup/hold数值非负也不能当本轮要求的物理证据。接受在夹具显式实例化BUFG、保留相同4ns约束，以r3新源码重新综合/place/route；不加false_path/人为时钟延迟规避。r2仅调查，最终检查无Timing38-242、内部无未约束端点及真实时钟路径。

CN-09 P2：新增警告门禁初稿not in漏写in，静态入口SyntaxError；原失败留证，修正语法并重新运行整份静态检查。物理/RTL源码未变，不重跑相同物理结果。
