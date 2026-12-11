@echo off
chcp 65001 >nul
setlocal

echo ============================================================
echo   Antigravity Status Pill - 一键安装程序 (Windows)
echo ============================================================
echo.

where node >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
  echo [错误] 未检测到 Node.js（需要 Node.js 18+）。
  echo 请先前往 https://nodejs.org/ 安装 Node.js 后重试。
  pause
  exit /b 1
)

set "SRC_DIR=%~dp0"
set "PLUGIN_DIR=%USERPROFILE%\.gemini\config\plugins\antigravity-status-pill"
set "STARTUP_LNK=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Antigravity-Status-Pill.lnk"

echo [1/4] 正在停止旧版悬浮胶囊（如有）...
powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*antigravity-status-pill*floating-pill.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>&1

echo [2/4] 正在安装 Antigravity 全局插件至:
echo       %PLUGIN_DIR%
if not exist "%PLUGIN_DIR%" mkdir "%PLUGIN_DIR%"
if not exist "%PLUGIN_DIR%\scripts" mkdir "%PLUGIN_DIR%\scripts"
if not exist "%PLUGIN_DIR%\assets" mkdir "%PLUGIN_DIR%\assets"
if not exist "%PLUGIN_DIR%\skills\antigravity-status-pill" mkdir "%PLUGIN_DIR%\skills\antigravity-status-pill"

copy /y "%SRC_DIR%plugin.json" "%PLUGIN_DIR%\" >nul
copy /y "%SRC_DIR%hooks.json" "%PLUGIN_DIR%\" >nul
copy /y "%SRC_DIR%README.md" "%PLUGIN_DIR%\" >nul
copy /y "%SRC_DIR%启动悬浮胶囊.vbs" "%PLUGIN_DIR%\" >nul
copy /y "%SRC_DIR%assets\logo.svg" "%PLUGIN_DIR%\assets\" >nul
copy /y "%SRC_DIR%scripts\hook-recorder.js" "%PLUGIN_DIR%\scripts\" >nul
copy /y "%SRC_DIR%scripts\floating-pill.ps1" "%PLUGIN_DIR%\scripts\" >nul
copy /y "%SRC_DIR%skills\antigravity-status-pill\SKILL.md" "%PLUGIN_DIR%\skills\antigravity-status-pill\" >nul

echo [3/4] 正在配置开机静默自启动（仅在 Antigravity 运行时自动显示）...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ws = New-Object -ComObject WScript.Shell; $sc = $ws.CreateShortcut('%STARTUP_LNK%'); $sc.TargetPath = \"$env:SystemRoot\System32\wscript.exe\"; $sc.Arguments = '\"%PLUGIN_DIR%\启动悬浮胶囊.vbs\"'; $sc.WorkingDirectory = '%PLUGIN_DIR%'; $sc.Description = 'Antigravity Status Pill'; $sc.Save()"

echo [4/4] 正在启动桌面悬浮胶囊...
start "" wscript.exe "%PLUGIN_DIR%\启动悬浮胶囊.vbs"

echo.
echo ============================================================
echo   安装完成！
echo   - 悬浮胶囊已启动（屏幕右下角），可左键拖动、右键设置。
echo   - 插件将在你在 Antigravity 中发出的下一条消息开始生效。
echo   - 如需卸载，随时双击 uninstall.bat 即可彻底清理。
echo ============================================================
echo.
pause
