@echo off
chcp 65001 >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\fix\restore-hardware-cursor.ps1"
if errorlevel 1 (
  echo.
  echo 还原失败，请保留窗口中的错误信息。
) else (
  echo.
  echo 已恢复 Windows 默认设置。
)
pause
