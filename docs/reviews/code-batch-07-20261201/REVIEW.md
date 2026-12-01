# C09模式源 Fullreview

基线caa74ab。复核ABI三种模式、64bit进位/末端、紧凑尾BE、上下文冻结、输出稳定和组合路径分段。单代理，无标准PHY/packet codec范围。输入hash见manifest。

CB7-01/P2：2715组/参数已有多seed/高位进位，但没有合法零地址/零seed的直接场景，未充分保护上一次非零上下文到全零payload的重入。接受增加三种模式的0地址/0seed/65B固定测试，验证不复用旧数据；不增加payload全局reset。清单→补向量→TAG_COUNT1/128回归→lint/全量测试/静态检查→提交push。

未确认功能缺陷：ID2的aligned block摘要含原地址所有高位，再XOR低6位，等价于每个逻辑地址8字节异或；跨块由7bit偏移选择。ID1低字节加减等价于完整无溢出差的低8bit。最大合法地址的未使用尾字节不参与输出，ctx范围检查先于数据发布。valid/metadata不随stall改变，输入ready不依赖输出ready。初始化未reset数据寄存但BUILD完整写入全部字节后才置valid，不暴露旧值。

开发阶段decimal literal紧贴三元符号产生词法错误，已在本次冻结前通过添加空白修正，无抑制语法/lint错误。物理映射/STA/生产吞吐仍未验证。

## 修改后复核

CB7-01已修正；TAG_COUNT1/128各2718上下文通过。最终55项全量回归、0 skip，Verilator --Wall lint无告警，生成物/静态合同/git diff --check通过。未确认新的功能缺陷。
