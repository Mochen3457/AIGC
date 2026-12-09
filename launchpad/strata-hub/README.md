# Strata 启动台 (strata-hub)

一个**零外部依赖**的本地模型统一启动器：无边框圆角暗色窗口（PowerShell 5.1 + WPF），开屏播放启动视频、播完冻结末帧作背景、四张玻璃拟态卡片滑入供选择，点击即隐藏窗口拉起对应的 Strata 模型服务。

![布局示意](见 strata-hub.ps1 内嵌 XAML)

## 功能一览

- **开屏动画**：自动播放 `splash/splash_wide.mp4`，播完前 2.8s 卡片滑入（时间点同步），播完冻结最后一帧作窗口背景；视频缺失时自动跳过动画直接出卡片
- **四张模型卡片**：Qwen4 双卡 / Qwen4 GPU1 / Qwen3.8 / Qwen3.8 x1.5，各带副标题（端口 + 上下文规格）
- **Running / Waiting 胶囊**：模型名后内联小胶囊——点击启动即亮黄 `Waiting`，检测到端口或进程亮绿 `Running`，停止后隐藏；按端口 + 进程命令行精确区分双卡与 GPU1、3.8 与 x1.5
- **启动器图标列**：无（刻意回滚移除，保持卡片干净）
- **窗口控制**：右上角 `—` 最小化、`✕` 关闭；有模型在跑时点 `✕` 弹**同色调暗色确认框**（是=连停模型并关台 / 否=只关台留模型）；Esc 关台；视频空白区整块可拖拽移窗；确认框非按钮区可拖拽
- **单实例互斥**：重复启动只把已有窗口拽到前台，不开分身
- **静默启动**：桌面快捷方式经 `strata-hub.vbs`（wscript 隐藏窗口）拉起，全程零控制台黑框；点击卡片启动 Strata  likewise 隐藏窗口
- **调试日志**：`Strata\splash\hub_debug.log` 记录 X 点击/检测/弹窗生命周期/异常全栈

## 环境需求

- Windows 10/11 + Windows PowerShell 5.1（自带 WPF，无需安装任何东西）
- 本机已装 Strata（q4_lite 引擎）与四个启动脚本/快捷方式（路径见下）
- 启动视频文件（仓库自带 `splash/splash_wide.mp4`，1248x768；换视频请保持同画幅或同步改窗口尺寸，窗口宽高比 = 视频画幅比时零黑边）

## 安装步骤

1. 把 `strata-hub/` 整个目录放到任意位置（如 `C:\Users\<你>\Strata\bin\` 或别处）
2. 编辑 `strata-hub.ps1` 顶部"数据"区的路径常量：
   - `$lnks`：四个桌面快捷方式 `.lnk` 的完整路径（启动台通过解析它们继承目标/参数/工作目录）
   - `$videoPath`：开屏视频路径
   - `HubLog` 里的日志路径
3. 创建桌面快捷方式：目标 = `wscript.exe`，参数 = `"<你的路径>\strata-hub.vbs"`，图标 = `icons\strata-hub.ico`
4. 双击快捷方式~

## 使用

- 点卡片 → 隐藏拉起对应 Strata 服务 → 启动台保留（可再启别的）
- 胶囊含义见上；`✕` 关闭时若有模型在跑会询问是否连停
- 启动 Strata 的服务端日志随隐藏窗口一起静默（需要看日志请直跑原启动脚本）

## 维护者约定 / 踩坑记录（AI 与人类都请读）

- **编码**：本脚本必须 UTF-8 with BOM；无 BOM 时 PS 5.1 按 ANSI 读，中文注释/文案变乱码甚至炸语法（历史事故 ×4）
- **委托闭包**：WPF 事件/DispatcherTimer Tick 的脚本块触发时，定义处局部变量已失效 → 一律 `$args[0]`（sender）+ `Window::GetWindow()`，禁止闭包局部变量（历史事故 ×3：双弹窗/空引用）
- **ICO 解码**：PS 5.1 无 `BitmapCacheMode` 枚举 → `IconBitmapDecoder` 必炸；`Load-IcoSource` 已移除（卡片无图标），如再加图标请手动解析 ICO 目录取 PNG payload → `BitmapImage`
- **动画类型**：`Duration` 无 4 参 int 构造器（用 `Duration([TimeSpan])`）；`BeginTime` 是 `TimeSpan` 属性（别喂 Duration）——Show-Cards 曾因此 i=0 崩溃致首卡隐形（历史事故 ×1）
- **模态循环**：ShowDialog 期间 dispatcher 泵会把待爆异常抛回调用栈 → 弹窗相关全部事件独立 try/catch
- **视频同步**：卡片滑入由 MediaOpened 定时器在"播完前 2.8s"触发 + MediaEnded 兜底（`$script:cardsShown` 幂等守卫）

## 文件清单

| 文件 | 作用 |
|---|---|
| `strata-hub.ps1` | 主程序（XAML 内嵌 + 全部逻辑） |
| `strata-hub.vbs` | wscript 静默包装 |
| `icons/strata-hub.ico` | 桌面快捷方式图标（扇影少女，512 帧含） |
| `splash/splash_wide.mp4` | 开屏视频（1248x768） |