#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw '此脚本仅适用于 Windows。' }

$key = 'HKCU:\Control Panel\Mouse'
$before = (Get-ItemProperty -LiteralPath $key -Name MouseTrails -ErrorAction SilentlyContinue).MouseTrails
if ($null -eq $before) { $before = '<不存在>' }

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class AmdCursorFix {
    [DllImport("user32.dll", SetLastError=true)] static extern bool SystemParametersInfo(uint action, uint param, IntPtr pvParam, uint winIni);
    [DllImport("user32.dll")] static extern bool SystemParametersInfo(uint action, uint param, out uint value, uint winIni);
    public static bool SetSoftwareCursor() { return SystemParametersInfo(0x005D, unchecked((uint)-1), IntPtr.Zero, 3); }
    public static int GetMode() { uint value = 999; SystemParametersInfo(0x005E, 0, out value, 0); return unchecked((int)value); }
}
"@

# -1：使用软件光标，但不显示鼠标轨迹。无需管理员权限，无需重启。
Set-ItemProperty -LiteralPath $key -Name MouseTrails -Value '-1' -Type String
if (-not [AmdCursorFix]::SetSoftwareCursor()) { throw 'SystemParametersInfo 调用失败。' }
Start-Sleep -Milliseconds 400
$spi = [AmdCursorFix]::GetMode()
$reg = Get-ItemPropertyValue -LiteralPath $key -Name MouseTrails
if ($spi -ne -1 -or $reg -ne '-1') { throw "设置未生效：SPI=$spi，注册表=$reg" }

Write-Host ''
Write-Host '修复完成：已关闭 AMD 硬件光标路径，不会显示指针拖影。' -ForegroundColor Green
Write-Host "MouseTrails：$before -> $reg（当前会话值：$spi）"
Write-Host '无需重启。现在可以直接移动鼠标测试。'
Write-Host '如需恢复 Windows 默认行为，请运行仓库根目录的 还原默认.cmd。'
