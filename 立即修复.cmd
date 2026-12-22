@echo off
chcp 65001 >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\fix\apply-software-cursor.ps1"
if errorlevel 1 (
  echo.
  echo 修复失败，请保留窗口中的错误信息。
) else (
  echo.
  echo 已应用无拖影的软件光标模式，无需重启。
)
pause
