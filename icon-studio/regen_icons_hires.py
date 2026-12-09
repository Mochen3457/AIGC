# -*- coding: utf-8 -*-
"""高分辨率原图重生成 5 枚 ico (512 帧): 修图标模糊
源: avatar_wide_golden / avatar_wide_scratch / refs/ref1_fan (DSH outputs)
徽章栈/GPU1角标/圆角mask 沿用 make-icons11 家族规范"""
import struct
from io import BytesIO
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

OUT = Path(r'C:\Users\Mochen\Strata\icons\desktop')
SRC_GOLDEN = Path(r'C:\Users\Mochen\Documents\deepseek-harness\default-workspace\outputs\avatar_wide_golden.png')
SRC_SCRATCH = Path(r'C:\Users\Mochen\Documents\deepseek-harness\default-workspace\outputs\avatar_wide_scratch.png')
SRC_FAN = Path(r'C:\Users\Mochen\Documents\deepseek-harness\default-workspace\outputs\refs\ref1_fan.png')
FONT = r'C:\Windows\Fonts\seguisb.ttf'
FONT_I = r'C:\Windows\Fonts\seguisbi.ttf'
PURPLE = (95, 57, 232); BLUE = (37, 99, 235); GREEN = (54, 209, 152); NAVY = (16, 20, 34); WHITE = (255, 255, 255)
S = 512
SIZES = [16, 24, 32, 48, 64, 128, 256, 512]

def font(sz, italic=False):
    try:
        return ImageFont.truetype(FONT_I if italic else FONT, sz)
    except OSError:
        return ImageFont.load_default()

def face_tile(path, box):
    im = Image.open(path).convert('RGB').crop(box)
    im = im.resize((S, S), Image.LANCZOS)
    im = ImageEnhance.Color(im).enhance(1.08)
    im = ImageEnhance.Contrast(im).enhance(1.04)
    out = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    mask = Image.new('L', (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), radius=int(S * 0.225), fill=255)
    out.paste(im, (0, 0), mask)
    return out

def _pill(layer, text, fill, tf, right, top, h, fnt):
    tb = layer.textbbox((0, 0), text, font=fnt)
    tw = tb[2] - tb[0]
    pad = int(h * 0.42)
    w = tw + pad * 2
    x = right - w
    layer.rounded_rectangle((x, top, x + w, top + h), radius=h // 2, fill=fill + (255,))
    layer.text((x + pad - tb[0], top + (h - (tb[3] - tb[1])) / 2 - tb[1]), text, font=fnt, fill=tf + (255,))

def badge_stack(img, pills):
    right = S - int(S * 0.045); top = int(S * 0.045); gap = int(S * 0.022)
    layer = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    if len(pills[0]) == 4:   # 简化模式: 单胶囊
        text, fill, tf, ital = pills[0]
        _pill(d, text, fill, tf, right, top, int(S * 0.20), font(int(S * 0.14), italic=ital))
    else:                    # 完整徽章栈
        y = top
        for (text, fill, tf, ital, h, f) in pills:
            _pill(d, text, fill, tf, right, y, int(S * h), font(int(S * f), italic=ital))
            y += int(S * h) + gap
    alpha = layer.split()[3].point(lambda a: 110 if a > 0 else 0)
    shadow = Image.new('RGBA', (S, S), (20, 20, 40, 255))
    shadow.putalpha(alpha)
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(4)), (3, 5))
    img.alpha_composite(layer)
    return img

def gpu1_badge(img):
    d = ImageDraw.Draw(img)
    bw = int(S * 0.66 * 0.75); bh = int(S * 0.34 * 0.75)
    margin = int(S * 0.04)
    x1, y1 = S - margin, S - margin
    x0, y0 = x1 - bw, y1 - bh
    radius = int(bh * 0.28)
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    o = max(1, S // 128)
    sd.rounded_rectangle((x0 + o, y0 + o, x1 + o, y1 + o), radius=radius, fill=(0, 0, 0, 110))
    img = Image.alpha_composite(img, sh)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((x0, y0, x1, y1), radius=radius, fill=(255, 122, 0, 255), outline=(122, 51, 0, 255), width=max(1, S // 32))
    fnt = font(int(bh * 0.72))
    try:
        fnt = ImageFont.truetype(r'C:\Windows\Fonts\arialbd.ttf', int(bh * 0.72))
    except Exception:
        pass
    bb = d.textbbox((0, 0), 'GPU1', font=fnt)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.text((x0 + (bw - tw) / 2 - bb[0], y0 + (bh - th) / 2 - bb[1]), 'GPU1', font=fnt, fill=WHITE + (255,))
    return img

def write_ico(path, frames_by_size):
    blobs = []
    for s in SIZES:
        buf = BytesIO(); frames_by_size[s].save(buf, format='PNG'); blobs.append((s, buf.getvalue()))
    with open(path, 'wb') as f:
        f.write(struct.pack('<HHH', 0, 1, len(blobs)))
        offset = 6 + 16 * len(blobs)
        for s, data in blobs:
            f.write(struct.pack('<BBBBHHII', s % 256, s % 256, 0, 0, 1, 32, len(data), offset)); offset += len(data)
        for _, data in blobs:
            f.write(data)

def build(master, pills=None, simplified_pills=None, gpu1=False):
    frames = {}
    for s in SIZES:
        img = master.copy()
        if pills:
            img = badge_stack(img, simplified_pills if s <= 32 else pills)  # 4元组=简化, 6元组=全栈
        if gpu1:
            img = gpu1_badge(img)
        f = img.resize((s, s), Image.LANCZOS)
        if s >= 48:
            f = f.filter(ImageFilter.UnsharpMask(radius=1.2, percent=60, threshold=2))
        frames[s] = f
    return frames

GOLD_BOX = (500, 0, 1500, 1000)
SCR_BOX = (500, 0, 1500, 1000)
FAN_BOX = (0, 0, 1080, 1080)

golden = face_tile(SRC_GOLDEN, GOLD_BOX)
scratch = face_tile(SRC_SCRATCH, SCR_BOX)

pills_q4 = [('4', BLUE, WHITE, False, 0.150, 0.105), ('Q4', NAVY, GREEN, False, 0.105, 0.072)]
simp_q4 = [('4', BLUE, WHITE, False)]
pills_38 = [('3.8', PURPLE, WHITE, False, 0.150, 0.105), ('Q4', NAVY, GREEN, False, 0.105, 0.072)]
simp_38 = [('3.8', PURPLE, WHITE, False)]
pills_15 = pills_38 + [('x1.5', GREEN, NAVY, True, 0.115, 0.080)]
simp_15 = [('x1.5', GREEN, WHITE, True)]

write_ico(OUT / 'qwen4-q4-xl-r6.ico', build(golden, pills_q4, simp_q4))
write_ico(OUT / 'qwen4-q4-xl-r5-gpu1.ico', build(golden, pills_q4, simp_q4, gpu1=True))
write_ico(OUT / 'qwen3.8-q4-xl-r6.ico', build(scratch, pills_38, simp_38))
write_ico(OUT / 'qwen3.8-q4-xl-15-r6.ico', build(scratch, pills_15, simp_15))
write_ico(OUT / 'strata-hub.ico', build(face_tile(SRC_FAN, FAN_BOX)))

# 预览图: qwen4 r6 的 256 帧
prev = Image.open(BytesIO(b'')) if False else None
for name in ['qwen4-q4-xl-r6.ico', 'strata-hub.ico']:
    data = (OUT / name).read_bytes()
    cnt = struct.unpack('<H', data[4:6])[0]
    best = None
    for i in range(cnt):
        e = 6 + i * 16
        w = data[e] or 256
        size = struct.unpack('<I', data[e + 8:e + 12])[0]
        off = struct.unpack('<I', data[e + 12:e + 16])[0]
        if best is None or w > best[0]:
            best = (w, size, off)
    im = Image.open(BytesIO(data[best[2]:best[2] + best[1]]))
    im.save(Path(r'C:\Workspace\AL') / (name.replace('.ico', '-preview512.png')))
    print(name, '-> frames incl 512, preview saved')
print('ALL DONE')