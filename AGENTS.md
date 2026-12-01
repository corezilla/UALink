# UALink项目工作约定

- 每批代码完成后执行fullreview：冻结输入、发现与建议复核、修改清单、修正、修改后验证，记录适用范围和未运行项。
- 修正并通过本批必要验证后，提交、push并确认远端commit一致，才能开始下一批。用户已授权这一批次工作流程，不必逐次询问。
- 沿用HIFM管理、PCIe/DMA、DDR和驱动，只实现UALink新增内容；不静默改HIFM原模块，不虚构绑定接口或标准码流。
- 编码门禁以docs/operations/CODING_READINESS.md为准。局部仿真/lint不等于完整Core、CDC、STA或板级通过。
- 架构图和流程图使用可编辑OmniGraffle。HIFM时序方法留在HIFM仓库，只引用。
