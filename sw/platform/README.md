# HIFM既有服务接入

实现位于`sw/lib/ualtest/hifm_binding.py`，避免建立第二套驱动/访问实现。接口及限制引用[薄绑定合同](../../docs/interfaces/HIFM_DEBUG_THIN_BINDING.md)。

平台owner提供既有HIFM工具路径/源SHA、已打开的Mmio对象、间接窗口位置、UALink组/实例/CSR范围、预期构建ID、DDR保留子区、设备配置及既有独占访问guard及独立持有的资源lease。应用先load_hifm_tools，再用GroupWindow.verify_identity检查当前UALink镜像；既有HIFM lease失效后不得继续使用该对象。DDR只调用原bounded_dma，不新增设备节点或映射代码。

当前没有可执行的实卡绑定文件；不填猜测的BAR/组号/DDR地址，也不将测试fixture分配当真实资源。真实CLI提交/一致结果读取、硬件owner控制/权限/可见性仍未绑定。
