# C17/C18 HIFM既有调试服务薄绑定

2026-12-02；与C16组成同一集成批次。新增`sw/lib/ualtest/hifm_binding.py`，不修改HIFM源码，不重新实现MMIO helper、驱动、DMA或管理桥。完整继承内容只引用[HF-02/03/05](hifm/HIFM_REFERENCE_INDEX.md)及HIFM现有board_debug工具；实际消费版本/HEAD、工作树源hash见本批input-manifest，不称其为硬件release交付。

## 真实服务与调用边界

`load_hifm_tools(path, expected_sha256)`要求显式本地HIFM工具路径和已选SHA，编译执行校验过的字节快照，避免importloader重读/pycache漂移；只消费原`Mmio.read32/write32`和`bounded_dma`。不自动猜repo、BAR、设备节点、组号、DDR地址或导入CLI主程序。调用者保有实际HIFM资源句柄/独占租约和生命周期。

`GroupWindow(mmio, bar_offset, mapped_bytes, group, instance, csr_bytes, guard, timeout)`接已打开的原Mmio服务；所有命名参数显式提供。guard为已有资源owner提供的可重复独占访问上下文，覆盖每个完整间接事务；退出只释放访问互斥，**不得解除资源注册、DDR租约或缓冲引用**。实际资源lease/引用由外层HIFM owner继续持有。不创建新锁，也不声称测试中的threading.Lock提供跨进程互斥。协议版本只接受0x00010000：

| 相对HIFM窗口偏移 | 继承的实际含义 |
|---|---|
| 0x00 | selector：低16bit group、高16bit instance |
| 0x04 / 0x08 | group内byte offset / 1..16个32bit word |
| 0x10 | START：1 read、2 write；发出后不能盲重试 |
| 0x14 / 0x18 / 0x1c | status bit0 busy、bit1 done / result / returned word count |
| 0x40..0x7c / 0x80..0xbc | 16word shadow / response，word0为512bit数据低32bit |

read_words/read32与write_words/write32只做完整DWORD访问，参数在任何事务设置前验证，返回count必须精确匹配。逻辑CSR可为8KiB；byte offset经既有32bit group offset投影，**没有扩展物理4KiB BAR**。组/实例和BAR位置仍需HIFM构建分配，本模块不代为分配。

CSR写必须先`verify_identity(expected_build_id)`：在同一访问guard内校核Shell ID、ABI、CSR/descriptor/result长度、构建ID前后稳定且匹配，以及绑定视图不超过实际长度。expected_build_id是本壳的64bit BUILD_ID，不能把HIFM源码HEAD或健康页128bit ID截断代入，须由对应镜像绑定交付。未验证只允许读，不发CSR写；间接窗口为读请求设置selector/offset/START不属于修改UALink CSR。验证只在原HIFM lease/image epoch内有效；重编程/复位由上层失效旧对象，不在薄层复制driver生命周期机制。

START前busy返回BindingBusy且不改设置；门铃尝试前锁存uncertain。此后I/O错误、超时、短/无效响应保留不确定状态，后续访问拒绝；不自动清busy、reset、取消或重放。已收到终态拒绝用BindingRejected保留错误码，可由上层显式诊断。done旧值依赖原HIFM有序MMIO/START清除合同，不能用本类替代ordering。poll超时还受每次原MMIO调用的自身超时上界约束，不宣称单一硬实时期限。

## DDR子区适配

`DdrRegion(dma_service, binding, base, bytes_, guard, timeout)`只接受原HIFM的positional_device_offset配置与明确设备路径；本项目子区须完整落入一个既有test_range，地址遵循原服务的非负signed63范围。upload/download只访问该子区，最多64MiB/次，写payload冻结为bytes，返回字节数必须精确；短传输/I/O/超时锁存uncertain且不重试。原异常链保留已有worker PID信息。

成功只表示原HIFM服务返回精确传输量，不证明DDR消费可见、target已授权、业务owner空闲或可释放buffer。调用者必须先持有实际HIFM资源lease、完成业务静默/权限检查，并继续使用原可见性/同步与引用回收合同。guard只用于访问互斥；BindingUncertain后owner须跨对象隔离该资源，不得通过新建DdrRegion绕过未知占用。物理驱动对齐/完成、实际DDR区分配仍按交付绑定，不通过普通文件测试推断支持。

## 验证范围

测试使用实际HIFM Python工具和fc4_bar_window RTL；RTL背后的8KiB内存是fixture，不是完整UALink CSR/job模块。覆盖上半区/16word/边界、反压/延迟/旧done、协议拒绝/短响应/永久busy、START后I/O错误、同一既有访问guard下双调用者、身份校核、源hash变异；DDR通过原bounded_dma对子区文件传输和故障注入测试。没有实卡、PCIe链路、驱动DMA完成/可见性或资源授权证明。
