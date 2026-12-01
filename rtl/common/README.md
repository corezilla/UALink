# 公共 RTL

存放已确认需要的公共原语与基础模块。

`ualink_udiv64`：同域unsigned 64步恢复除法，req/rsp分别保持到fire；除0结果quotient0/remainder原dividend且divide_by_zero=1。只用于准备阶段，reset不取消任何外部内存引用。结果保持不组合反馈请求ready；生产时序/映射待验证。
