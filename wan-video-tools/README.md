# wan-video-tools

Wan2.2 视频生成的 ComfyUI 工作流 JSON 集（API 直投路线，免手搭节点）。三个工作流对应三种打法，覆盖"保主体换背景 / 主体参考宽景 / 合成参考扩画幅"三条路线。

## 提交方式

ComfyUI 服务起来后（默认 `http://127.0.0.1:8188`）：

```powershell
$body = @{ prompt = (Get-Content wan22_hybrid_composite.json -Raw | ConvertFrom-Json) } | ConvertTo-Json -Depth 12
Invoke-RestMethod -Uri http://127.0.0.1:8188/prompt -Method Post `
  -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType 'application/json; charset=utf-8'
# 轮询: Invoke-RestMethod http://127.0.0.1:8188/history/<prompt_id>
```

注意：JSON 里 `prompt` 的值必须是**对象**（别二次 ConvertTo-Json 成字符串，服务器会 500）。

## 工作流

| 文件 | 路线 | 模型 | 特点 |
|---|---|---|---|
| `wan22_ti2v_landscape.json` | TI2V 5B 图生视频 | wan2.2_ti2v_5B + wan2.2_vae | 首帧锚定：主体/画风保真，场景渗透看提示词 |
| `wan22_phantom_subject.json` | Phantom 主体参考 | wan2.2_t2v_high_14B + wan_2.1_vae | 主体参考+场景重绘：换背景最正；**VAE 必须 16 通道配对** |
| `wan22_hybrid_composite.json` | 合成参考扩画幅 | wan2.2_ti2v_5B + wan2.2_vae | 主体+园林首帧 PIL 合成后喂 ti2v：人园双全路线 |

## 踩坑记录（AI 请读）

- **VAE/模型通道配对**：wan2.2 14B t2v ↔ `wan_2.1_vae`（16ch）；wan2.2 ti2v 5B ↔ `wan2.2_vae`（48ch）。配错 → Phantom 报 "tensor a(48) vs b(16)" 秒炸
- `WanPhantomSubjectToVideo` 的参考图会被 node 内部 upscale 到 width×height：竖源喂横画幅会被中心裁切（头被裁！）→ 画幅跟源视频对齐或先 PIL 扩边
- `LoadVideo` 只认 ComfyUI **input 目录**里的文件（output 目录的不行）
- 小尺寸帧（≤32px 图标类）掩码检测易失效，几何用 256 帧等比缩放兜底
- 4:3 横版 vs 竖源：letterbox 黑边会烤进视频；窗口画幅=视频画幅才零黑边