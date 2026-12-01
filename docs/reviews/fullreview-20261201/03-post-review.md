# 修改后复核

日期：2026-12-01。结果：9项确认缺口已落实到新增设计/机器合同/图稿/未来验收要求；不批准完整RTL编码或标准/时序符合性。OI-01—06仍OPEN。

| 发现 | 实际修订 | 复核与剩余条件 |
|---|---|---|
| FR-01 | 工程操作分型、紧凑字节/尾BE、tag归属、header与data顺序队列、一次终止错误 | READ无COLLECT；ADD64操作数/旧值明确；完整读响应先聚合再发布；正式UPLI仍待冻结 |
| FR-02 | ABI v0.4增加0x128 TARGET_COMMAND、0x12C TARGET_STATUS、0x130 TARGET_PENDING及能力bit13 | 授权独立于job；LOCAL_IDLE不冒充对端/链路排空；原HIFM访问仍复用，新字段尚未实现 |
| FR-03 | 正常双端先停源/服务在途，再关闭target；job结果与区域租用分离 | 故障缺安全拒绝/隔离则UNKNOWN；没有新增线上私有epoch或自动重试 |
| FR-04 | 新增适配做物理字/BE/返回重组与完整物理足迹权限检查 | 非对齐例可推演；真实HIFM byte-enable/原子/可见性能力仍OI-04，不能重写原服务 |
| FR-05 | 完整配置元组冻结，pending/VALIDATE/PREPARED写保护，owner处理后发布序号/结果 | 跨域source保持到ack；结果完整复制再发布；目的停钟未确认不盲重试 |
| FR-06 | job与workflow数据PASS分层，WRITE verified_bytes=0，原子最终值另验 | 后续READ job前先归档/ACK前阶段结果但不归还DDR/target；缺任何必要验证不发布数据PASS |
| FR-07 | 四项容量账本包含未花费授信；同拍事件统一更新并耦合准入 | 发授信和本地预留不能借同一free；正式线上信用规则未被工程公式替代 |
| FR-08 | 图册11—17按TX/RX、请求/返回、命令/结果/快照实际分支重画；06/07/08/10同步 | 原生对象/连线/文字检查与PNG目视复核记录在checks；图稿不是已实现网表 |
| FR-09 | 核心域同沿快照；其他域是区间样本；无合同的FEC mask=0 | 不增加虚构时间戳，不用单core tick计算跨域速率；以后扩展需明确ABI |

## 检查范围

[checks.json](checks.json)记录模块十二章/软件十五章、metadata schema、链接、ABI版本/区域、v0.3冻结、64B/128B布局保持、非对齐字节映射和有界信用计账算例、原生图稿连线/文本。算例只检验工程合同内部自洽，不执行Core/DDR/CDC/光口实现，不关闭未来FRV验收。

本次不重跑21项旧抽象模型，因为它们不覆盖这些新增接口；未运行Vivado/RTL/板级测试；没有HIFM源设计/RTL改动，没有commit/push。标准codec/VC/序号/CRC、光口IP/模式/时钟/MTU、HIFM实际交付/保护与地址、完整buffer物理容量与时序仍是实施门槛。
