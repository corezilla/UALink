# HIFM DDR到UALink准备缓冲的绑定

C25，2026-12-02。消费HIFM 0.1.4 / 8b2ec9da8801435eccd9b38c3e7f55c7a84bebf4 的 `src/rtl/vendor/verilog-axi/axi_dma_rd.v` 原模块；不复制或修改服务、PCIe或DDR控制器。该单元与HIFM PL读口同域，512bit AXI4、64bit地址、4bit ID、最多8拍burst、固定ID0，前一burst完整收齐后才发下一burst。外部ARADDR始终按64B向下对齐，vendor DMA内部保留逻辑字节偏移做对齐/keep；不依赖NoC对非对齐ARADDR的额外支持。

请求tag8、offset64、length9（1..256B），lease_base/bytes64为已分配的**物理PL地址域**范围，64B对齐且加法不溢出。请求逻辑区间及所有对齐物理读足迹必须在lease内。base不能直接使用CPM host逻辑DDR地址，顶层须按HIFM既有映射转换。调用方先取得真实lease并完成管理写入可见性，保持valid/base/bytes直到done握手；此信号是owner承诺，不是本模块创建的硬件租约或管理写保护。实际入口保护仍须顶层实现。

接管请求后锁住单槽和lease身份；非法请求回prepared_error且零AR，需消费错误结果与done才能重用。合法请求复用已有DMA预取，数据进入4×577bit（512data+64keep+last）分布式存储，单写/同步单读，payload不复位。只有完整有效payload和DMA终态都到齐才允许prepared握手；其后才输出data_valid/ready。错误DMA状态只回错误，绝不输出部分数据。末拍实际消费后done_valid保持到done_ready；busy覆盖整个生命周期。done只证明本模块预取与片内交付结束，**不是UALink请求/远端写入/DDR写可见完成**。

DMA自带32深输出FIFO是复用实现的一部分，不能只计本模块2308bit；资源数以真实综合报告为准。下游停顿只占本模块冻结块，不反压一个已经开始的UPLI burst；父级须先将整个事务复制进C22，再请求发送。接口所有权与C22发射buffer分别核算，不能在复制第一拍时释放本块。

RID非0、RLAST与已接管burst拍数不一致、无burst响应、数据数量/keep/last不符、DMA重复状态、活动lease变化或丢失均sticky quarantine，阻止尚未offer的新AR、新请求及payload发布；已向AXI提出但未被接管的AR必须保持valid/地址，隔离后仍允许其被接管和吸收响应，保留busy，已有响应仍由DMA吸收。fault会撤销本单元私有prepared/data/done有效性，父级须同域fault优先隔离本次事务及已复制部分，不能把它当成成功或可重试；这不授权撤销外部AXI的在途offer。不能保证畸形AXI对端继续响应；恢复须由上层先隔离总线/引用再协调reset。reset同步高有效且只用于初始/完成隔离后，不声称可以取消在途。

本单元不是CSR/DDR资源分配器、完整app/target、光口承载或标准wire codec。新增顶层必须接真实lease和HIFM读接口后再验证CDC/STA；局部通过不解除整板门禁。
