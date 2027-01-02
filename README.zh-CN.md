# Antigravity Status Pill（桌面状态悬浮胶囊）

<p align="center">
  <a href="./README.md">English</a> | <strong>简体中文</strong>
</p>

> 轻量、零依赖的 **Google Antigravity Windows 桌面状态悬浮胶囊**，基于官方原生 `Hooks` 实时显示思考状态、工具调用进度与多窗口并行计时。

当你给 Antigravity 下达长任务、或者切屏去写文档和查资料时，一眼就能确认它还在正常思考推进、刚执行完哪步工具、已经耗时多久，再也不用干等或怀疑是否卡死。

---

## 核心特性

- **零侵入 · 永不随更新失效**：完全通过 Antigravity 官方 `hooks.json` 生命周期机制运行，不修改客户端 `app.asar`，不触碰 `PreToolUse`（绝不干扰任何权限审批），客户端怎么更新都不会失效。
- **灵动岛式多窗口监控**：
  - **单窗口**：极简单行深色磨砂胶囊，带呼吸灯动画与实时计时；
  - **多窗口并行**：底层按 `conversationId` 独立追踪，互不覆盖。收起态在左侧并排显示多颗独立状态灯珠 + `+N` 角标；**鼠标移上去**固定底边向上展开为多行卡片，逐行展示每个窗口的工作区/主题名、当前状态与独立计时，移走鼠标自动缩回。
- **系统托盘专属图标 · 一键召回**：在 Windows 任务栏右下角托盘常驻一颗纯代码抗锯齿绘制的深色胶囊徽章，灯珠颜色与当前会话状态实时同步。**左键单击**托盘图标即可随时将胶囊一键召回桌面右下角并闪烁提示；**右键**提供复位、清空状态与退出快捷菜单。
- **自动跟随 Antigravity 显隐**：开机静默驻留，打开 Antigravity 1~2 秒内自动浮现，关闭 Antigravity 自动隐藏，平时不占桌面。
- **零外部依赖 · 纯本地离线**：仅需系统自带的 Windows PowerShell (.NET WPF) 和 Node.js ≥ 18，无需 `npm install`，零联网请求。

---

## 状态灯说明

| 灯珠颜色 | 含义 | 示例展示 |
| :--- | :--- | :--- |
| **蓝色呼吸灯** | 正在思考中（附轮次与实时计时） | `正在思考中… 12s` / `思考中 (第3轮) 24s` |
| **琥珀色呼吸灯** | 刚完成一次工具调用，正在继续推进 | `刚完成：网页搜索 9s` / `刚完成：读取文件 5s` |
| **紫色呼吸灯** | 后台任务仍在运行（下载/命令/子智能体未全部结束） | `后台任务运行中… 45s` |
| **绿色常亮** | 本轮回复与后台任务均已彻底完成（15 秒后自动淡化） | `本轮已完成 耗时 18s` |
| **灰色 / 珊瑚红** | 待命中、已手动终止或执行异常 | `Antigravity 待命中` / `已手动终止` / `执行异常` |

---

## 快速安装（Windows 10 / 11，需 Node.js ≥ 18）

### 方式一：下载后双击安装（推荐）

1. 点击右上角 **Code → Download ZIP** 下载本仓库并解压（或 `git clone` 到本地）；
2. 双击目录中的 **`install.bat`**；
3. 自动完成插件注册、开机自启配置并立刻拉起桌面悬浮胶囊。

### 方式二：发给 Antigravity 协助部署

复制下面这段话发送给 Antigravity：

```text
请帮我下载 https://github.com/luminie0429/antigravity-status-pill 到本地，将插件文件安装到 %USERPROFILE%\.gemini\config\plugins\antigravity-status-pill\ 并配置开机自启，完成后告诉我双击哪个脚本启动桌面悬浮胶囊。
```

> 注：由于 Antigravity 后台终端与 Windows 交互桌面会话隔离，首次拉起图形胶囊时请直接双击一次 `install.bat` 或 `%USERPROFILE%\.gemini\config\plugins\antigravity-status-pill\启动悬浮胶囊.vbs`。

---

## 交互与卸载

- **移动与一键召回**：左键按住胶囊随意拖动（拖动后自动记住新锚点，多会话悬停展开始终向上对齐）。如果拖到角落暂时找不到，**左键单击任务栏右下角的托盘小图标**即可瞬间召回桌面右下角。
- **右键菜单**：
  - `多开时始终展开列表`（需要同时盯多个长任务时可固定展开）
  - `仅在 Antigravity 运行时显示`（默认开启）
  - `保持窗口置顶`（默认开启）
  - `重置位置到右下角`
  - `关闭悬浮胶囊`
- **一键彻底卸载**：双击仓库中的 **`uninstall.bat`**，自动关闭胶囊、移除开机自启并清理全局插件目录。

---

## 目录结构

```text
antigravity-status-pill/
├── README.md                          # 英文文档
├── README.zh-CN.md                    # 简体中文文档
├── plugin.json                        # Antigravity 插件清单
├── hooks.json                         # 官方生命周期 Hook 配置（仅被动监听）
├── install.bat                        # Windows 双击一键安装
├── uninstall.bat                      # Windows 双击一键卸载
├── 启动悬浮胶囊.vbs                    # 无黑框启动桌面悬浮胶囊
├── assets/
│   └── logo.svg                       # 插件图标
├── scripts/
│   ├── hook-recorder.js               # 零依赖多会话状态记录器
│   └── floating-pill.ps1              # Windows 原生 WPF 灵动岛悬浮胶囊
└── skills/
    └── antigravity-status-pill/
        └── SKILL.md                   # 对话内快捷控制技能
```

---

## 常见问题

1. **为什么装完后发第一句话没反应？**
   Antigravity 会在你发送**下一条新消息**时自动加载新安装的全局插件。
2. **支持 macOS 吗？**
   当前版本仅支持 Windows 10 / 11（悬浮胶囊基于 Windows 原生 `.NET WPF`）。欢迎 PR 贡献 macOS 适配！
3. **会上传或泄露我的对话内容吗？**
   完全离线本地运行，源码零联网请求。状态文件仅在本地临时保存当前工作区文件夹名和最后一条消息的前 9 个字用于多窗口区分，并自动清理过期会话。
4. **为什么云端对话（☁️）不显示，或者手动点「停止」后状态还在计时？**
   - **云端对话**运行在远端环境，不会触发本地电脑的 `hooks.json`，因此仅支持本地对话。
   - **手动终止对话**时 Antigravity 不会触发 `Stop` Hook；为此胶囊内置了 2 分钟无更新自动柔和提示、3 分钟自动清理，并支持在悬停展开列表点击单行 `×` 或右键「清空当前状态」一键归零。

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
