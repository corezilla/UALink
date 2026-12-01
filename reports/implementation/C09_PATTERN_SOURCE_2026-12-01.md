# C09测试模式硬件源

实现 [ualink_pattern_source](../../rtl/test/ualink_pattern_source.sv)，按冻结ABI生成三种测试模式，源独立于接收数据。接口/周期见[RTL说明](../../rtl/test/README.md)，[fullreview](../../docs/reviews/code-batch-07-20261201/REVIEW.md)。

ID2提前计算两个相邻64B块的地址字节XOR，再按局部偏移选块；不复制64个完整64bit地址加法器。ID1低字节模运算，输出注册且尾数据/BE清0。输入ready不组合经过输出ready或宽比较，payload不全局reset。

TAG_COUNT1/128各2718个合法上下文，覆盖三种模式、全部低6bit偏移、全部长度、1..7字节进位边界、64bit末地址/最大合法块、零地址/seed、完整上下文捕获及stall；另有非法pattern/tag/range/长度拒绝。独立TB使用逐字节完整64bit地址公式，不复用RTL块摘要算法，并检查手工7/0x17向量。

该源可供WRITE或READ独立期望，不代表已接通staged DDR、发生器调度/多tag/UPLI或线速。综合/STA/CDC/板卡仍NOT_RUN。
