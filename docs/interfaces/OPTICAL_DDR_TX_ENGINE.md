# C31 DDR到光口的工程帧发送器

输入基线21c6f8c9d78c3868334c4ac6929d18ae237f2a4a（已push/核远端）。本模块复用C25的真实HIFM axi_dma_rd预取接口，输出C30/C27的384b AXIS；不是标准2.0 Core、完整job ABI、线速DMA或已绑定整机。C30控制构建的静态流保持，后续集成才解除。

每次单帧60—1514B（MRMAC app口的完整pre-FCS帧字节，包含调用者提供的帧头；发送器不另插帧头/FCS，FCS由既定MAC配置处理），8bit诊断tag；lease_base/bytes与offset是C25同一PL地址/租用范围，caller必须持有真实设备owner并冻结源DDR。frame ready需实际app-qualified-ready且无故障；接受后冻结参数，先验证整帧范围，再按最多256B逐块交给C25。不能只检查首块。地址/长度合法性沿用C25：base与size为64B对齐、无64bit端点溢出；offset可非对齐。无新增DDR控制器/驱动/协议编码。

存储为96B寄存器reservoir（768bit），另有263bit优化前控制/metadata（包括192bit冻结base/size/offset、计数/状态、tag、result及不撤回offer标记；不代表映射FF数）；payload无复位清零，只有有效字节有意义。每次只在占用0/16/32B处用固定选择追加64B源字；达到48B先发出，移走48B后再读下一字，无512/384宽动态数据移位器、无整帧额外副本。末字的keep/last须匹配当前C25块长，256B块边界不能成为帧last。最后一块预取done握手后才允许最终帧尾发布，C27负责完整帧槽的发布/回收。

result_error=0只表示最后一个app字已被C27接管（QUEUED），不是MAC已发出、对端收到或协议完成。源租用在此已完整复制后可由owner回收；result本身保持到consume，consume前不接新命令。无自动warmup/重放；C27首次RX重同步需要上层单独发送warmup并验证实际帧。

非法描述符在任何DDR请求前返回已知错误1，可consume后继续。源预取准备错误/返回tag异常2、源隔离3、app资格/故障丢失4、活动租用变化5、metadata异常6均sticky quarantine并报告UNKNOWN；consume只消费诊断，不清fault/busy/引用。C25已提出的AR继续其原握手，不能取消。已提出的app word即使故障仍保持valid/data/keep/last，真实握手后才可移走；后续不发新offer、不发布未完成帧，不复位C27。全局协调reset唯一恢复epoch。租用保护不阻止raw host DMA越权，须沿用真实HIFM上层owner。

验证先用真实C25/HIFM读DMA和独立DDR字节oracle覆盖边界长度/偏移、AR/R/app反压、块/帧边界、whole-range拒绝、错误及held-offer故障；仅此范围不能解除实际NoC、MRMAC、捕获写者、host runner、CDC/STA/板级门禁。

source_error保留C25 prepared_error；若prepared tag异常而其error=0，则结果仍为UNKNOWN/2、source_error为0，不能把0解释为源准备正常。

C25的prepared四字/read-word和HIFM DMA内部队列按原合同/报告复用，不把它们遗漏或重复记成新增C31容量。DDR源区仍由后续系统绑定固定到C28 staged分区；C31本身只接受caller已授权lease，不新增板上DDR分配。末个物理64B读字可能含帧外字节，但aligned lease端点保证整个实际AR burst仍在租用内，只有keep覆盖的逻辑字节进入帧。

已QUEUED/已知拒绝且结果尚待consume时，后续源通道故障只锁定通道，保持已提出结果的字段，不将已释放源租用重新收回。空闲时的源故障没有活动帧，不能伪造新job结果；fault/busy独立可观察。此边界用显式组件故障诊断注入验证，不标记为真实DMA迟到响应复现。
