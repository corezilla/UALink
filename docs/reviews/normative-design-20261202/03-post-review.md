# 修改后复核

NR-01—09设计修订落实：系统/七FPGA模块/host/接口目录均回链同一标准边界合同；Common2.0上层与1.0 DL/PL研究分开，原生2.0 DL/PL尚无正文；私有ABI、HIFM模块和已有C01—18代码/证据保留原含义。staged语义统一每job一次冻结、RUN重复引用，target READ仍逐笔访问。

C20合同冻结单port单通道发送信用计账，不等于完整UPLI FSM、Write整组准入、TL信用或标准链路。NR-04/05/06/08/09需要的完整适配/codec/RAS/系统管理仍是后续实现任务，不能把“设计已改”说成这些功能已实现。未扩大HIFM原模块或把DDR发出当完成，没有为过门禁编造golden wire、假PHY、常量ready。

静态合同检查通过：七模块十二章+host十五章、metadata版本、链接/图稿hash及既有ABI/模型字面向量；ABI重生成无漂移，diff无空白错误。只有文档变化，未重跑无关RTL/综合，未修改原图册/架构连线。下一批C20必须单独实现、测试、综合/物理并fullreview/提交push。
