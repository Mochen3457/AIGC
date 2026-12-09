# -*- coding: utf-8 -*-
"""全套 Strata 启动器图标再生成: 徽章字体 x1.2 (胶囊同比放大保持紧奏), 间隙 0.030S
变体: qwen3.8 / qwen3.8+x1.5 / qwen4 / qwen4+GPU1  —— 原地覆盖 r6/gpu1 ico, 先备份
"""
import shutil
import struct
from io import BytesIO
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

S = 512
SRC_IMG = Path.home() / "Strata" / "icons" / "src" / "qwen-sisters.jpg"
DESK = Path.home() / "Strata" / "icons" / "desktop"
FONT = r"C:\Windows\Fonts\seguisb.ttf"
FONT_I = r"C:\Windows\Fonts\seguisbi.ttf"
PREVIEW_DIR = Path(r"C:\Workspace\AL")

PURPLE = (95, 57, 232)
BLUE = (37, 99, 235)
GREEN = (54, 209, 152)
NAVY = (16, 20, 34)
WHITE = (255, 255, 255)
ORANGE = (255, 122, 0)
ORANGE_DARK = (122, 51, 0)

BOXES = {"left": (75, 280, 475, 680), "mid": (460, 250, 860, 650)}
SIZES = [16, 24, 32, 48, 64, 128, 256]

# ---- 统一调参 (字体 x1.2 版) ----
FONT_SCALE = 1.2
PILL4 = (0.115 * FONT_SCALE, 0.105 * FONT_SCALE)      # (高, 字体)
Q4P  = (0.105 * FONT_SCALE, 0.072 * FONT_SCALE)
X15P = (0.115 * FONT_SCALE, 0.080 * FONT_SCALE)
SIMPLE = (0.20 * FONT_SCALE, 0.14 * FONT_SCALE)
GAP = 0.030

VARIANTS = [
    {"out": "qwen3.8-q4-xl-r6.ico",     "face": "left", "short": "3.8",
     "pills": [("3.8", PURPLE, WHITE, False), ("Q4", NAVY, GREEN, False)]},
    {"out": "qwen3.8-q4-xl-15-r6.ico",  "face": "left", "short": "x1.5",
     "pills": [("3.8", PURPLE, WHITE, False), ("Q4", NAVY, GREEN, False), ("x1.5", GREEN, NAVY, True)]},
    {"out": "qwen4-q4-xl-r6.ico",       "face": "mid",  "short": "4",
     "pills": [("4", BLUE, WHITE, False), ("Q4", NAVY, GREEN, False)]},
    {"out": "qwen4-q4-xl-r5-gpu1.ico",  "face": "mid",  "short": "4",  "gpu1": True,
     "pills": [("4", BLUE, WHITE, False), ("Q4", NAVY, GREEN, False)]},
]


def font(size, italic=False):
    try:
        return ImageFont.truetype(FONT_I if italic else FONT, size)
    except OSError:
        return ImageFont.load_default()


def face_tile(key):
    im = Image.open(SRC_IMG).crop(BOXES[key]).convert("RGBA")
    im = im.resize((S, S), Image.LANCZOS)
    im = ImageEnhance.Color(im).enhance(1.08)
    im = ImageEnhance.Contrast(im).enhance(1.04)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), radius=int(S * 0.225), fill=255)
    out.paste(im, (0, 0), mask)
    return out


def _pill(layer, text, fill, text_fill, right, top, h, fnt):
    tb = layer.textbbox((0, 0), text, font=fnt)
    tw = tb[2] - tb[0]
    pad_x = int(h * 0.42)
    w = tw + pad_x * 2
    x = right - w
    layer.rounded_rectangle((x, top, x + w, top + h), radius=h // 2, fill=fill + (255,))
    layer.text((x + pad_x - tb[0], top + (h - (tb[3] - tb[1])) / 2 - tb[1]),
               text, font=fnt, fill=text_fill + (255,))


def badge_stack(img, v, simplified=False):
    right = S - int(S * 0.045)
    top = int(S * 0.045)
    gap = int(S * GAP)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    if simplified:
        h, f = SIMPLE
        _pill(d, v["short"], GREEN if v["short"] == "x1.5" else (BLUE if v["short"] == "4" else PURPLE),
              WHITE, right, top, int(h * S), font(int(f * S), italic=(v["short"] == "x1.5")))
    else:
        y = top
        for (text, fill, tf, ital) in v["pills"]:
            if text in ("4", "3.8"):
                h, f = PILL4
            elif text == "Q4":
                h, f = Q4P
            else:
                h, f = X15P
            _pill(d, text, fill, tf, right, y, int(h * S), font(int(f * S), italic=ital))
            y += int(h * S) + gap
    alpha = layer.split()[3].point(lambda a: 110 if a > 0 else 0)
    shadow = Image.new("RGBA", (S, S), (20, 20, 40, 255))
    shadow.putalpha(alpha)
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(4)), (3, 5))
    img.alpha_composite(layer)
    return img


def draw_gpu1(img):
    size = img.size[0]
    BADGE_SCALE = 0.75
    bw = int(size * 0.66 * BADGE_SCALE)
    bh = int(size * 0.34 * BADGE_SCALE)
    margin = max(1, int(size * 0.04))
    x1, y1 = size - margin, size - margin
    x0, y0 = x1 - bw, y1 - bh
    radius = max(2, int(bh * 0.28))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    o = max(1, size // 128)
    sd.rounded_rectangle([x0 + o, y0 + o, x1 + o, y1 + o], radius=radius, fill=(0, 0, 0, 110))
    img = Image.alpha_composite(img, sh)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=ORANGE + (255,),
                        outline=ORANGE_DARK + (255,), width=max(1, size // 32))
    fs = int(bh * 0.72)
    try:
        fnt = ImageFont.truetype(r"C:\Windows\Fonts\arialbd.ttf", fs)
    except Exception:
        fnt = ImageFont.load_default()
    bb = d.textbbox((0, 0), "GPU1", font=fnt)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.text((x0 + (bw - tw) / 2 - bb[0], y0 + (bh - th) / 2 - bb[1]), "GPU1", font=fnt,
           fill=WHITE + (255,))
    return img


def compose(v, simplified):
    img = badge_stack(face_tile(v["face"]), v, simplified)
    if v.get("gpu1"):
        img = draw_gpu1(img)
    return img


def write_ico(path, frames_by_size):
    blobs = []
    for s in SIZES:
        buf = BytesIO()
        frames_by_size[s].save(buf, format="PNG")
        blobs.append((s, buf.getvalue()))
    with open(path, "wb") as f:
        f.write(struct.pack("<HHH", 0, 1, len(blobs)))
        offset = 6 + 16 * len(blobs)
        for s, data in blobs:
            f.write(struct.pack("<BBBBHHII", s % 256, s % 256, 0, 0, 1, 32, len(data), offset))
            offset += len(data)
        for _, data in blobs:
            f.write(data)


def main():
    for v in VARIANTS:
        out = DESK / v["out"]
        bak = out.with_name(out.stem + ".ico.bak-font12")
        if out.exists() and not bak.exists():
            shutil.copy2(out, bak)
        frames = {}
        master = None
        for s in SIZES:
            src = compose(v, simplified=(s <= 32))
            f = src.resize((s, s), Image.LANCZOS)
            if s >= 48:
                f = f.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=2))
            frames[s] = f
            if s == 256:
                master = f
        write_ico(out, frames)
        prev = PREVIEW_DIR / (Path(v["out"]).stem + "-preview.png")
        master.save(prev)
        print(f"{v['out']}: written ({out.stat().st_size} bytes), backup={bak.exists()}, preview={prev.name}")


if __name__ == "__main__":
    main()