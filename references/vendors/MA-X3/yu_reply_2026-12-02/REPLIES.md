# 余工回复原文记录

2026-12-02。用户在本会话转述余工回复，以下保留用户转述文字；没有独立获取与余工的聊天记录，不补写未提供的参数。

> 400g的是8x56的，100g的是4x25的

> Si5341和光模块上电后没什么配置，注意下lpmode管脚和rst管脚就好

随附三张原理图片段，原图文件及hash见manifest.json。400G截图中的“4×100G PAM4”与上述文字不同，以用户明确转述的8×56G为当前实现依据，保留原图不涂改。

## 第二次回复：上电控制、IO 电平和 FEC

2026-12-02，用户明确作为余工回复转发，原样记录：

1. lpmode我们是上电给0，rst上电给1
2.
```tcl
set_property IOSTANDARD LVCMOS12 [get_ports {LOS[1]}]\
set_property IOSTANDARD LVCMOS12 [get_ports {LOS[0]}]\
set_property IOSTANDARD LVCMOS12 [get_ports {PRESENT[1]}]\
set_property IOSTANDARD LVCMOS12 [get_ports {PRESENT[0]}]\
set_property IOSTANDARD LVCMOS12 [get_ports {LPMODE[1]}]\
set_property IOSTANDARD LVCMOS12 [get_ports {LPMODE[0]}]\
set_property IOSTANDARD LVCMOS12 [get_ports {Fiber_RST[1]}]\
set_property IOSTANDARD LVCMOS12 [get_ports {Fiber_RST[0]}]
```
3. fec，56g的必开的，用ip默认的就好，4x25g的取决于对方连接开不开，我们是没开的
