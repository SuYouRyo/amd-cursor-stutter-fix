#Requires -Version 5.1
param(
    [ValidateRange(4, 120)][int]$SecondsPerRound = 15,
    [ValidateRange(1, 10)][int]$Rounds = 3
)
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw '此脚本仅适用于 Windows。' }

Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Diagnostics;
public static class CursorStutterProbe {
    [DllImport("user32.dll")] static extern uint SendInput(uint count, INPUT[] input, int size);
    [DllImport("user32.dll")] static extern bool SystemParametersInfo(uint action, uint param, out uint value, uint winIni);
    [StructLayout(LayoutKind.Sequential)] struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint flags; public uint time; public IntPtr extra; }
    [StructLayout(LayoutKind.Explicit)] struct INPUT { [FieldOffset(0)] public uint type; [FieldOffset(8)] public MOUSEINPUT mouse; }
    static INPUT[] Move(int dx, int dy) { var input = new INPUT[1]; input[0].type = 0; input[0].mouse.dx = dx; input[0].mouse.dy = dy; input[0].mouse.flags = 0x0001; return input; }
    public static int GetMode() { uint value = 999; SystemParametersInfo(0x005E, 0, out value, 0); return unchecked((int)value); }
    public static string Run(int seconds) {
        int stalls = 0; int maxMs = 0; int count = 0;
        var watch = Stopwatch.StartNew();
        while (watch.Elapsed.TotalSeconds < seconds) {
            int dx = (count % 20 < 10) ? 3 : -3;
            int dy = (count % 40 < 20) ? 2 : -2;
            long start = watch.ElapsedTicks;
            SendInput(1, Move(dx, dy), Marshal.SizeOf(typeof(INPUT)));
            double elapsed = (watch.ElapsedTicks - start) * 1000.0 / Stopwatch.Frequency;
            if (elapsed > 30) stalls++;
            if (elapsed > maxMs) maxMs = (int)elapsed;
            count++;
            System.Threading.Thread.Sleep(8);
        }
        return stalls + "|" + maxMs + "|" + count;
    }
}
"@

Write-Host "当前 MouseTrails=$([CursorStutterProbe]::GetMode())；目标值为 -1。"
Write-Host '测试会连续模拟鼠标移动，期间不要操作其他重要程序。'
$totalStalls = 0
$totalCalls = 0
$maxMs = 0
for ($round = 1; $round -le $Rounds; $round++) {
    $parts = [CursorStutterProbe]::Run($SecondsPerRound) -split '\|'
    $stalls = [int]$parts[0]
    $roundMax = [int]$parts[1]
    $calls = [int]$parts[2]
    $totalStalls += $stalls
    $totalCalls += $calls
    if ($roundMax -gt $maxMs) { $maxMs = $roundMax }
    $color = if ($stalls -eq 0) { 'Green' } else { 'Red' }
    Write-Host ("第 {0}/{1} 轮：{2}s，卡顿 {3} 次，最长阻塞 {4}ms，移动调用 {5} 次" -f $round, $Rounds, $SecondsPerRound, $stalls, $roundMax, $calls) -ForegroundColor $color
    Start-Sleep -Milliseconds 400
}
Write-Host ''
Write-Host ("合计：卡顿 {0} 次；最长阻塞 {1}ms；移动调用 {2} 次。" -f $totalStalls, $maxMs, $totalCalls)
if ($totalStalls -eq 0) { Write-Host '验证通过。' -ForegroundColor Green; exit 0 }
Write-Host '仍检测到超过 30ms 的阻塞。若本机症状与本文完全一致，请确认 MouseTrails=-1；否则可能不是同一故障。' -ForegroundColor Red
exit 1
