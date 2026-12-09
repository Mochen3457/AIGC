# icon-studio

Strata 启动器图标的生成/重绘工具集（Python + Pillow）。Strata 桌面快捷方式用的 ico 都是这里产出的：高分原图裁切 → 圆角 mask → 徽章栈（3.8 / 4 / Q4 / x1.5 胶囊）→ 多尺寸 PNG 帧手工打包 ICO（16~512）。

## 脚本

| 脚本 | 作用 |
|---|---|
| `regen_icons_hires.py` | **主力**：从高分原图（avatar_wide_golden / avatar_wide_scratch / ref1_fan，2080×1280 级）重生成五枚 ico（含 512 帧），修模糊 |
| `regen_icons_family.py` | 家族规范再生成：make-icons11 风格徽章栈 + 字体 ×1.2 + 胶囊间隙参数化，四变体一次出 |
| `redraw_badge_style.py` | 矢量重绘路线：检测旧徽章几何 → 4x 超采样重绘 crisp 徽章（胶囊/椭圆可调），不依赖放大 raster |

## 依赖与用法

```
pip install pillow
python regen_icons_hires.py
```

- 源图路径、输出目录、徽章比例都在脚本顶部常量区，改完即跑
- ICO 打包为手工 struct 写入（PNG payload，Win10/11 全尺寸支持）
- 徽章字体走 `C:\Windows\Fonts\seguisb.ttf`（Segoe UI Semibold），缺失自动回退默认字体

## 约定（AI 请读）

- 图标家族视觉规范：圆角 mask radius=0.225×S；徽章右对齐 top=0.045×S；胶囊 radius=h//2；投影 blur4 alpha110 offset(3,5)
- ≤32px 帧用简化单胶囊模式（保小尺寸可读性）
- 改完图标记得刷 Windows 图标缓存（`ie4uinit.exe -show` + SHChangeNotify），否则桌面显示旧图