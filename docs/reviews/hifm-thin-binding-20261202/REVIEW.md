# C17/C18 HIFM调试薄绑定 Fullreview

与C16原生MAC联仿同一集成批次；并行准备、整体复核后提交push，不提前开始下一批。单代理。输入见input-manifest，HIFM版本/HEAD及实际消费源hash分列；不把工作树源码当release交付，不修改HIFM。

- HB-01：8KiB逻辑CSR不能假设连续BAR已扩展。接受复用实际fc4_bar_window的selector/group16/instance16、offset32、count1..16及512bit shadow/response，caller显式给组/实例/窗口位置。通过真实HIFM窗口RTL和原Mmio接口验证偏移跨4KiB、16word/尾界限、拒绝/反压/旧done；不新建管理桥。
- HB-02：间接窗口共享配置，且无sequence；门铃可能已生效时不允许盲重试。接受caller现有资源独占上下文覆盖整个设置/请求/响应，start前busy拒绝、先验检查全部参数；门铃尝试后I/O/超时锁存uncertain，后续访问拒绝直到上层协调恢复，不自动clear/reset/retry。不以thread lock声称跨进程互斥。
- HB-03：DDR接口已存在但不能扩大范围或把调用返回当可见性。接受调用原bounded_dma，不复制驱动/pread/pwrite引擎；只允许显式分配子区且包含在既有HIFM test_ranges，精确传输数、超时/短传输隔离。成功只表示原服务传输返回，target授权、业务引用排空、可见性/同步仍由HIFM和上层提供。
- HB-04：源路径/版本容易漂移。接受显式加载本地HIFM工具并校核SHA256，不自动猜repo路径、设备节点或资源地址；测试使用同一实际HIFM源，文件/RTL结果与实卡分列。

待实现和修改后验证。实际UALink组分配/DDR子区、硬件endpoint、生产资源独占/可见性仍OPEN。

HB-05 P1：初版校核SHA后让importloader重新读取文件，实际变异测试将已验证的返回1替换成返回2仍加载成功，hash不能代表执行代码。接受仅编译/执行已验证的字节快照，不读取pycache；保留失败并重测。
HB-06（测试）：Icarus发现fixture中十六进制字面量紧邻?被词法分析成通配数字，编译失败而未运行RTL。接受加空格并保留原错误；不修改HIFM源码绕过编译。

HB-07 P1：初版只核对HIFM窗口协议，未核对UALink shell/ABI/构建身份便可写逻辑CSR。新增真实窗口反例实际FAIL，保留证据。接受显式verify_identity(expected_build_id)，校验C01身份/长度、构建ID前后稳定及绑定视图大小；未验证不得发CSR写。读取元数据所需的间接窗口设置仅为读请求；验证在同一既有独占上下文内，不新建锁。绑定仅在原HIFM lease/image epoch内有效，重编程/复位由上层失效旧对象，不另建生命周期机制。

HB-08：超大整数timeout先传math.isfinite会抛OverflowError而非参数拒绝，最小复现已保存。接受先验证数值范围，再检查有限性；补无效timeout/范围/短写用例。不确定状态对外改为只读，不能把赋值uncertain=False当恢复API；实际恢复继续由HIFM owner协调。

## 修改后复核

HB-01—08落实。复核1..16word/8KiB偏移与真实HIFM协议一致，未创建新管理桥；所有写前参数和本壳身份门禁、整个事务复用既有访问guard、外层持续保留资源lease、START后不确定状态只读且不自动恢复、明确拒绝与未知区分。DDR只调用原bounded_dma，短传输不作为成功、不释放引用，不宣称消费可见。源HASH只代表加载的HIFM代码，不作为FPGA镜像身份。

11项HIFM专门测试通过；同批全量96项中94通过、2项本地缺Vivado明确跳过，真实MRMAC联仿另行取证。HIFM消费源hash与输入快照保持一致；未修改HIFM源码。全部实卡/生产lease与资源分配、权限/静默/可见性仍OPEN。

HB-09（建议复核修订）：将操作互斥上下文命名lease容易与设备注册/DDR引用生命周期混淆。接受改名guard，明确exit只释放访问互斥；外层HIFM owner必须继续持有资源lease并在UNKNOWN后跨对象隔离，不能新建对象绕过。薄层不创建全局registry或额外生命周期机制。此项是契约澄清，不冒称实测发现了驱动释放。
