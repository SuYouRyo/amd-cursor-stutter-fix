# 关键 ETW 证据摘录

完整输出见完整资料包中的 `analysis/trace-analysis/wait-analysis.txt`。

## 探针线程：约 561 ms 等待

```text
powershell.exe tid=<redacted-at-runtime> reason=WrResource
waitEnd=21:24:07.7020509 wait=561.379ms

READYING STACK:
  ntoskrnl.exe+0x2456E1
  amdkmdag.sys+0x08612D
  amdkmdag.sys+0x24E147
  amdkmdag.sys+0x245272
  amdkmdag.sys+0x240E61
  ntoskrnl.exe+0x48EDBA
  ntoskrnl.exe+0x6BAF74

SWITCH-IN STACK:
  ntoskrnl.exe
  amdkmdag.sys+0x16A0A17
  amdkmdag.sys+0x3B3CCE
  amdkmdag.sys+0x3B467C
  amdkmdag.sys+0x3B4541
  amdkmdag.sys+0x44D9D5
  amdkmdag.sys+0x44D88D
  amdkmdag.sys+0x2E7DCE
  amdkmdag.sys+0x2A283D
  amdkmdag.sys+0x1B0733
  amdkmdag.sys+0x03B79A
  amdkmdag.sys+0x10C2BA
  amdkmdag.sys+0x102290
  dxgkrnl.sys+0x2E92E3
  dxgkrnl.sys+0x2CD20F
  dxgkrnl.sys+0x2CC426
  dxgkrnl.sys+0x2CC1F1
  cdd.dll+0x163E5
  win32kfull.sys+0xC72FD
```

## DWM 线程：约 570 ms 等待

```text
dwm.exe reason=WrResource
waitEnd=21:24:11.6970488 wait=570.501ms

READYING STACK:
  ntoskrnl.exe+0x2456E1
  amdkmdag.sys+0x08612D
  amdkmdag.sys+0x24E147
  amdkmdag.sys+0x245272
  amdkmdag.sys+0x240E61
  ntoskrnl.exe+0x48EDBA
  ntoskrnl.exe+0x6BAF74

SWITCH-IN STACK:
  amdkmdag.sys
  dxgkrnl.sys
  cdd.dll
  win32kfull.sys
```

另一次探针等待为 578.360 ms，另一次 DWM 等待为 573.569 ms，唤醒栈和恢复栈中的模块序列一致。

## 解释边界

这些栈证明卡顿线程在 AMD 内核显示驱动路径上阻塞，并由该驱动路径唤醒。由于 AMD 私有符号不可用，这里只作模块级定位，不推断具体函数名称。
