# Antigravity Status Pill

<p align="center">
  <strong>English</strong> | <a href="./README.zh-CN.md">简体中文</a>
</p>

> A lightweight, zero-dependency **Windows floating status pill** for **Google Antigravity**. Built on native Antigravity `Hooks`, it tracks real-time thinking, tool execution, and parallel multi-window sessions in a Dynamic Island–style desktop HUD.

When Antigravity is working on a long task — or when you switch away to read docs, write notes, or browse — a quick glance at the corner of your screen tells you it is actively thinking, which tool just finished, and how long it has been running.

---

## Features

- **Non-invasive & update-proof**: Uses Antigravity's official `hooks.json` lifecycle events only. Never patches `app.asar` and never hooks `PreToolUse` (zero interference with permission prompts). Survives every Antigravity update automatically.
- **Dynamic Island multi-session view**:
  - **Single session**: Compact dark-glass floating pill with a breathing status dot and live elapsed timer.
  - **Multiple parallel windows**: Tracks each session independently by `conversationId` without overwriting. Collapsed mode shows multiple status dots side by side plus a `+N` badge; **hovering** smoothly expands upward into a per-session list with workspace/prompt labels and independent timers, collapsing back when your cursor leaves.
- **System Tray icon & one-click recall**: Adds a custom anti-aliased pill icon to the Windows System Tray whose indicator dot syncs with the live session state. **Left-click** the tray icon anytime to instantly recall and reset the pill back to the desktop bottom-right corner with a subtle border flash; **right-click** for quick actions.
- **Auto-show & auto-hide with Antigravity**: Runs silently on Windows startup, appears automatically within 1–2 seconds when Antigravity launches, and hides itself when Antigravity exits.
- **Zero external dependencies & 100% local**: Powered by built-in Windows PowerShell (`.NET WPF`) and Node.js ≥ 18. No `npm install`, no network requests.

---

## Status Indicators

| Dot Color | State | Example |
| :--- | :--- | :--- |
| **Blue (pulsing)** | Thinking / reasoning (with round count & live timer) | `正在思考中… 12s` / `思考中 (第3轮) 24s` |
| **Amber (pulsing)** | Tool call just finished, continuing next step | `刚完成：网页搜索 9s` / `刚完成：读取文件 5s` |
| **Purple (pulsing)** | Background tasks still running (`fullyIdle: false`) | `后台任务运行中… 45s` |
| **Green (solid)** | Turn fully completed (dims softly after 15s of idle) | `本轮已完成 耗时 18s` |
| **Gray / Red** | Idle, manually canceled, or error | `Antigravity 待命中` / `已手动终止` / `执行异常` |

*(Note: Current v1.0 pill labels are in Simplified Chinese; English/auto-locale UI support is planned and PRs are welcome!)*

---

## Quick Start (Windows 10 / 11, Node.js ≥ 18)

### Option 1: Download & Double-Click (Recommended)

1. Click **Code → Download ZIP** and extract it (or `git clone` this repository).
2. Double-click **`install.bat`**.
3. The installer registers the global Antigravity plugin, sets up silent startup, and launches the floating pill immediately.

### Option 2: Ask Antigravity to Install It

Paste this prompt into Antigravity:

```text
Please download https://github.com/luminie0429/antigravity-status-pill locally, install the plugin files into %USERPROFILE%\.gemini\config\plugins\antigravity-status-pill\ and configure Windows startup, then tell me which script to double-click to launch the desktop floating pill.
```

> Note: Because Antigravity's background shell runs in an isolated session from the Windows interactive desktop, double-click `install.bat` (or `%USERPROFILE%\.gemini\config\plugins\antigravity-status-pill\启动悬浮胶囊.vbs`) once from File Explorer to display the floating pill.

---

## Controls & Uninstall

- **Move & Recall**: Drag anywhere with the left mouse button (the anchor updates automatically so hover-expansion always grows upward). If you moved the pill out of the way and lost track of it, **left-click the System Tray icon** to bring it straight back to the bottom-right corner.
- **Right-click menu**:
  - Pin expanded multi-session list (`多开时始终展开列表`)
  - Show only while Antigravity is running (`仅在 Antigravity 运行时显示`, enabled by default)
  - Always on top (`保持窗口置顶`, enabled by default)
  - Reset position to bottom-right (`重置位置到右下角`)
  - Close floating pill (`关闭悬浮胶囊`)
- **Uninstall**: Double-click **`uninstall.bat`** to stop the pill, remove the startup shortcut, and delete the global plugin folder cleanly.

---

## Project Structure

```text
antigravity-status-pill/
├── README.md                          # English documentation
├── README.zh-CN.md                    # Simplified Chinese documentation
├── plugin.json                        # Antigravity plugin manifest
├── hooks.json                         # Passive lifecycle hooks configuration
├── install.bat                        # One-click Windows installer
├── uninstall.bat                      # One-click Windows uninstaller
├── 启动悬浮胶囊.vbs                    # Silent launcher (no console window)
├── assets/
│   └── logo.svg                       # Plugin icon
├── scripts/
│   ├── hook-recorder.js               # Zero-dependency multi-session state recorder
│   └── floating-pill.ps1              # Native Windows WPF Dynamic Island pill
└── skills/
    └── antigravity-status-pill/
        └── SKILL.md                   # In-chat control skill
```

---

## FAQ

1. **Why doesn't it react to my very first message right after installing?**
   Antigravity automatically discovers and loads newly installed global plugins on your **next** message turn.
2. **Does it support macOS?**
   v1.0 targets Windows 10 / 11 (`.NET WPF`). macOS contributions / PRs are very welcome!
3. **Does it send any data over the internet?**
   No. Everything runs 100% locally with zero network requests. The local `state.json` only stores your workspace folder name and the first 9 characters of the latest prompt to label parallel sessions, and automatically prunes expired entries.
4. **Why aren't cloud conversations (☁️) or manually cancelled turns tracked?**
   - **Cloud conversations** execute remotely rather than on your local machine, so local `hooks.json` is not invoked.
   - **Manually cancelled turns** abort before Antigravity fires the `Stop` hook. To handle this cleanly, the pill softens to a gray indicator after 2 minutes of inactivity, auto-clears after 3 minutes, and provides both a per-row `×` dismiss button on hover and a right-click **Reset to Idle** option.

---

## License

MIT © 2026 [luminie](https://github.com/luminie0429)
---

<p align="right">
  <a href="https://github.com/luminie0429">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="./assets/luminie-lockup-dark.svg" />
      <img alt="luminie" src="./assets/luminie-lockup-light.svg" height="18" />
    </picture>
  </a>
</p>
