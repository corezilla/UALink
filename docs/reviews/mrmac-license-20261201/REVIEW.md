# MRMAC许可生效与100G首阶段选择 Fullreview

范围：用户已取得并安装免费MRMAC许可，确认第一阶段仅100G；复用现有探针流程进行重新生成与独立综合。冻结基线见input-manifest。单代理审查，不声称独立审批；不提交许可文件或改变HIFM。

| 发现 | 建议复核 / 修改清单 | 验证要求 |
|---|---|---|
| ML-01 P2：现有活动设计/依赖仍把两个IP许可统一标Design_Linking，新证据到来后会误报100G阻塞 | 接受：MRMAC状态用新报告更新，DCMAC保留历史结果；原确认报告留作历史，不覆盖旧轮次 | 新工程report_ip_status、生成/OOC、新鲜DCP及hash；明确没做镜像/上板 |
| ML-02 P2：用户已选先100G，活动候选说明未记录，会导致继续浪费400G验证/错误要求其许可 | 接受：记录100G独立光口bring-up的首阶段选择；承载协议仍未选定，不擅自选Ethernet隧道 | 活动设计与依赖一致，400G不是当前许可门禁 |
| ML-03 P2：384b接口仍可能被当作标准48bit keep/250MHz ready-valid接口直接连线 | 接受：保存少量生成端口摘录，明确专用tkeep_user、无RX ready和OOC时钟非板级时钟；完整语义/GT/复位仍待冻结 | 与生成接口实际端口核对；不据摘录声称集成完成 |

修改后：ML-01/02已落实；新report_ip_status为Purchased，CONFIG_OK、GENERATE_OK、OOC_SYNTH_DCP_OK均有实测证据，DCP哈希已留存。ML-03生成接口摘录与报告一致；未将IP OOC默认时钟当作板级时钟。无代码/RTL更改，没有对未运行的PDI/板级/STA作通过声明。许可文件不在仓库中。

修改后静态复核：check_design_contracts.py通过（9条metadata基本一致性与17画布hash）；generate_shell_abi.py --check通过；git diff --check通过。无RTL/host代码变更，本轮不重复未变更的59项单元回归。实际Vivado生成/OOC与许可状态检查通过。未执行集成CDC/STA、place/route、PDI/bitstream、上板或原生UALink互通；没有完整STD外部schema批准声明。
