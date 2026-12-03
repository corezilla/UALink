# C39 活动光口完整工程物理修复（执行准备）

输入C38 cc6df3c8024321f4ad3c5a7669595ff3c6cd2415。[fullreview](../../docs/reviews/optical-hold-repair-20261203/REVIEW.md)。实际失败路径及位置来自C37完整设计/C38 R2 census，4468个RAM捕获/324组及1个POR SRL。

新增纯物理范围适配器，读取并核对HIFM原pair/static-shift工具hash，不复制放置算法；只调整精确endpoint白名单及实际配额，保留0.1ns uncertainty、全部时钟、原RTL/IP/FIFO/基座。原始placed DCP来自C37候选tag，方法从本批候选tag执行；消费缓存前逐项核HIFM51文件和实际41行生成收据，对源树等价性与两份tag分别归属，不把旧综合伪称新源码综合。

4项工具专项PASS，实际地图与重复/缺行/非法BEL/越界/错误层级拒绝均覆盖；静态合同及17原图hash不变。本快照尚未执行物理修复，不记setup/hold通过。提交push/注释tag后A7048 fresh运行，后续原始产物与actual chosen/STA/bus-skew/pins/IP位置逐项审查。
