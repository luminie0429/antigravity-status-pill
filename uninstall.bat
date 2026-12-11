@echo off
chcp 65001 >nul
setlocal

echo ============================================================
echo   Antigravity Status Pill - 一键卸载程序
echo ============================================================
echo.

set "PLUGIN_DIR=%USERPROFILE%\.gemini\config\plugins\antigravity-status-pill"
set "STARTUP_LNK=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Antigravity-Status-Pill.lnk"

echo [1/3] 正在关闭运行中的悬浮胶囊...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*antigravity-status-pill*floating-pill.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>&1

echo [2/3] 正在移除开机自启动快捷方式...
if exist "%STARTUP_LNK%" del /f /q "%STARTUP_LNK%"

echo [3/3] 正在清理全局插件目录...
if exist "%PLUGIN_DIR%" rmdir /s /q "%PLUGIN_DIR%"

echo.
echo [完成] 已彻底卸载 Antigravity Status Pill。
echo.
pause
