---
name: antigravity-status-pill
description: 管理 Antigravity Status Pill Windows 桌面状态悬浮胶囊。当用户说“打开悬浮胶囊”“关闭悬浮胶囊”“查看状态胶囊是否正常”时使用。
---

# Antigravity Status Pill

本插件通过 `hooks.json` 在 Antigravity 的 `PreInvocation`、`PostToolUse`、`PostInvocation` 和 `Stop` 生命周期中写入多会话状态文件：
`%USERPROFILE%\.gemini\config\plugins\antigravity-status-pill\state.json`

## 常用操作

- **提示用户启动桌面悬浮胶囊**：
  由于 Antigravity 后台终端与 Windows 桌面会话隔离，如需拉起图形窗口，请引导用户双击：
  `%USERPROFILE%\.gemini\config\plugins\antigravity-status-pill\启动悬浮胶囊.vbs`
- **关闭悬浮胶囊**：
  ```powershell
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*antigravity-status-pill*floating-pill.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
  ```
- **检查状态监听是否正常**：
  读取 `%USERPROFILE%\.gemini\config\plugins\antigravity-status-pill\state.json`，确认 `sessions` 内包含当前对话的实时记录。
