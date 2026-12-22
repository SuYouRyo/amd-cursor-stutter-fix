#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw '此脚本仅适用于 Windows。' }

$key = 'HKCU:\Control Panel\Mouse'
$before = (Get-ItemProperty -LiteralPath $key -Name MouseTrails -ErrorAction SilentlyContinue).MouseTrails
if ($null -eq $before) { $before = '<不存在>' }

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class AmdCursorRestore {
    [DllImport("user32.dll", SetLastError=true)] static extern bool SystemParametersInfo(uint action, uint param, IntPtr pvParam, uint winIni);
    [DllImport("user32.dll")] static extern bool SystemParametersInfo(uint action, uint param, out uint value, uint winIni);
    public static bool SetDefaultCursor() { return SystemParametersInfo(0x005D, 0, IntPtr.Zero, 3); }
    public static int GetMode() { uint value = 999; SystemParametersInfo(0x005E, 0, out value, 0); return unchecked((int)value); }
}
"@

Set-ItemProperty -LiteralPath $key -Name MouseTrails -Value '0' -Type String
if (-not [AmdCursorRestore]::SetDefaultCursor()) { throw 'SystemParametersInfo 调用失败。' }
Start-Sleep -Milliseconds 400
$spi = [AmdCursorRestore]::GetMode()
$reg = Get-ItemPropertyValue -LiteralPath $key -Name MouseTrails
if ($spi -ne 0 -or $reg -ne '0') { throw "设置未生效：SPI=$spi，注册表=$reg" }

Write-Host ''
Write-Host '已恢复 Windows 默认硬件光标，MouseTrails=0。' -ForegroundColor Green
Write-Host "修改前：$before；当前会话值：$spi"
