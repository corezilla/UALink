"""Build editable OmniGraffle vector sheets from a shared layout description.
Uses the project's existing OmniGraffle 7 document schema. No rasterized nodes.
Open/export the resulting .graffle in OmniGraffle for native visual verification.
"""
from pathlib import Path
import copy, json, plistlib, shutil
from datetime import datetime, timezone

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'docs/assets'
NATIVE = ROOT / 'docs/architecture'
BUILD = ROOT / 'build/omnigraffle_revision_20261201'
INK=(.10,.17,.26)
PALETTE={
 'blue':((.90,.95,1),(.25,.47,.73)),
 'green':((.90,.97,.94),(.27,.57,.43)),
 'amber':((1,.96,.87),(.75,.55,.25)),
 'purple':((.95,.92,.99),(.55,.40,.75)),
 'red':((1,.93,.91),(.78,.35,.30)),
 'gray':((.95,.96,.98),(.62,.68,.75)),
 'white':((1,1,1),(.73,.78,.84)),
}
PAGES=[]
class Page:
 def __init__(self,n,title,slug,subtitle,h=1230):
  self.n=n;self.title=title;self.slug=slug;self.w=1760;self.h=h;self.nodes=[];self.edges=[];self.ids={}
  self.label('title',40,28,1500,55,title,34,bold=True)
  self.label('subtitle',40,92,1670,40,subtitle,19)
  self.label('draft',1430,30,290,42,'设计草案  ·  2026-12-01',16)
  self.label('footer',40,h-45,1680,30,f'{n:02d} / 17   ·   HIFM 基座复用 · 验证构建替换业务 · 本图为设计，非已实现或通过标准互通。',15)
  PAGES.append(self)
 def box(self,key,x,y,w,h,text,p='blue',size=21,bg=False,shape='Rectangle',bold=False):
  item=dict(key=key,x=x,y=y,w=w,h=h,text=text,p=p,size=size,bg=bg,shape=shape,bold=bold,label=False)
  self.nodes.append(item);self.ids[key]=item;return key
 def label(self,key,x,y,w,h,text,size=18,bold=False):
  self.box(key,x,y,w,h,text,'white',size,bold=bold);self.ids[key]['label']=True;return key
 def region(self,key,x,y,w,h,title,p='gray'):
  self.box(key,x,y,w,h,'',p,bg=True)
  self.label(key+'_title',x+20,y+10,w-40,34,title,21,True)
 def point(self,key,side):
  a=self.ids[key];return {'N':(a['x']+a['w']/2,a['y']),'S':(a['x']+a['w']/2,a['y']+a['h']),'W':(a['x'],a['y']+a['h']/2),'E':(a['x']+a['w'],a['y']+a['h']/2)}[side]
 def edge(self,a,b,sa='S',sb='N',via=(),color='blue',both=False,dash=False,label=None,lp=None):
  pts=[self.point(a,sa),*via,self.point(b,sb)]
  self.edges.append(dict(a=a,b=b,sa=sa,sb=sb,points=pts,color=color,both=both,dash=dash))
  if label and lp:self.label('edge_label_'+str(len(self.edges)),*lp,label,16)

# 03: end-to-end architecture
p=Page(3,'总体架构：HIFM 基座 + UALink 验证业务','03_System_Architecture','HIFM 基座不变，验证构建暂不实例化原业务；接入独立核心及发生/校验逻辑。',1270)
p.region('host',40,150,1680,300,'主机侧 · 调试、自动测试与平台访问','purple')
p.box('apps',80,210,690,80,'ualctl 人工调试  /  ualtest 自动测试\n统一配置、运行、诊断与结果归档','purple')
p.box('lib',850,210,400,80,'libualtest 公共控制库\nABI · 状态 · 提交/等待/结果','purple')
p.box('reports',1330,210,350,80,'JSON / 报告 / 复现证据\n双方版本、配置、seed、首错','gray',20)
p.box('driver',850,345,400,65,'HIFM 现有访问库 / 驱动\nUALink 资源绑定（薄层）','purple',19)
p.box('platform',1330,345,350,65,'HIFM 已有服务\n寄存器 / PCIe / DMA / DDR','amber',19)
p.label('h_note',80,340,690,75,'主机负责控制与归档；持续压力由 FPGA 发生器承担。\n硬件访问失败不能自动切换为模型并输出 PASS。',19)
p.edge('apps','lib','E','W');p.edge('lib','reports','E','W',color='gray');p.edge('lib','driver');p.edge('driver','platform','E','W',color='amber')
p.region('shell',40,490,1680,675,'HIFM FPGA 基座（复用）· 验证构建以 UALink 替换原业务','amber')
p.box('ctrl',80,555,320,80,'M07 运行控制 / 结果锁存\n有限任务 · 停止与收束')
p.box('csr',850,555,400,80,'M06 新增寄存器 / 状态字段\n通过 HIFM 已有访问与分发')
p.box('diag',1330,555,350,80,'一致性快照 / 首错\n计数、上下文与通知')
p.box('generator',80,715,320,155,'M07 流量发生器 + 响应校验\n按实际握手发流\n预置期望、tag/数据/状态比对',size=21)
p.region('core_region',480,675,770,330,'独立 UALink IP Core','green')
p.box('orig',520,745,300,95,'M01 Originator / 准入\n本地请求 / 返回结果','green',22)
p.box('comp',900,745,300,95,'M01 Completer / 组装\n远端请求 / 存储结果','green',22)
p.box('tldl',520,900,680,70,'M02 TL / M03 DL：流控、顺序、CRC 与重放','green',22)
p.box('mem_adapter',1330,695,350,90,'M04 存储业务适配\n范围 / 权限 / 请求与完成','blue',21)
p.box('mem',1330,820,350,90,'HIFM DDR（复用）\nUALink buffer / 管理准备与读回','amber',19)
p.box('adapter',520,1060,680,65,'链路适配 + 有限注入 hook（位于核心之外）','amber',21)
p.box('phy',80,1060,320,65,'HIFM 基础时钟 / 复位\n光口专用部分本项目新增','amber',18)
p.box('peer',1330,1060,350,65,'M05 新增光口子系统 ↔ 对端\n控制器 / PCS / SerDes','blue',19)
p.edge('driver','csr',color='purple',both=True)
p.edge('csr','ctrl','W','E');p.edge('csr','diag','E','W',both=True)
p.edge('ctrl','generator');p.edge('generator','orig','E','W',both=True)
p.edge('comp','mem_adapter','E','W',both=True)
p.edge('mem_adapter','mem',both=True,color='amber')
p.edge('orig','tldl',via=[(670,865),(860,865)],both=True)
p.edge('comp','tldl',via=[(1050,865),(860,865)],both=True)
p.edge('tldl','adapter',both=True);p.edge('adapter','peer','E','W',both=True,color='amber')
p.edge('phy','adapter','E','W',both=True,color='amber')
p.label('core_note',80,925,320,72,'验证构建暂不实例化原业务\n保留原源码，不复制平台。',18)
p.label('mode_note',1280,920,410,72,'蓝：新增验证业务   绿：独立核\n紫：主机软件   琥珀：HIFM 基座',18)

# 04: hardware wrapper
p=Page(4,'FPGA 硬件架构：HIFM 基座上的业务替换','04_FPGA_Test_Shell','保留 HIFM 寄存器、PCIe/DMA、DDR/NoC 与平台服务；只替换验证构建的业务连接。',1290)
p.region('wrapper',40,155,1680,1035,'HIFM 基座（复用）+ UALink 验证业务（新增）','amber')
p.box('host_if',80,220,390,95,'HIFM 已有管理 / PCIe 通路\n寄存器与 DMA 服务复用','amber',20)
p.box('csr',570,220,420,95,'HIFM 寄存器分发 + UALink 字段\n独立子窗口 / mailbox')
p.box('run',1090,220,590,95,'shell_run_ctrl\n单任务 · BUSY 保护 · 结果未消费不得覆盖')
p.edge('host_if','csr','E','W',both=True,color='amber');p.edge('csr','run','E','W',both=True)
p.box('gen',80,445,350,135,'shell_traffic_gen\n有限 read/write/ADD64\n模式数据 / staged payload')
p.box('score',80,685,350,135,'shell_scoreboard\n独立期望 · 数据/身份校验\n原子旧值集合与首错')
p.region('core',550,390,660,540,'独立 IP Core · 公开接口与事件','green')
p.box('app_o',590,465,270,90,'UPLI Originator\n请求与响应','green')
p.box('app_c',900,465,270,90,'UPLI Completer\n请求与响应','green')
p.box('tl',590,630,580,90,'TL：信用 / 关联 / 顺序\n正式编码与 VC/pool 待冻结','green')
p.box('dl',590,805,580,80,'DL：完整性 / 序号 / 重放','green')
p.box('memory',1330,445,350,135,'存储业务适配（新增）\n只做请求/完成与范围检查\n接入 HIFM 已有 DDR 读写口')
p.box('ram',1330,685,350,135,'HIFM DDR / NoC（复用）\nUALink 独立测试区\n准备 / 读回沿用 HIFM','amber')
p.edge('gen','app_o','E','W');p.edge('app_o','score','W','E',via=[(500,510),(500,752)])
p.edge('app_c','memory','E','W',both=True);p.edge('memory','ram',both=True)
p.edge('app_o','tl',via=[(725,595),(880,595)],both=True)
p.edge('app_c','tl',via=[(1035,595),(880,595)],both=True)
p.edge('tl','dl',both=True)
p.box('hook',570,1010,620,85,'shell_fault_hook + transport adapter\n域 / 方向 / 次数明确；不支持即拒绝','amber',21)
p.edge('dl','hook',both=True,color='amber')
p.box('peer',1330,1010,350,85,'新增光口控制 / PCS / SerDes\n板上模块 / 线缆 ↔ 对端','blue',20)
p.edge('hook','peer','E','W',both=True,color='amber')
p.box('observe',80,1010,350,85,'shell_snapshot / 首错\n跨域握手 · 冻结读回')
p.edge('score','observe','W','W',via=[(60,752),(60,1052)],color='gray')
p.edge('hook','observe','W','E',dash=True,color='gray')
p.label('observe_note',80,885,350,85,'核心导出事件/状态；\n壳聚合统计，软件读取快照。\nDL ACK ≠ 远端写完成。',18)
p.edge('run','gen','S','N',via=[(1385,350),(255,350)])
p.edge('run','memory','S','N',via=[(1385,355),(1505,355)])
p.label('ctrl_note',770,347,480,30,'控制：配置、发流、停止；不搬运持续 payload',16)
p.label('boundary_note',1235,865,440,115,'模块职责\n复用：HIFM 寄存器/PCIe/DDR\n核心：标准协议行为\n测试壳：运行、校验、注入和可观测性',19)

# 05: host stack
p=Page(5,'主机软件架构：复用 HIFM 访问库与驱动','05_Host_Software','UALink CLI / 测试逻辑调用 HIFM 现有访问 API；不新增寄存器、PCIe 或 DDR 读写实现。',1200)
p.region('apps',40,160,1680,180,'工具与自动化','purple')
p.box('cli',80,220,460,85,'ualctl\ninfo / prepare / run / result / snapshot','purple',21)
p.box('runner',650,220,460,85,'ualtest / Python runner\n拓扑、seed、双端编排、报告','purple',21)
p.box('out',1220,220,460,85,'机器可读结果\nJSON stdout · 日志 stderr','gray',21)
p.region('sdk',40,410,1180,255,'libualtest · 公共控制库','purple')
p.box('probe',80,475,320,130,'发现 / ABI / 能力\n窗口长度、构建模式\n不兼容时禁止写入','purple',21)
p.box('job',450,475,330,130,'测试运行 API\n配置、提交、等待、结果\n单命令短锁 / run_id','purple',21)
p.box('recovery',830,475,350,130,'诊断与收束\n首错、快照、abort/drain\n超时不自动重发业务','purple',21)
p.edge('cli','probe',via=[(310,375),(240,375)])
p.edge('runner','job',via=[(880,375),(615,375)])
p.edge('job','out','E','S',via=[(805,540),(805,385),(1450,385)],color='gray')
p.box('policy',1280,435,400,205,'统一状态与错误\nPASS / FAIL / UNKNOWN\nBUSY / NOT_SUPPORTED\n\n设备访问失败不能转模拟 PASS','red',22)
p.region('platform',40,735,1180,210,'HIFM 现有主机访问机制 · UALink 仅绑定独立资源','amber')
p.box('adapter',80,800,470,110,'UALink 资源绑定（薄层）\nCSR_BASE / DDR_BASE + offset\n转发 HIFM 现有访问 API','amber',21)
p.box('driver',650,800,530,110,'HIFM 现有驱动与访问库\n寄存器 / DDR 上下传 / PCIe DMA\n同一设备与同一套机制','amber',20)
p.edge('probe','adapter',via=[(240,700),(315,700)])
p.edge('job','adapter',via=[(615,700),(315,700)])
p.edge('recovery','driver',via=[(1005,700),(915,700)])
p.edge('adapter','driver','E','W',both=True,color='amber')
p.box('device',650,1010,530,75,'真实设备：测试壳 → 独立 IP Core','blue',22)
p.edge('driver','device',both=True,color='amber')
p.box('testback',1280,790,400,285,'软件测试依赖注入\n\nHAL mock：软件合同\nRTL backend：真实壳联合仿真\n\n两者分别报告，不算实板。\n跨主机入口由拓扑显式指定。','gray',21)
p.label('software_note',65,1010,505,90,'默认同步运行；异步仅限有限板上任务。\n缓冲生命期到 DMA 确认停止为止。\nstdout、退出码和结果 schema 保持稳定。',19)

# 06: normal swimlane
p=Page(6,'端到端正常流程：准备 → 发流 → 校验 → 结果','06_End_to_End_Flow','泳道展示控制权与完成事实；测试任务的接受、远端提交与结果消费是不同事件。',1510)
lanes=[('sw',40,380,'主机 CLI / 控制库','purple'),('shell',440,390,'FPGA 测试壳','blue'),('core',850,400,'独立核心 / 链路','green'),('target',1270,450,'对端 / HIFM DDR 测试区','amber')]
for key,x,w,title,col in lanes:p.region('lane_'+key,x,160,w,1230,title,col)
p.box('discover',65,230,330,80,'发现设备并检查\nABI / 能力 / 实际模式','purple',20)
p.box('prepare',65,385,330,85,'经 HIFM 接口准备双方\n各自独立 DDR 测试区','purple',20)
p.box('submit',65,565,330,95,'经 HIFM 寄存器访问\n写齐完整配置 / 有序 SUBMIT','purple',20)
p.box('validate',465,565,340,95,'完整元组先锁存 / owner 验证\n不合法：拒绝且不发流','blue',20)
p.box('generate',465,755,340,95,'有限任务发生器\n按实际准入发请求','blue',20)
p.box('transport',875,755,350,95,'UPLI / TL / DL\n信用、序号、完整性/重放','green',20)
p.box('commit',1295,755,400,95,'接收完整请求 / 操作数\n存储提交后产生响应','amber',20)
p.box('verify',465,955,340,95,'响应检查 + 停止本地新发起\n等待本 job 请求与相关搬运收束','blue',20)
p.box('response',875,955,350,95,'返回完整状态/数据\n去重后交给应用侧','green',20)
p.box('result',465,1145,340,100,'锁存 128 B 结果\nRESULT_HELD + 通知\n旧结果未消费不得覆盖','blue',20)
p.box('readresult',65,1145,330,100,'核对 run_id / 结果序号\n数据、计数、首错归档\nACK_RESULT 后可下一任务','purple',19)
p.edge('discover','prepare',color='purple');p.edge('prepare','submit',color='purple')
p.edge('submit','validate','E','W');p.edge('validate','generate');p.edge('generate','transport','E','W')
p.edge('transport','commit','E','W',color='green')
p.edge('commit','response','S','E',via=[(1495,1002)],color='green')
p.edge('response','verify','W','E',color='green');p.edge('verify','result')
p.edge('result','readresult','W','E',color='purple')
p.box('targetready',1295,385,400,85,'目标初始化完成 / TARGET OPEN\nrunner 确认生效后才发起','amber',20)
p.edge('prepare','targetready','E','W',via=[(420,427),(420,515),(1260,515),(1260,427)],color='purple',dash=True)
p.edge('targetready','commit',color='amber')
p.box('timingnote',875,1150,820,110,'job PASS ≠ 工作流数据 PASS\nWRITE 响应不证明 payload；双方停源 / 排空后 CLOSE。\n独立读回比对及区域无引用，才发布最终数据结论。','green',20)
p.box('phase1',875,550,350,135,'完成事件必须区分\nMMIO 写完成 ≠ 命令已接受\nDL ACK ≠ 远端存储完成','white',19)

# 07: fault flow
p=Page(7,'异常与停止流程：先保留事实，再收束资源','07_Fault_Recovery_Flow','链路、数据或主机异常不能被解释为“远端未执行”；未知结果禁止自动重发写/原子业务。',1270)
p.box('event',580,175,600,85,'故障 / 超时 / abort / 设备失联','red',24)
p.box('stop',580,330,600,90,'停止本地新发起，保留接收 / 控制进展；锁存首错\n不覆盖已占用缓冲，不清除旧证据','red',22)
p.box('drain',580,510,600,90,'DRAINING：处理已接受请求\n等待事务与本测试相关搬运收束','blue',22)
p.box('known',580,690,600,95,'是否取得可靠完成事实，且 DMA 可安全停止？','amber',22,shape='Rectangle')
p.box('abort',80,890,660,110,'是：结果明确\n已发出的结果可对账；有限任务被中止则 ABORTED\n满足完整任务与校验条件才允许 PASS','green',21)
p.box('unknown',1020,890,660,110,'否：TIMEOUT_UNKNOWN / 失联\n远端可能已经写入或执行原子操作\n记录未解决数量；不自动重新提交','red',21)
p.box('archive',580,1100,600,80,'软件归档 → 显式恢复 / 接管 / 停止\n确认 quiesce 后才释放仍被设备引用的主机缓冲','purple',20)
p.edge('event','stop',color='red');p.edge('stop','drain');p.edge('drain','known')
p.edge('known','abort','S','N',via=[(880,835),(410,835)],color='green',label='结果已知',lp=(435,800,180,28))
p.edge('known','unknown','S','N',via=[(880,835),(1350,835)],color='red',label='未知 / 不能收束',lp=(1110,800,200,28))
p.edge('abort','archive','S','W',via=[(410,1140)],color='purple')
p.edge('unknown','archive','S','E',via=[(1350,1140)],color='purple')
p.box('hostfail',80,330,360,270,'主机进程退出\n\n同步：按关闭合同停止/收束\n异步：仅有限板上任务可脱离\n后继进程先读现有 run_id\n不盲目重复提交','gray',20)
p.box('reset',1320,330,360,270,'复位边界\n\n先停止/收束，必要时 UNKNOWN\n控制 reset 保留锁存结果/首错\n掉电丢状态：软件报告失联\n不声称远端已回滚','gray',20)
p.edge('hostfail','stop','E','W',via=[(510,465),(510,375)],color='gray',dash=True)
p.edge('reset','drain','W','E',via=[(1250,465),(1250,555)],color='gray',dash=True)

# 08: state machine
p=Page(8,'测试壳状态机：任务与结果的所有权','08_Test_Run_State_Machine','项目私有运行状态，不是标准 DL 状态机；run_id 只关联这一个有限测试。',1130)
for key,x,y,w,h,text,col in [
 ('idle',70,250,290,105,'IDLE\n允许配置 / 准备窗口','gray'),
 ('validate',490,250,320,105,'VALIDATE\n完整写入 / 能力 / 范围检查','blue'),
 ('prepared',940,250,320,105,'PREPARED\n配置已冻结 / 资源已就绪','blue'),
 ('running',1380,250,300,105,'RUNNING\n发生器发流 / 校验器接收','blue'),
 ('draining',1380,570,300,105,'DRAINING\n停止准入 / 收束在途请求','amber'),
 ('held',820,570,350,105,'RESULT_HELD\n结果不可变，等待显式消费','green'),
 ('fault',220,570,340,105,'FAULT\n保留证据，等待显式处理\n结果可能为 UNKNOWN','red')]:p.box(key,x,y,w,h,text,col,21)
p.edge('idle','validate','E','W',label='SUBMIT',lp=(365,265,125,28))
p.edge('validate','prepared','E','W',label='接受并锁存',lp=(815,265,125,28))
p.edge('prepared','running','E','W',label='启动',lp=(1262,265,110,28))
p.edge('running','draining',label='数量达到 / abort / 超时',lp=(1390,445,300,30),color='amber')
p.edge('draining','held','W','E',color='green',label='形成可靠结果',lp=(1175,585,200,28))
p.edge('draining','fault','S','S',via=[(1530,780),(390,780)],color='red',label='不能确认 / 不能安全收束',lp=(660,748,370,28))
p.edge('held','idle','N','S',via=[(995,435),(215,435)],color='green',label='读结果并 ACK_RESULT',lp=(290,408,290,28))
p.edge('validate','idle','N','N',via=[(650,200),(215,200)],color='red',label='拒绝：不发任何测试事务',lp=(270,165,380,28))
p.edge('fault','held','E','W',color='red',label='保存异常结果',lp=(575,585,240,28))
p.box('rules',70,880,1610,135,'所有权规则\n① 请求/数据未写齐不能 SUBMIT；运行中不能改活动配置。\n② RESULT_HELD 之前不能消费结果，ACK_RESULT 之前不能覆盖旧结果。\n③ 已提交操作未获完整结果时保守报告 UNKNOWN；核心重放与壳测试状态分开。','white',22)

# 09: staged physical closure learned from FC4 R6-R15
p=Page(9,'逐级开放：每次一个增量，保留时序基线','09_Implementation_and_Verification','从已交付 HIFM 基座开始；不重做基础核对。构建裁剪不等于运行 ENABLE=0。',1400)
columns=[(70,430,'硬件 / 本次唯一新增','green'),(665,430,'软件与独立刺激','purple'),(1260,430,'物理证据 / 阶段出口','blue')]
for x,w,title,col in columns:p.region('lane'+str(x),x,160,w,1100,title,col)
rows=[
 (225,'U0  基座交接','采用确定 HIFM 版本 / 约束\n原业务与新增模块暂不实例化','消费已有接口 / 报告 / 构建指纹\n不重做 HIFM P0','保留 / 移除实例与约束范围\n基座未交付则集成准入开放'),
 (375,'U1  最小寄存器','ID / 配置暂存 / 必要状态\n绑定独立 DDR 子区','既有管理通道直接读写\n停业务时钟 / 消息背压','管理域时序 / 地址与 CE\n大诊断后台保持关闭'),
 (525,'U2  独立光口','控制器 / 分域复位 / CDC\n收发暂存 / 最小发生校验','独立环回 / 双板数据模式\n错误状态与管理读回','生产接口宽度映射小样\n本阶段集成 route / CDC'),
 (675,'U3  最小 Core','必要控制 / 信用 / replay\n片内 local_pair / 有限并发','独立向量 / 背压 / 错误\n不冒充正式 PHY 互通','RAM / SRL / 浅队列映射\n前级 / 本级 / 后级 min-max'),
 (825,'U4  DDR 业务适配','staged 预取 / target 权限\n返回路由 / 可见性 / 先单在途','初始化 / 请求 / 收束 / 读回\n迟到响应与数据归属','真实 HIFM 握手 / RAM EN\n不新增 DDR 或 DMA 平台'),
 (975,'U5  光口-Core-DDR','接入已验收模块\n单向 → 双向 / 有限流量','两端配置 / 数据与状态对账\n断链 / 重新授权','全部实例联合 post-route\n完整 ready / CDC / 尾流预算'),
 (1125,'U6  扩容与诊断','逐次加并发 / 深度\n再逐项开快照 / 注入 / 诊断','持续压力 / 失败短用例\n冻结版本后整机后仿','每版重查旧组退化与新违规\n最终规模仍需完整验收')]
for y,title,hw,sw,ev in rows:
 p.box('h'+str(y),95,y,380,100,title+'\n'+hw,'green',19)
 p.box('s'+str(y),690,y,380,100,title+'\n'+sw,'purple',19)
 p.box('e'+str(y),1285,y,380,100,title+'\n'+ev,'blue',19)
 p.edge('h'+str(y),'s'+str(y),'E','W',dash=True,color='gray')
 p.edge('s'+str(y),'e'+str(y),'E','W',color='blue')
for a,b in zip(rows,rows[1:]):
 for pre in ('h','s','e'):p.edge(pre+str(a[0]),pre+str(b[0]),color='gray')
p.label('status',70,1290,1620,55,'各 U 阶段为待实现计划；模型通过不等于物理实现通过。未通过当前增量，不叠加下一功能。',22,True)

# Native format writer: clone schema, then emit real shapes and attached lines.

# 10: buffer placement and optical cooperation, reviewed contract
p=Page(10,'Buffer 与光口：所有权、暂存和背压','10_Buffer_and_Optical','DDR 是业务数据区；片内 FIFO / replay / CDC 是协议资源，独立分配与回收。',1510)
p.box('manage',80,180,430,125,'HIFM 管理通道（复用）\n准备 / 事后读回 DDR\n运行时只读状态；活动区禁止改写','purple',21)
p.box('ddr',600,180,1080,125,'HIFM DDR / 仲裁 / 完成服务（复用）\nstaged / expected 只读区  |  peer-target 授权区\n分区与权限检查；管理访问和 UALink 访问有明确交接','amber',23)
p.edge('manage','ddr','E','W',both=True,color='purple')
p.box('fetch',80,390,430,110,'本地 staged 预取 / 模式发生器\n先完整取数并冻结（首版 ≤256 B）\nREAD 返回在线校验，不隐式落 DDR','blue',20)
p.box('core',600,390,680,110,'独立 UALink Core · UPLI / TL\nOriginator ↔ 本地测试  |  Completer ↔ target\n请求/响应准入先预留，完成后按条件回收','green',22)
p.box('target',1360,390,320,110,'存储业务适配\n范围 / 权限 / 返回路由\n数据可见后生成完成','blue',20)
p.edge('ddr','fetch','W','N',via=[(550,242),(550,350),(295,350)],color='amber')
p.edge('fetch','core','E','W',both=True)
p.edge('core','target','E','W',both=True)
p.edge('target','ddr','N','S',via=[(1520,350),(1140,350)],both=True,color='amber')
p.box('protocol',600,600,680,140,'Core · TL RX / response FIFO + DL replay\n片内存储，不能用 DDR 空闲量直接授信\nTL 信用 ≠ DL ACK ≠ DDR 完成 ≠ 应用消费','green',23)
p.edge('core','protocol',both=True)
p.box('adapt',600,850,680,110,'核心外适配 + CDC / 弹性寄存 / 整单元暂存\n切断长 ready 链；新增流水延迟计入尾流容量\n数据 / tag / last 同步推进；setup 与 hold 都验收','blue',21)
p.edge('protocol','adapt',both=True)
p.box('optical',600,1070,680,100,'光口子系统（本项目新增，随 Core 合入）\n控制器 / PCS / FEC / SerDes 集成\n专用时钟复位 / 状态统计，先独立收发验证','blue',21)
p.edge('adapt','optical',both=True,color='amber')
p.box('peer',600,1260,680,85,'光模块 / 线缆 ↔ 对端\n串行 RX 不能直接用 ready 暂停','amber',22)
p.edge('optical','peer',both=True,color='amber')
p.box('ownership',80,600,430,430,'DDR 所有权\n\nPREPARE：关闭远端准入，管理初始化\nARM：等待可见，冻结源，双端确认\nRUN：核心持有，管理只读状态\nDRAIN：先双端停源，再 CLOSE / 排空\nREADBACK：无引用 / 无旧帧才交回\n\nabort 不取消已接受的 DDR 写入\n旧返回未收束，不复用槽与区域','purple',21)
p.box('flow',1360,600,320,580,'背压与进展\n\nDDR 停顿 → 保留请求\n→ 延后归还真实信用\n→ 限制后续发送\n\nRX FIFO 覆盖授信在途、\n反应尾流、整单元和 CDC\n\n控制 / ACK / 响应需有界进展\n不能被数据队列堵死\n\n光口速率、ACK RTT、\nDDR 读写量分别预算\n未知参数阻止线速声明','red',21)
p.label('limits',80,1110,430,240,'首版约束\n\n不新增 DDR / PCIe / 驱动\n不把普通 MAC 当原生 UALink PHY\n光口子系统在本项目实现\n时序 / CDC 与容量联合冻结',21)


# 11-17: added modules only; HIFM reused blocks remain references.
MODULE_VIEWS = [(11, '应用准入 / UPLI 适配', '11_App_Admission', ['应用请求 / 数据\\n工程 app 接口', '捕获 / 槽位与容量预留\\n阻塞字段保持', '完整组装 / TL 交付\\n正式 UPLI 映射待冻结', '响应保持 / 应用消费\\n消费后才归还 tag'], ['outstanding 槽\\n身份 / 长度 / 未解决事实', '请求数据 + BE 暂存\\n全部到齐再交付', '响应预留 / 返回保持\\n不和 replay 共用计数'], 'TL / 本地发生校验 / target 适配', 'valid 不依赖下游 ready；源 data/tag/last 同步；正式 UPLI 属性 / 信用接口仍为 OI-01/02。'), (12, 'TL 关联、信用与 codec', '12_TL', ['app 语义请求 / 响应\\n完整事务边界', '关联 / 排序 / 分类队列\\n元数据与数据匹配', '信用记账 / TX 仲裁\\n正式 VC/pool 待冻结', 'TL codec ↔ DL 内容\\n位序 / packing 待冻结'], ['请求命令 / 请求数据池\\n按真实容量授信', '响应命令 / 响应数据池\\n保留控制进展', 'credit ledger\\n预留 / 占用 / 真正释放'], '应用边界 / DL，均是新增 Core 内部模块', 'TL 信用 ≠ app_ready ≠ DL ACK；确认接收数据仍占资源时不得提前归还；标准字段不编造。'), (13, 'DL 完整性、序号与 replay', '13_DL_Replay', ['TL 已编码内容\\n必要资源先预留', '完整副本写入 / 发布\\n未可见不能发送', '序号 / CRC / 窗口控制\\n正式算法待冻结', '承载 TX/RX 整单元\\n真实检测 / 去重交付'], ['TX replay RAM\\n按真实 ACK 才回收', 'RX 校验 / 顺序暂存\\n损坏 / 重复不再交付', '控制 / ACK 进展资源\\n不受满数据队列堵塞'], 'Core 外承载 / 光口适配；与 DDR 完成无直接等价关系', '副本、信用与事务退休独立；序号回绕 / CRC / 训练规则由 OI-01/02 关闭后冻结。'), (14, 'DDR buffer 与业务适配', '14_DDR_Buffer', ['Completer / staged 预取\\n两个独立客户端', '范围 / 权限 / 地址保持\\n管理与远端所有权', 'HIFM 业务读写口适配\\n单在途先行 / 路由不丢', '实际完成 / 可见性\\n响应保持再交付'], ['staged / expected 区\\n管理准备，运行冻结', 'peer-target 独立授权区\\n本地 IDLE 不代表无远端访问', '片内预取 / 组装 / 响应槽\\n不代替 DDR 控制器'], 'HIFM 原 DDR / NoC / 管理搬运：只引用 HF-03/04，不改内部设计', '先 offset<=size 再做减法；迟到返回未收束不复用槽；READ 首版在线校验，不隐式完整回存。'), (15, '新增光口子系统', '15_Optical', ['Core 外编码单元\\n工程分拍 / 完整边界', 'TX 弹性 / 整单元暂存\\nCDC 与真实持续供给', '本项目控制器/IP 集成\\nPCS / FEC / SerDes 对接', 'RX 吸收尾流 / 检错\\n完整单元交给 Core'], ['TX / RX CDC 存储\\n实际深度按参数预算', '整单元容量 / 提交指针\\n收发同拍访问需端口证明', '各域初始化 / 锁定 / 错误\\n新增管理字段只复用访问'], '现有板上光口硬件；HIFM 当前无光口 RTL，HF 基座只提供已有服务', '光口 IP / MAC-PCS-PMA 边界与 W_PHY / 频率尚未冻结；串行 RX 不能拉 ready 暂停。'), (16, '新增管理字段与结果快照', '16_Management', ['HIFM 原管理访问服务\\n不另建 BAR / 总线桥', '新增字段 / shadow 完整性\\n命令只处理一次', '活动任务 / 结果锁存\\n未消费不可覆盖', '各新增域快照 / 状态返回\\n完整跨域握手'], ['64 B shadow / active\\n逐 byte 写有效掩码', '128 B 锁存结果\\nrun_id / sequence 保护', '快照 / 首错 / 饱和计数\\n后台 U6 逐项开放'], 'HIFM 原访问 / 同步 / 驱动：引用 HF-02/03/05，不重写', '结果 / 命令 / DMA 完成是不同事件；新光口寄存器尚未分配，ABI 不能偷偷扩展。'), (17, '有限测试发生与校验', '17_Test_Engine', ['ABI 任务 / prepare\\n版本 / 能力 / 范围校验', 'staged 预取或模式发生\\n完整冻结再发事务', '按 app_fire 发有限请求\\n背压时保持数据和身份', '响应独立校验 / 收束\\n锁存 PASS / FAIL / UNKNOWN'], ['活动任务64 B / 结果128 B\\n测试 run_id 不进入报文', 'tag 期望 / 模式 / bitmap\\n不拿接收值反推期望', '有限注入 / 首错\\n实际注入次数可观测'], 'Core 应用边界 + HIFM 既有 DDR 服务，由新增适配调用', 'issued / completed 按真实事件计数；应用完成不等 DL ACK；无法确认执行结果不自动重试。')]
# Fullreview: actual request/response branches, not a TX->RX serial pseudo-pipeline.
def module_page(n,title,slug,note):
 p=Page(n,title,slug,'新增模块的请求 / 返回与直接存储；HIFM 服务只引用，不展开或修改内部设计。',1250)
 p.box('note',60,1025,1640,130,note,'white',21)
 return p

p=module_page(11,'应用准入：请求 / 数据与响应分路','11_App_Admission','READ 无 wdata，header 后可就绪；WRITE / ADD64 收齐各自操作数。caller 选择空闲 tag，完整响应消费后才复用。')
p.box('caller',60,200,350,125,'app caller\nreq / wdata →\n← rdata / wrsp','purple',22)
p.box('admit',550,200,500,125,'捕获 / 预留 / 请求组装\nREAD 直达 READY\nWRITE / ADD64 按 header 顺序收数据','green',22)
p.box('tl',1240,200,460,125,'TL 新增模块接口\n接收完整请求\n返回可靠语义响应','green',22)
p.box('response',550,450,500,125,'响应检查 / 完整结果保持\n错误为一次终止返回，零有效数据\n响应未消费，tag 仍占用','green',22)
p.box('tags',550,720,500,140,'私有 outstanding 表 / 计数\n0<=tag<N；两个方向独立命名空间\n分配与退休同拍合并','purple',22)
p.box('data',1240,720,460,140,'请求 payload / BE 暂存\n响应空间先预留\n紧凑字节，不按地址低位移位','purple',22)
p.edge('caller','admit','E','W');p.edge('admit','tl','E','W')
p.edge('tl','response','S','E',via=[(1470,512)])
p.edge('response','caller','W','S',via=[(235,512)])
p.edge('response','tags');p.edge('admit','tags','E','E',via=[(1120,262),(1120,790)])
p.edge('admit','data','E','W',via=[(1160,262),(1160,790)],both=True,color='gray')

p=module_page(12,'TL：发送与接收资源分路','12_TL','capacity = 未承诺空闲 + 未花费远端授信 + 本地预留 + 已占用；发送端远端信用是另一账本。标准 VC / pool / codec 仍待冻结。')
p.box('app',60,200,350,125,'app 新增模块接口\n语义请求 / 数据 →\n← 完整请求 / 响应','green',22)
p.box('tx',550,200,500,125,'TX 关联 / 排序 / 仲裁 / codec\n元数据与 payload 匹配\n按正式下游信用发射','green',22)
p.box('dl',1240,200,460,125,'DL 新增模块接口\n← TX 编码内容\nRX 可靠内容 →','green',22)
p.box('rx',550,450,500,125,'RX 解码 / 关联 / 完整交付\n应用背压时保留占用\n实际释放后才可返信用','green',22)
p.box('ledger',60,720,550,145,'各接收池 credit ledger\n授出即 free→granted\n到达只 granted→occupied，不再分配','purple',22)
p.box('pools',1150,720,550,145,'请求 / 响应命令与数据池\n每类分配、存储、释放独立记账\n控制 / 响应进展不被满数据池堵死','purple',22)
p.edge('app','tx','E','W');p.edge('tx','dl','E','W')
p.edge('dl','rx','S','E',via=[(1470,512)]);p.edge('rx','app','W','S',via=[(235,512)])
p.edge('rx','ledger','S','E',via=[(800,792)]);p.edge('rx','pools','S','W',via=[(800,792)],both=True,color='gray')

p=module_page(13,'DL：TX replay 与 RX 校验分路','13_DL_Replay','ACK 只回收 replay，不等于 DDR / 应用完成；坏 CRC、重复单元不再次上交 TL。正式序号 / CRC / 控制格式仍待冻结。')
p.box('tl',60,200,350,125,'TL 编码边界\n内容 →\n← 有序可靠内容','green',22)
p.box('tx',550,200,500,125,'TX 完整副本 → 窗口 / 编码发射\n副本可见后才允许发送\n重发读同一份副本','green',22)
p.box('bearer',1240,200,460,125,'Core 外承载适配\n← TX 单元 / 控制\nRX 单元 / 控制 →','blue',22)
p.box('rx',550,450,500,125,'RX 完整性 / 序号 / 去重\n成功才有序交付 TL\n损坏 / 重复抑制副作用','green',22)
p.box('replay',60,720,500,145,'TX replay RAM\n受保护内容 / 序号 / 长度\n按规定 ACK 释放','purple',22)
p.box('control',650,720,500,145,'ACK / 信用相关控制与恢复\n处理接收确认，调度控制输出\n保留必要进展资源','green',22)
p.edge('tl','tx','E','W');p.edge('tx','bearer','E','W')
p.edge('bearer','rx','S','E',via=[(1470,512)]);p.edge('rx','tl','W','S',via=[(235,512)])
p.edge('tx','replay','W','N',via=[(475,262),(475,670),(310,670)],both=True,color='gray')
p.edge('rx','control');p.edge('control','tx','E','E',via=[(1190,792),(1190,262)],color='gray')

p=module_page(14,'DDR 业务适配：两个客户端与返回路由','14_DDR_Buffer','逻辑 app 数据紧凑排列；地址低6位=63、长度256B可能需要5个原生64B子访问。物理足迹 / BE / 可见性都需原服务支持。')
p.box('target',60,200,350,125,'Completer target 请求\nOPEN / CLOSE 独立授权\n← 数据 / 完成 / 错误','green',22)
p.box('prefetch',60,480,350,125,'本地 staged 预取请求\n← 冻结数据 / 完成 / 错误\n不能写 target 区','blue',22)
p.box('req',550,200,500,145,'新增请求保持 / 客户端选择\n范围 / 权限 / 紧凑字节拆分\n先单事务，子访问按原服务执行','blue',22)
p.box('hifm',1240,200,460,145,'HIFM 既有业务内存服务\n请求 / 返回 / 可见性\n引用 HF-03/04，内部不改','amber',22)
p.box('ret',550,480,500,125,'新增返回关联 / 字节重组\n只交回原客户端，不广播\n响应 / 迟到返回未收束不复用槽','blue',22)
p.box('ddr',1240,720,460,145,'HIFM DDR 资源引用\nstaged / expected 与 peer-target\n静态独立区，管理访问沿旧路径','amber',22)
p.edge('target','req','E','W');p.edge('prefetch','req','N','W',via=[(235,400),(470,400),(470,272)])
p.edge('req','hifm','E','W');p.edge('hifm','ret','S','E',via=[(1470,542)])
p.edge('ret','target','W','S',via=[(475,542),(475,380),(235,380)]);p.edge('ret','prefetch','W','E')
p.edge('hifm','ddr',both=True,color='amber')

p=module_page(15,'光口：TX / RX 独立数据通路','15_Optical','两条方向独立，不是 TX→IP→RX 串行流水。串行 RX 不可 ready 暂停；各域复位 / CDC / 尾流与控制进展须单独验证。')
p.box('coretx',60,200,350,125,'Core DL 的 TX 单元\n请求 / 数据 / 控制 →\n完整单元边界保持','green',22)
p.box('tx',550,200,500,125,'TX 弹性 / 整单元暂存 / CDC\n先预留，起发后保证连续供给\n接光口 TX 用户接口','blue',22)
p.box('ip',1240,345,460,180,'本项目新增控制器 / IP wrapper\nTX 与 RX 独立端口\nPCS / FEC / SerDes 对接\n具体 IP / 模式 / 时钟待冻结','blue',22)
p.box('rx',550,480,500,125,'RX 错误 / 单元暂存 / CDC\n吸收已承诺尾流\n完整可靠边界交回 DL','blue',22)
p.box('corerx',60,480,350,125,'Core DL 的 RX 单元\n← 接收内容 / 错误\n不从此 ready 回压串行线','green',22)
p.box('wire',1240,735,460,145,'板上光模块 / 线缆 ↔ 对端\n物理资源，非已有 HIFM 光口 RTL\nTX / RX 均独立','amber',22)
p.box('ctrl',550,735,500,145,'光口专用时钟 / 复位 / 锁定\n低频配置 / 状态 / 首错\n跨域 FEC 样本不宣称同时刻','blue',22)
p.edge('coretx','tx','E','W');p.edge('tx','ip','E','N',via=[(1470,262)])
p.edge('ip','rx','W','E',via=[(1130,435),(1130,542)]);p.edge('rx','corerx','W','E')
p.edge('ip','wire',both=True,color='amber');p.edge('ctrl','ip','E','E',via=[(1120,807),(1120,700),(1740,700),(1740,435)],both=True,color='gray')

p=module_page(16,'管理：命令、结果与快照分别交接','16_Management','SUBMIT 冻结完整配置，不仅64B；目标 owner 确认后发布命令结果。TARGET 租用独立于 JOB；旧 HIFM 访问 / 驱动 / 同步只引用。')
p.box('hifm',60,200,350,125,'HIFM 既有管理读写\n请求 → / ← 应答与只读状态\n不另建 BAR / 访问引擎','amber',22)
p.box('fields',550,200,500,125,'新增字段 / shadow / 写有效掩码\nspan / peer / timeout 同次冻结\npending 起禁止覆盖配置','blue',22)
p.box('cmd',1240,200,460,125,'单命令完整保持 / CDC\n目的处理 → 应答 → 更新序号\n含 target OPEN / CLOSE','blue',22)
p.box('owner',1240,480,460,145,'Core job / target / 光口 owner\n各自状态唯一写者\n不以 MMIO 写完冒充命令生效','blue',22)
p.box('result',550,480,500,145,'结果完整复制 / 管理域保持\n128B + sequence，ACK 后回收\nJOB 与工作流数据结论分开','blue',22)
p.box('snap',550,750,500,145,'核心域同沿快照 / 其他域样本\n源保持到握手确认\n无区间证明的 FEC mask=0','blue',22)
p.edge('hifm','fields','E','W');p.edge('fields','cmd','E','W');p.edge('cmd','owner',both=True)
p.edge('owner','result','W','E');p.edge('result','hifm','W','S',via=[(235,552)])
p.edge('owner','snap','S','E',via=[(1470,822)]);p.edge('snap','result',both=True,color='gray')

p=module_page(17,'测试：发生 / 返回校验与工作流分层','17_Test_Engine','WRITE job 只确认响应，verified_bytes=0；最终数据 PASS 必须独立读回。READ 无 wdata，ADD64 传8B操作数并另验证最终值。')
p.box('job',60,200,350,125,'管理完整 job 配置\n一次有限任务 / run_id\n不进入线上 UALink 报文','purple',22)
p.box('run',550,200,500,125,'校验 / prepare / 运行控制\n停止只处理本地 job\n不隐式关闭独立 target','blue',22)
p.box('gen',1240,200,460,125,'发生器：选空闲 tag\n模式或 staged 冻结数据\n按 req_fire 计 issued','blue',22)
p.box('core',1240,480,460,145,'Core app 请求 / 响应\nREAD / WRITE / ADD64 分型\n保持数据、身份与终止语义','green',22)
p.box('score',550,480,500,145,'独立期望 / 返回检查 / 消费\n按完整响应计 completed\n未知 / 错误不虚增验证字节','blue',22)
p.box('out',60,480,350,145,'job 结果保持\nrunner 另作必要 READ/读回\n再发布工作流数据结论','purple',22)
p.box('staged',550,750,500,145,'新增 prefetch 客户端\n完整冻结最多256B\n调用 HIFM 既有读服务','blue',22)
p.box('lease',60,750,350,145,'M06 的独立 target 控制\n两端先停源 / 排空\n再 CLOSE 与管理读回','blue',22)
p.edge('job','run','E','W');p.edge('run','gen','E','W');p.edge('gen','core')
p.edge('run','staged','W','W',via=[(470,262),(470,822)],color='gray')
p.edge('core','score','W','E');p.edge('score','out','W','E');p.edge('staged','gen','E','E',via=[(1150,822),(1150,680),(1740,680),(1740,262)],color='gray')


def color(rgb):return dict(zip(('r','g','b'),rgb),space='srgb')
def fmt(v):return str(int(v)) if int(v)==v else str(round(v,4))
def point(pt):return '{'+', '.join(fmt(v) for v in pt)+'}'
def bounds(n):return '{'+point((n['x'],n['y']))+', '+point((n['w'],n['h']))+'}'
def rtf(text,size,bold=False,align='center'):
 def esc(s):
  out=[]
  for ch in s:
   if ch=='\n':out.append('\\line ')
   elif ch in '{}\\':out.append('\\'+ch)
   elif ord(ch)<128:out.append(ch)
   else:
    for i in range(0,len(ch.encode('utf-16-le')),2):
     val=int.from_bytes(ch.encode('utf-16-le')[i:i+2],'little');out.append('\\u'+str(val if val<32768 else val-65536)+'?')
  return ''.join(out)
 font='PingFangSC-Semibold' if bold else 'PingFangSC-Regular'
 rgb=tuple(round(v*255) for v in INK)
 return ('{\\rtf1\\ansi\\ansicpg1252\\deff0{\\fonttbl{\\f0 '+font+';}}'
         '{\\colortbl;\\red%d\\green%d\\blue%d;}'%rgb+
         '\\pard'+('\\ql' if align=='left' else '\\qc')+'\\f0\\fs'+str(size*2)+'\\cf1 '+esc(text)+'}')

def build():
 source=BUILD/'UALink_Logical_Architecture_before.graffle'
 if not source.exists():source=NATIVE/'UALink_Logical_Architecture.graffle'
 base=plistlib.loads(source.read_bytes())
 template=base['Sheets'][0]
 # Refresh only the copied conceptual sheet, retain original source document.
 for g in base['Sheets'][0]['GraphicsList']:
  if g.get('Name')=='notes':
   g['Text']['Text']=rtf('当前设计边界\n\nMA-X3：VP1502\n原生 100G/lane 通道待验证\n\n独立核心 + 软硬件测试壳\n详见后续画布 03—17\n\n正式位域与 PHY 仍待冻结',18)
 for page in PAGES:
  s=copy.deepcopy(template);s['SheetTitle']=f'{page.n:02d} · {page.title}';s['UniqueID']=page.n
  s['CanvasSize']=point((page.w,page.h));s['BaseZoom']=.6;s['HPages']=1;s['VPages']=1;s['AutoAdjust']=False
  s['BackgroundGraphic']['Bounds']='{{0, 0}, '+point((page.w,page.h))+'}'
  s['Layers']=[{'Name':'文字与模块 · 可编辑','View':True,'Print':True,'Lock':False,'Artboards':False},{'Name':'连接与流程 · 可编辑','View':True,'Print':True,'Lock':False,'Artboards':False},{'Name':'区域与泳道','View':True,'Print':True,'Lock':True,'Artboards':False}]
  s['ActiveLayerIndex']=0;s['GraphicsList']=[];ids={};gid=2
  native=[]
  for n in page.nodes:
   ids[n['key']]=gid
   fill,stroke=PALETTE[n['p']]
   g={'Class':'ShapedGraphic','ID':gid,'Layer':2 if n['bg'] else 0,'Bounds':bounds(n),'FitText':'Clip','Flow':'Clip','Name':n['key'],'Magnets':['{0, -0.5}','{0, 0.5}','{-0.5, 0}','{0.5, 0}'],'Style':{'fill':{'Color':color(fill)},'stroke':{'Color':color(stroke),'Width':1.5,'CornerRadius':8.0},'shadow':{'Draws':'NO'}},'Text':{'Text':rtf(n['text'],n['size'],n['bold'],'left' if n['label'] else 'center'),'Pad':0.0 if n['label'] else 12.0,'VerticalPad':0.0 if n['label'] else 7.0,'TextAlongPathGlyphAnchor':'center'}}
   if n['label']:
    g['Style']['fill']={'Draws':'NO'};g['Style']['stroke']['Draws']='NO';g['Text']['Align']=0
   native.append(g);gid+=1
  lines=[]
  for e in page.edges:
   points=[point(pt) for pt in e['points']]
   stroke={'Color':color(PALETTE[e['color']][1]),'Width':2.2,'HeadArrow':'FilledArrow','HeadScale':.8,'Legacy':False}
   if e['both']:stroke.update(TailArrow='FilledArrow',TailScale=.8)
   if e['dash']:stroke['Pattern']=1
   lines.append({'Class':'LineGraphic','ID':gid,'Layer':1,'Points':points,'Tail':{'ID':ids[e['a']],'Info':{'N':1,'S':2,'W':3,'E':4}[e['sa']]},'Head':{'ID':ids[e['b']],'Info':{'N':1,'S':2,'W':3,'E':4}[e['sb']]},'AllowLabelDrop':False,'Style':{'fill':{'Draws':'NO'},'shadow':{'Draws':'NO'},'stroke':stroke}});gid+=1
  # OmniGraffle stores frontmost graphics first; preserve global layer order.
  areas={ids[n['key']]:n['w']*n['h'] for n in page.nodes if n['bg']}
  backgrounds=sorted((g for g in native if g['Layer']==2),key=lambda g:areas[g['ID']])
  s['GraphicsList']=[g for g in native if g['Layer']==0]+lines+backgrounds
  base['Sheets'].append(s)
 base['WindowInfo']['CurrentSheet']=2
 base['WindowInfo']['ZoomValues']=[[s['SheetTitle'],.6,1.0] for s in base['Sheets']]
 target=NATIVE/'UALink_System_Architecture_and_Flows.graffle'
 if target.exists():
  stamp=datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
  shutil.copy2(target,BUILD/f'atlas_before_regeneration_{stamp}.graffle')
 target.write_bytes(plistlib.dumps(base,sort_keys=False))
 desc=[{'number':p.n,'title':p.title,'slug':p.slug,'width':p.w,'height':p.h,'nodes':p.nodes,'edges':p.edges} for p in PAGES]
 (BUILD/'atlas_layout.json').write_text(json.dumps(desc,ensure_ascii=False,indent=2)+'\n')
 # Temporary single-canvas native documents support independent native exports.
 for idx,s in enumerate(base['Sheets']):
  d=copy.deepcopy(base);d['Sheets']=[copy.deepcopy(s)];d['WindowInfo']['CurrentSheet']=0
  (BUILD/f'canvas_{idx+1:02d}.graffle').write_bytes(plistlib.dumps(d,sort_keys=False))
 print('Created',target,'with',len(base['Sheets']),'editable canvases')

if __name__=='__main__':BUILD.mkdir(parents=True,exist_ok=True);build()
