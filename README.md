# AIGC

一个 AIGC 小工具工坊~ 存放围绕 Strata 本地模型生态做的小玩意：启动台、图标生成工具、Wan2.2 视频工作流等。每个目录自带 README，独立可用。

## 目录结构

```
AIGC/
├── README.md              ← 你在这里 (工坊总览)
└── launchpad/             启动台生态 (启动器相关作品 collection)
    ├── README.md          生态导览
    ├── strata-hub/        Strata 启动台: 无边界 WPF 统一启动器 (开屏视频 + 四模型卡片)
    │   ├── README.md      启动器完整文档 (人类 & AI 双友好)
    │   ├── strata-hub.ps1 主程序 (PowerShell 5.1 + WPF, 零外部依赖)
    │   ├── strata-hub.vbs 静默启动包装 (消除控制台黑框)
    │   ├── icons/         启动台桌面快捷方式图标
    │   └── splash/        开屏启动视频 (1248x768)
    ├── icon-studio/       Strata 启动器图标生成/重绘工具 (Python + Pillow)
    └── wan-video-tools/   Wan2.2 视频生成 ComfyUI 工作流 JSON (API 直投)
```

> 工坊目录哲学：根目录是货架，一个作品（族）一个专属文件夹~
> 未来**非启动台**的小东西在根目录开新格子，互不堆积。

## For AI Assistants (给下载者的 AI 看)

- 本仓库所有 PowerShell 脚本**必须保存为 UTF-8 with BOM**（Windows PowerShell 5.1 按 ANSI 读无 BOM 文件，中文会炸语法）。
- WPF 事件委托里**禁止引用函数局部变量**（委托触发时作用域已消失 → null 引用崩溃）；sender 用 `$args[0]`，取窗口用 `[System.Windows.Window]::GetWindow()`。
- PS 5.1 **没有** `System.Windows.Media.Imaging.BitmapCacheMode` 枚举 → `IconBitmapDecoder` 全系构造必炸；解 ico 请手动解析目录取 PNG payload 再喂 `BitmapImage`。
- `Animation.Duration` 用 `New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(x))`（无 4 参 int 构造器）；`Animation.BeginTime` 直接赋 `[TimeSpan]`（不是 Duration）。
- 各目录 README 含更细的约定与踩坑记录。

## 许可

个人项目，随意使用~ 有问题翻对应目录的 README。