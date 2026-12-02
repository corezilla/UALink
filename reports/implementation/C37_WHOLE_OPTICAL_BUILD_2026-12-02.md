# C37 完整工程构建入口（运行前）

输入main afa471ca75f98f185b4f7f5cac7fb17cdf3d0ac5。[fullreview](../../docs/reviews/optical-full-build-20261202/REVIEW.md)、[边界合同](../../docs/interfaces/WHOLE_OPTICAL_BUILD.md)。新增C34专用完整工程构建入口，原HIFM/RTL/IP/约束均不修改；禁止沿用C30 APP空闲runner/时序结论。

5项runner专项PASS：实际临时Git带注释tag/clean/HEAD门禁，准确文件hash、未知命名空间/绝对路径/逃逸/symlink/冲突拒绝，旧C34单独脚本行兼容限定、Tcl完整性与真实C34入口。51份冻结HIFM工具/约束/消费RTL逐份local hash核对。此批是构建入口工具测试，不是Vivado实现结果。

提交/push/核远端后，为此候选建立远端注释tag，从tag干净树在A7048全新生成/综合/place/route。实际状态、失败和checkpoint将追加独立运行记录，不回填本运行前快照为PASS。Vivado完整工程、STA/CDC/RDC/SDF/设备及标准Core：本快照NOT_RUN。
