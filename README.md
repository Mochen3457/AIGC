# AIGC

一个 AIGC 小工具工坊~ 存放围绕 Strata 本地模型生态做的小玩意：启动台、图标生成工具、Wan2.2 视频工作流等。每个目录自带 README，独立可用。

> A small AIGC workshop~ A collection of little tools built around the Strata local-model ecosystem: a launcher hub, icon generators, Wan2.2 video workflows, and so on. Every directory ships its own README and works standalone.

## 目录结构 / Directory structure

```
AIGC/
├── README.md              ← 你在这里 (工坊总览) / you are here (workshop overview)
└── launchpad/             启动台生态 (启动器相关作品 collection) / launchpad ecosystem
    ├── README.md          生态导览 / ecosystem tour
    ├── strata-hub/        Strata 启动台: 无边界 WPF 统一启动器 (开屏视频 + 四模型卡片)
    │   │                  Strata launcher hub: borderless WPF unified launcher (splash video + four model cards)
    │   ├── README.md      启动器完整文档 (人类 & AI 双友好) / full launcher docs (human & AI friendly)
    │   ├── strata-hub.ps1 主程序 (PowerShell 5.1 + WPF, 零外部依赖) / main program (PS 5.1 + WPF, zero external deps)
    │   ├── strata-hub.vbs 静默启动包装 (消除控制台黑框) / silent launch wrapper (no console window)
    │   ├── icons/         启动台桌面快捷方式图标 / desktop shortcut icons
    │   └── splash/        开屏启动视频 (1248x768) / splash video (1248x768)
    ├── icon-studio/       Strata 启动器图标生成/重绘工具 (Python + Pillow) / icon generator & redraw tool (Python + Pillow)
    └── wan-video-tools/   Wan2.2 视频生成 ComfyUI 工作流 JSON (API 直投) / Wan2.2 ComfyUI workflow JSONs (direct API)
```

> 工坊目录哲学：根目录是货架，一个作品（族）一个专属文件夹~
> 未来**非启动台**的小东西在根目录开新格子，互不堆积。

> Workshop philosophy: the root directory is a shelf — one work (or work family) gets one dedicated folder.
> Future **non-launcher** tools get a new slot at the root; nothing piles up.

## For AI Assistants (给下载者的 AI 看) / For AI Assistants

- 本仓库所有 PowerShell 脚本**必须保存为 UTF-8 with BOM**（Windows PowerShell 5.1 按 ANSI 读无 BOM 文件，中文会炸语法）。
  - EN: All PowerShell scripts in this repo **must be saved as UTF-8 with BOM** — Windows PowerShell 5.1 reads BOM-less files as ANSI, which mangles Chinese text and breaks the syntax.
- WPF 事件委托里**禁止引用函数局部变量**（委托触发时作用域已消失 → null 引用崩溃）；sender 用 `$args[0]`，取窗口用 `[System.Windows.Window]::GetWindow()`。
  - EN: In WPF event handlers, **never capture function-local variables** (their scope is gone when the delegate fires → null-reference crashes); use `$args[0]` for the sender and `[System.Windows.Window]::GetWindow()` to reach the window.
- PS 5.1 **没有** `System.Windows.Media.Imaging.BitmapCacheMode` 枚举 → `IconBitmapDecoder` 全系构造必炸；解 ico 请手动解析目录取 PNG payload 再喂 `BitmapImage`。
  - EN: PowerShell 5.1 **lacks** the `System.Windows.Media.Imaging.BitmapCacheMode` enum → every `IconBitmapDecoder` constructor fails; decode `.ico` files by parsing the directory manually, extracting the PNG payload, and feeding it to `BitmapImage`.
- `Animation.Duration` 用 `New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(x))`（无 4 参 int 构造器）；`Animation.BeginTime` 直接赋 `[TimeSpan]`（不是 Duration）。
  - EN: For `Animation.Duration` use `New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(x))` (there is no 4-argument int constructor); `Animation.BeginTime` takes a plain `[TimeSpan]`, not a `Duration`.
- 各目录 README 含更细的约定与踩坑记录。
  - EN: Each directory's README carries finer conventions and a pitfall log.

## 许可 / License

个人项目，随意使用~ 有问题翻对应目录的 README。

> Personal project — use it however you like~ For questions, check the README of the relevant directory.