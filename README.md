# 鼠标一动电脑就卡死？Windows 每隔2秒卡顿0.5秒：AMD 显卡硬件光标卡顿修复（MouseTrails=-1，无拖影，无需重启）

> 在社区和论坛里没有搜到相同的解决方案，所以才有了这个仓库。这里保留了我用 ETW 抓到的等待链、可重复的对照实验、一键修复脚本和脱敏后的完整排查资料，希望能帮到遇到同款“鼠标一动就卡”的人。

## 结论

在一台 **Windows 11 26H2 + AMD Radeon RX 580 2048SP** 电脑上，通过 ETW 线程等待链和 A/B 对照实验，确认了以下故障路径：

> 移动 Windows 桌面光标 → `win32kfull.sys / cdd.dll / dxgkrnl.sys` → 等待 `amdkmdag.sys` → 约 570 ms 后由 `amdkmdag.sys` 唤醒。

最终修复不是开启带拖影的“显示指针轨迹”，而是：

```text
HKCU\Control Panel\Mouse
MouseTrails = -1（REG_SZ）
```

`-1` 强制 Windows 使用软件光标，同时不显示鼠标轨迹，从而绕开出问题的 AMD 硬件光标路径。当前会话立即生效，**不需要管理员权限，也不需要重启**。

> 这是对本机故障路径的可靠绕过，不代表修改或修复了 AMD 驱动内部的代码。其他“鼠标卡”不一定是同一原因，请先对照下方症状。

## 快速使用

1. 下载本仓库并解压。
2. 双击 **`立即修复.cmd`**。
3. 看到绿色“修复完成”后，直接移动鼠标测试，无需重启。
4. 如需验证，双击 **`验证修复.cmd`**，默认连续测试 45 秒。
5. 如需恢复 Windows 默认行为，双击 **`还原默认.cmd`**。

脚本只修改当前用户的 `MouseTrails` 值，并调用 `SystemParametersInfo` 立即应用；不会安装软件、结束进程、修改驱动或关闭安全软件。

## 适用症状

本病例同时具有以下特征：

- 不动鼠标基本正常；连续移动约 1 秒后，每隔约 **2.0 秒**整个桌面卡住约 **0.57 秒**。
- 游戏内由游戏自己绘制的光标不卡，Windows 桌面光标卡。
- 安全模式下不卡。
- 开启普通鼠标轨迹（`MouseTrails >= 2`）后不卡，但有拖影；`MouseTrails=1` 无效。
- 更换鼠标、禁用鼠标设备或调整鼠标回报率并不能消除该桌面合成阻塞。

## 对照结果

探针通过 `SendInput` 连续注入鼠标移动，统计单次调用超过 30 ms 的阻塞：

| 模式 | 测试 | 卡顿次数 | 最大阻塞 |
|---|---:|---:|---:|
| `MouseTrails=0` | 4 秒 | 2 | 575 ms |
| `MouseTrails=-1` | 连续 3 轮，每轮 4 秒 | 0 / 0 / 0 | 最大 4 ms |
| 切回 `MouseTrails=0` | 4 秒 | 2 | 573 ms |
| 最终 `MouseTrails=-1` | 连续 3 轮，每轮 15 秒 | **0** | **2 ms** |

最终长测共执行 **2938 次**鼠标移动调用，没有再次卡住。

注：对照脚本结束时曾按实验保护逻辑恢复为 `3`，所以其原始日志末尾会显示 `RESTORE_TRAILS_3`；随后已重新应用 `-1` 并完成最终长测，最终状态以 `no-hw-cursor-verify.log` 为准。

## ETW 证据

WPR 录波中记录了约 126 万次线程切换和 70 万次唤醒事件。卡顿时，探针进程及 `dwm.exe` 的恢复栈都包含：

```text
amdkmdag.sys
dxgkrnl.sys
cdd.dll
win32kfull.sys
```

对应的唤醒线程栈顶同样为：

```text
amdkmdag.sys
ntoskrnl.exe
```

因此这里的“AMD 驱动”结论来自实际等待/唤醒链，而不是根据进程名称猜测。当前证据是**模块级定位**；没有 AMD 私有符号，不声称定位到了驱动内部的具体函数。

完整分析结果位于：

- `analysis/key-evidence.md`：关键等待/唤醒栈摘录。
- `analysis/trace-analysis/Program.cs`：使用 Microsoft TraceProcessor 分析 ETL 的源码。
- `archive/etl-summary.xml`、`archive/etl-report.xml`：录波摘要。
- `archive/no-hw-cursor-test.log`、`archive/no-hw-cursor-verify.log`：最终对照与长测原始结果。
- `archive/full-diagnostics.zip.base64.txt`：全部 59 个历史文件及完整 `wait-analysis.txt` 的脱敏压缩资料包，可用同目录脚本解码。

原始 `.etl`（约 1.1 GB）和导出的 `.csv`（约 900 MB）未上传。

## 文件说明

```text
立即修复.cmd                 一键修复，无需管理员权限
还原默认.cmd                 恢复 MouseTrails=0
验证修复.cmd                 连续移动鼠标并统计阻塞
scripts/fix/                上述入口对应的 PowerShell 源码
analysis/trace-analysis/    ETW 分析程序与输出
archive/                    完整脱敏排查过程、历史实验脚本和日志
社区发布稿.md                可直接改写后发布到技术社区的说明
```

**不要直接批量运行 `archive/` 中的历史脚本。** 它们是排障过程记录，包括挂起进程、设备禁用、驱动重启、安全模式等中间实验，部分方法后来被证明无效，只用于复盘。普通用户只需要根目录的修复脚本。

## 已排除或实测无效的方向

本机已测试但未解决的方向包括：三个 AMD 驱动版本、200/120/60 Hz 刷新率、FreeSync、MPO、HAGS、ULPS、PCIe ASPM、USB 选择性暂停、禁用真实鼠标、禁用虚拟显示器、挂起用户态进程、调整光标大小和阴影等。

这些结果只适用于本病例，不建议对其他机器逐项照搬。

## 隐私与脱敏

公开版本已移除本机用户名、主机名、鼠标/显示器序列号和设备实例标识；未上传包含完整系统活动的大体积 ETW/CSV 文件。日志仍会保留驱动版本、模块名称和测试时间，便于复核技术证据。

## 参考

- 同类 AMD 硬件光标问题及 `MouseTrails=-1` 方法：<https://forum.level1techs.com/t/rx-5700-xt-and-mouse-cursor-issues/156643>
- Microsoft `SystemParametersInfo`：<https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-systemparametersinfow>
- Microsoft TraceProcessor 教程：<https://learn.microsoft.com/en-us/windows/apps/trace-processing/tutorial>
