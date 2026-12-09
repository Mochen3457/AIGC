# Strata 启动台 (strata-hub)

一个**零外部依赖**的本地模型统一启动器：无边框圆角暗色窗口（PowerShell 5.1 + WPF），开屏播放启动视频、播完定格末帧作背景、四张玻璃拟态卡片滑入供选择，点击即隐藏窗口拉起对应的 Strata 模型服务。

> A **zero-external-dependency** unified launcher for local models: a borderless, rounded-corner, dark window (PowerShell 5.1 + WPF) that plays a splash video on startup, freezes on the true last frame as the background afterwards, and slides in four glassmorphism model cards for selection; clicking a card launches the matching Strata model service with a hidden window.

![布局示意](见 strata-hub.ps1 内嵌 XAML / see the XAML embedded in strata-hub.ps1)

## 功能一览 / Feature overview

- **开屏动画**：自动播放 `splash/splash_wide.mp4`，播完前 2.8s 卡片滑入（时间点同步），播完定格最后一帧作窗口背景；视频缺失时自动跳过动画直接出卡片
  - EN: **Splash animation**: auto-plays `splash/splash_wide.mp4`; cards slide in 2.8s before the end (time-synced via a DispatcherTimer with a MediaEnded fallback); after playback the true last frame stays as the window background; if the video is missing, the animation is skipped and cards show directly.
- **四张模型卡片**：Qwen4 双卡 / Qwen4 GPU1 / Qwen3.8 / Qwen3.8 x1.5，各带副标题（端口 + 上下文规格）
  - EN: **Four model cards**: Qwen4 dual-GPU / Qwen4 GPU1-only / Qwen3.8 / Qwen3.8 x1.5, each with a subtitle (port + context size).
- **Running / Waiting 胶囊**：模型名后内联小胶囊——点击启动即亮黄 `Waiting`，检测到端口或进程亮绿 `Running`，停止后隐藏；按端口 + 进程命令行精确区分双卡与 GPU1、3.8 与 x1.5
  - EN: **Running / Waiting pill**: an inline pill after the model name—turns yellow `Waiting` the moment you launch, green `Running` once the port or process is detected, hides after stop; dual-GPU vs GPU1 and 3.8 vs x1.5 are told apart by port + process command line.
- **任务栏图标（V0.1）**：进程级 AUMID `Strata.Hub` 给启动台独立任务栏按钮，图标 = 扇影少女（`Window.Icon`，手动 ICO 解包）
  - EN: **Taskbar icon (V0.1)**: a process-level AppUserModelID (`Strata.Hub`) gives the launcher its own taskbar button; the icon is the fan-shadow girl (via `Window.Icon`, manual ICO unwrap).
- **启动器图标列**：无（刻意回滚移除，保持卡片干净）
  - EN: **Card icon column**: none (deliberately rolled back to keep the cards clean).
- **窗口控制**：右上角 `—` 最小化、`✕` 关闭；有模型在跑时点 `✕` 弹**同色调暗色确认框**（是=连停模型并关台 / 否=只关台留模型）；Esc 关台；视频空白区整块可拖拽移窗；确认框非按钮区可拖拽
  - EN: **Window controls**: top-right `—` minimize, `✕` close; closing while a model runs pops a **same-toned dark confirm dialog** (Yes = stop the model too and close / No = close the hub only, keep the model); Esc closes; the video area is draggable; the dialog's non-button area is draggable too.
- **单实例互斥**：重复启动只把已有窗口拽到前台，不开分身
  - EN: **Single instance**: re-launching only focuses the existing window; no clones.
- **静默启动**：桌面快捷方式经 `strata-hub.vbs`（wscript 隐藏窗口）拉起，全程零控制台黑框；点击卡片启动 Strata likewise 隐藏窗口
  - EN: **Silent launch**: the desktop shortcut goes through `strata-hub.vbs` (wscript, hidden window)—zero console black boxes; card-launched services are hidden too.
- **调试日志**：`Strata\splash\hub_debug.log` 记录 X 点击/检测/弹窗生命周期/异常全栈
  - EN: **Debug log**: `Strata\splash\hub_debug.log` records X-clicks / detection / dialog lifecycle / full exception stacks.

## 环境需求 / Environment requirements

- Windows 10/11 + Windows PowerShell 5.1（自带 WPF，无需安装任何东西）
  - EN: Windows 10/11 + Windows PowerShell 5.1 (WPF ships with it; nothing to install).
- 本机已装 Strata（q4_lite 引擎）与四个启动脚本/快捷方式（路径见下）
  - EN: Strata (q4_lite engine) installed locally, plus the four launch scripts/shortcuts (paths below).
- 启动视频文件（仓库自带 `splash/splash_wide.mp4`，1248x768；换视频请保持同画幅或同步改窗口尺寸，窗口宽高比 = 视频画幅比时零黑边）
  - EN: Splash video (repo-bundled `splash/splash_wide.mp4`, 1248x768); if you swap the video, keep the same aspect ratio or resize the window to match—window aspect == video aspect means zero black bars.

## 安装步骤 / Installation steps

1. 把 `strata-hub/` 整个目录放到任意位置（如 `C:\Users\<你>\Strata\bin\` 或别处）
   - EN: Drop the whole `strata-hub/` folder anywhere (e.g. `C:\Users\<you>\Strata\bin\` or elsewhere).
2. 编辑 `strata-hub.ps1` 顶部"数据"区的路径常量：
   - `$lnks`：四个桌面快捷方式 `.lnk` 的完整路径（启动台通过解析它们继承目标/参数/工作目录）
   - `$videoPath`：开屏视频路径
   - `HubLog` 里的日志路径
   - EN: Edit the path constants in the "Data" section at the top of `strata-hub.ps1`: `$lnks` (full paths of the four desktop `.lnk` files—the hub parses them to inherit target/args/working dir), `$videoPath` (splash video), and the log path inside `HubLog`.
3. 创建桌面快捷方式：目标 = `wscript.exe`，参数 = `"<你的路径>\strata-hub.vbs"`，图标 = `icons\strata-hub.ico`
   - EN: Create a desktop shortcut: target = `wscript.exe`, arguments = `"<your path>\strata-hub.vbs"`, icon = `icons\strata-hub.ico`.
4. 双击快捷方式~
   - EN: Double-click it~

## 使用 / Usage

- 点卡片 → 隐藏拉起对应 Strata 服务 → 启动台保留（可再启别的）
  - EN: Click a card → the matching Strata service launches hidden → the hub stays open (you can launch more).
- 胶囊含义见上；`✕` 关闭时若有模型在跑会询问是否连停
  - EN: Pill meanings above; closing with `✕` while models run asks whether to stop them too.
- 启动 Strata 的服务端日志随隐藏窗口一起静默（需要看日志请直跑原启动脚本）
  - EN: Service-side logs are silent with the hidden window (run the original launch script directly to see logs).

## 维护者约定 / 踩坑记录（AI 与人类都请读）/ Maintainer conventions & pitfall log (humans and AI alike, please read)

- **编码**：本脚本必须 UTF-8 with BOM；无 BOM 时 PS 5.1 按 ANSI 读，中文注释/文案变乱码甚至炸语法（历史事故 ×4）
  - EN: **Encoding**: the script must be UTF-8 **with BOM**—without it, PS 5.1 reads as ANSI and Chinese text corrupts or breaks syntax (four historical incidents).
- **委托闭包**：WPF 事件/DispatcherTimer Tick 的脚本块触发时，定义处局部变量已失效 → 一律 `$args[0]`（sender）+ `Window::GetWindow()`，禁止闭包局部变量（历史事故 ×3：双弹窗/空引用）
  - EN: **Delegate closures**: when WPF events / DispatcherTimer ticks fire, definition-site locals are gone → always use `$args[0]` (sender) + `Window::GetWindow()`; never capture locals (three historical incidents: double dialog / null refs).
- **ICO 解码**：PS 5.1 无 `BitmapCacheMode` 枚举 → `IconBitmapDecoder` 必炸；`Load-IcoSource` 于 V0.1 为任务栏 `Window.Icon` 回归——手动解析 ICO 目录取 PNG payload → `BitmapImage`，注意**目录 count 在 offset 4**（offset 2 是 type 字段）
  - EN: **ICO decoding**: PS 5.1 lacks the `BitmapCacheMode` enum → every `IconBitmapDecoder` constructor fails; `Load-IcoSource` (back in V0.1 for the taskbar `Window.Icon`) parses the ICO directory manually for the PNG payload → `BitmapImage`; note the **directory count lives at offset 4** (offset 2 is the type field).
- **动画类型**：`Duration` 无 4 参 int 构造器（用 `Duration([TimeSpan])`）；`BeginTime` 是 `TimeSpan` 属性（别喂 Duration）——Show-Cards 曾因此 i=0 崩溃致首卡隐形（历史事故 ×1）
  - EN: **Animation types**: `Animation.Duration` needs `New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(x))` (no 4-arg int constructor); `Animation.BeginTime` takes a plain `[TimeSpan]` (Show-Cards once crashed at i=0, hiding card0—one historical incident).
- **模态循环**：ShowDialog 期间 dispatcher 泵会把待爆异常抛回调用栈 → 弹窗相关全部事件独立 try/catch
  - EN: **Modal loop**: during ShowDialog the dispatcher pump rethrows pending exceptions into the call stack → every dialog handler gets its own try/catch.
- **视频同步**：卡片滑入由 MediaOpened 定时器在"播完前 2.8s"触发 + MediaEnded 兜底（`$script:cardsShown` 幂等守卫）
  - EN: **Video sync**: cards slide in via a MediaOpened timer at "end - 2.8s" plus a MediaEnded fallback, guarded by the idempotent `$script:cardsShown`.

## 文件清单 / File inventory

| 文件 / File | 作用 / Role |
|---|---|
| `strata-hub.ps1` | 主程序（XAML 内嵌 + 全部逻辑）/ main program (embedded XAML + all logic) |
| `strata-hub.vbs` | wscript 静默包装 / wscript silent-launch wrapper |
| `icons/strata-hub.ico` | 桌面快捷方式图标（扇影少女，512 帧源）/ desktop shortcut icon (fan-shadow girl, 512-frame source) |
| `splash/splash_wide.mp4` | 开屏视频（1248x768）/ splash video (1248x768) |