# MA-X3 厂家资料快照

2026-12-01 从 HIFM 本地参考资料只读核对并复制 9 份文件，保存在 `snapshot_2026-12-01/`；没有修改原件。快照包含手册、四张历史实物照片、两个厂家压缩包、Word 补充说明及 DDR XDC。

- [文件来源、大小、SHA-256 和 ZIP 成员清单](snapshot_2026-12-01/inventory.json)
- [有效 DDR PACKAGE_PIN 绑定及原始行号](snapshot_2026-12-01/ddr_pin_inventory.csv)
- [本轮核对与执行结论](../../../reports/ma_x3/P0_PLATFORM_AUDIT_2026-12-01.md)

可用以下入口重新生成新目录的快照和静态核对，不执行厂家 XDC：

```sh
python3 scripts/ma_x3_inventory.py --source /path/to/vendor/MA-X3 --output /path/to/fresh/snapshot
```

两个 ZIP 中 DDR XDC 的 SHA-256 相同。新版 Word 中另有 5 张配置截图；只抽取正文会遗漏这些截图。已逐图核对 DDR 组织/时序、PCIe reset MIO、REF_CLK、QSPI 和 CPM5 DMA 配置。

这些文件未包含完整原理图、可重建的厂家 Vivado 工程、光口 lane 映射或匹配的驱动附件；历史照片不能代替当前实物连接和运行状态。

2026-12-02新增：[余工光口回复归档](yu_reply_2026-12-02/README.md)，含三张原图、转述原文和剩余问题。旧快照自身不含完整光口映射；新回复提供部分原理图片段，尚未构成完整板级绑定。
