# UALink 新增设计—实现—验收矩阵

日期：2026-12-01。Draft；仅分配新增内容。HIFM原模块验证直接消费原交付证据，不在此重新定义。U阶段和原P工作包/G关口是不同维度，不能互相混称通过。

| 验收ID | 需求 | 新增设计/对象 | U阶段 | 必需证据 / 当前状态 |
|---|---|---|---|---|
| DV-01 | UR-01/03 | app/UPLI、TL、DL独立边界 | U3 | Core无CSR/PCIe依赖；正式profile和码流待冻结 |
| DV-02 | UR-02/15 | 顶层绑定与HF引用 | U0/U5 | 既有模块内部不改，新实例/连线/资源/约束清单；待交付 |
| DV-03 | UR-04/06 | target与staged预取 | U4 | BO01—03/09、真实范围/权限、冻结源；待实现 |
| DV-04 | UR-05/08 | app/TL资源、响应槽、replay | U3/U6 | 分配/回收守恒、满/空/同拍、延迟预算；抽象模型不替代RTL |
| DV-05 | UR-07 | 迟到返回、停止/复位/区重用 | U4/U5 | BO05/06、UNKNOWN、无串任务/重复副作用；待实现 |
| DV-06 | UR-09/11 | 新光口控制器/CDC/专用复位 | U2 | C11/C12真实XPM及C16真实MAC/GTM fast联仿已取证；实板/双板及native UALink未执行 |
| DV-07 | UR-10 | RX尾流/整单元、控制进展 | U2/U5 | BO04/07/08、最坏暂停/MTU/错误；容量上界待定 |
| DV-08 | UR-12 | 新字段/mailbox/快照/首错 | U1/U6 | ABI布局、部分写、停钟、忙错/同拍清错；布局静态检查不等RTL |
| DV-09 | UR-13 | libualtest/CLI/runner与既有API绑定 | U1/U5 | C17/C18真实HIFM窗口RTL/文件DMA薄绑定已测试；完整设备CLI/runner和实卡仍未实现 |
| DV-10 | UR-08/14 | T01—T08与存储映射小样 | 各新增阶段 | C11/C15内部OOC夹具已有setup/hold与CDC解释；全系统生产参数、IO/RDC/板级post-route仍未执行 |
| DV-11 | UR-14 | 整机阶段回归 | U5/U6 | 同版RTL/IP/XDC/DCP完整约束/路由/时序和功能/必要后仿；未执行 |
| DV-12 | UR-03/15 | 独立原生对端/profile | 标准验收 | 正式codec与PHY向量、独立互通，不由开发承载通过推导；未执行 |

## 负向与边界必须覆盖

BRAM空队列首写/出入同拍转发、同址冲突策略；宽beat数据/tag/last对齐；固定抽头链CE/初值/停顿；管理与远端冲突、越界加法溢出、读错误/迟到；真实CRC而非测试标志；控制拥塞、重复/重放、断链与旧帧隔离。详细场景见 [端到端计划](SHELL_END_TO_END_TEST_PLAN.md)。

## 状态与证据口径

PASS仅用于该范围实际执行且满足预期；NOT_RUN尚未运行；OPEN为设计参数/接口依赖未冻结；FAIL实际不符。不能将文档静态检查PASS变成硬件PASS。

现有 [P1模型报告](../../reports/ma_x3/P1_DESIGN_MODEL_2026-12-01.md) 的21项及P0 smoke记录保留原范围，不含后续C01—18的新增证据；当前增量分别查阅各C包报告，不能用旧总句覆盖后来已完成范围。大型波形/网表留build或既有HIFM证据区，本文件只回链版本/报告。

## Fullreview修订映射

FRV-01对应DV-01/04；FRV-02/03对应DV-03/05；FRV-04对应DV-03/05；FRV-05/09对应DV-08/09；FRV-06对应DV-03/09；FRV-07对应DV-04/07；FRV-08对应静态图稿/接口核对。候选ABI更新为v0.4，v0.3保持历史。所有FRV的RTL/板上执行状态仍NOT_RUN。

编码准入补充：CRV-01/02→DV-01/04/05；CRV-03/04→DV-05/08/09；CRV-05→DV-01/06/10；CRV-06→静态复现。详见[编码准入](../operations/CODING_READINESS.md)；CRV整体出口不因局部C包通过自动关闭，当前各包实际范围见实现报告。

## C19规范复核新增验收

- DV-01/04：UPLI无ready信用接口、初始化毛刺过滤/同步reset、四VC/Pool及两级回路隔离；C20叶子实际结果另交付。
- DV-01/03：addr60/len8的自然lane双beat、256B前拆分/授权足迹、tag/身份映射、write首数据同拍与连续beat、Single-Beat响应交织/乱offset。完整适配尚NOT_RUN。
- DV-04/05：Core payload/replay/控制关联存储保护、真实错误注入/poison/隔离；MAC FCS不是替代。标准RAS完整验证NOT_RUN。
- DV-03/09：staged每job一次预取与重复引用，管理角色/NMA内部接口和私有调试ABI分列。
- DV-06/12：MA-X3 host lane配置与原生UALink PHY分开；不得把C16升级为标准DLPL或独立对端互通。

依据及具体版本/页码统一见[标准边界合同](../interfaces/UPLI_STANDARD_BOUNDARY.md)。
