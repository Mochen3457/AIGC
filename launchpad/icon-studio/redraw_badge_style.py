# -*- coding: utf-8 -*-
"""矢量重绘版: 检测旧徽章几何 -> 4x超采样重绘 x1.2  crisp 徽章(完全覆盖旧的) + GPU1角标(3/4)"""
import struct, io, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

from pathlib import Path as _P
_DESK = _P.home() / 'Strata' / 'icons' / 'desktop'
SRC = str(_DESK / 'qwen4-q4-xl-r5.ico')
DST = str(_DESK / 'qwen4-q4-xl-r5-gpu1.ico')
PREVIEW = r'C:\Workspace\AL\gpu1-icon-preview.png'
SCALE = 1.2
SS = 4  # 超采样

with open(SRC, 'rb') as f:
    data = f.read()
reserved, typ, count = struct.unpack('<HHH', data[:6])
entries = []
for i in range(count):
    off = 6 + i * 16
    w, h, colors, r, planes, bitcount, bytesinres, imageoffset = struct.unpack('<BBBBHHII', data[off:off+16])
    entries.append({'w': w or 256, 'h': h or 256, 'off': imageoffset, 'len': bytesinres})

def load_frame(e):
    return Image.open(io.BytesIO(data[e['off']:e['off']+e['len']])).convert('RGBA')

def fill_holes(m):
    inv = (~m).astype(np.uint8) * 255
    flood = Image.fromarray(inv, 'L').copy()
    ImageDraw.floodfill(flood, (0, 0), 128)
    return m | (np.asarray(flood) == 255)

def keep_big(m, thr):
    keep = np.zeros_like(m)
    visited = np.zeros_like(m)
    H, W = m.shape
    for sy, sx in zip(*np.where(m)):
        if visited[sy, sx]:
            continue
        stack = [(sy, sx)]
        visited[sy, sx] = True
        comp = []
        while stack:
            cy, cx = stack.pop()
            comp.append((cy, cx))
            for dy, dx in ((1,0),(-1,0),(0,1),(0,-1)):
                ny, nx = cy+dy, cx+dx
                if 0 <= ny < H and 0 <= nx < W and m[ny, nx] and not visited[ny, nx]:
                    visited[ny, nx] = True
                    stack.append((ny, nx))
        if len(comp) >= thr:
            for (cy, cx) in comp:
                keep[cy, cx] = 1
    return keep

def bbox_of(m):
    ys, xs = np.where(m)
    if len(xs) == 0:
        return None
    return (float(xs.min()), float(ys.min()), float(xs.max()), float(ys.max()))

def detect(im):
    w, h = im.size
    a = np.asarray(im)
    rgb = a[..., :3].astype(int)
    alpha = a[..., 3]
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    zone = np.zeros((h, w), bool)
    zone[:int(h*0.45), int(w*0.68):] = True
    blue = (b - r > 90) & (b - g > 45) & (b > 130) & (alpha > 128) & zone
    dark = (r < 70) & (g < 70) & (b < 90) & (alpha > 128) & zone
    thr = max(6, int(w * w * 0.001))
    cb = keep_big(fill_holes(blue), thr)
    qd = keep_big(fill_holes(dark), thr)
    return bbox_of(cb), bbox_of(qd)

FONT = r'C:\Windows\Fonts\arialbd.ttf'

def draw_cluster(im, bb_circle, bb_q4):
    w, h = im.size
    layer = Image.new('RGBA', (w*SS, h*SS), (0, 0, 0, 0))
    dl = ImageDraw.Draw(layer)
    # --- Q4 圆角矩形 (先画, 圆随后盖在上) ---
    x0, y0, x1, y1 = bb_q4
    cw, ch = (x0+x1+1)/2.0, (y0+y1+1)/2.0
    nw, nh = (x1-x0+1)*SCALE, (y1-y0+1)*SCALE
    rx0, ry0 = (cw-nw/2)*SS, (ch-nh/2)*SS
    rx1, ry1 = (cw+nw/2)*SS, (ch+nh/2)*SS
    rad = nh*SS*0.26
    dl.rounded_rectangle([rx0, ry0, rx1, ry1], radius=rad, fill=(10, 10, 24, 255))
    fq = ImageFont.truetype(FONT, int(nh*SS*0.62))
    bb = dl.textbbox((0, 0), 'Q4', font=fq)
    tw, th = bb[2]-bb[0], bb[3]-bb[1]
    dl.text(((rx0+rx1-tw)/2 - bb[0], (ry0+ry1-th)/2 - bb[1]), 'Q4', font=fq, fill=(54, 209, 152, 255))
    # --- 蓝圈 "4" (后画, 盖住重叠) ---
    x0, y0, x1, y1 = bb_circle
    ccx, ccy = (x0+x1+1)/2.0, (y0+y1+1)/2.0
    rw = (x1-x0+1) * SCALE
    rh = (y1-y0+1) * SCALE
    rad = rh * 0.26              # 与 Q4 徽章相同的圆角比例 -> 胶囊状
    dl.rounded_rectangle([(ccx-rw/2)*SS, (ccy-rh/2)*SS, (ccx+rw/2)*SS, (ccy+rh/2)*SS], radius=rad*SS, fill=(37, 99, 235, 255))
    fc = ImageFont.truetype(FONT, int((rw/2)*SS*1.05))
    bb = dl.textbbox((0, 0), '4', font=fc)
    tw, th = bb[2]-bb[0], bb[3]-bb[1]
    dl.text(((ccx)*SS - tw/2 - bb[0], (ccy)*SS - th/2 - bb[1]), '4', font=fc, fill=(255, 255, 255, 255))
    layer = layer.resize((w, h), Image.LANCZOS)
    return Image.alpha_composite(im, layer)

def draw_gpu1(img, size):
    d = ImageDraw.Draw(img)
    BADGE_SCALE = 0.75
    bw = int(size * 0.66 * BADGE_SCALE)
    bh = int(size * 0.34 * BADGE_SCALE)
    margin = max(1, int(size * 0.04))
    x1, y1 = size - margin, size - margin
    x0, y0 = x1 - bw, y1 - bh
    radius = max(2, int(bh * 0.28))
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    o = max(1, size // 128)
    sd.rounded_rectangle([x0+o, y0+o, x1+o, y1+o], radius=radius, fill=(0, 0, 0, 110))
    img = Image.alpha_composite(img, sh)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=(255, 122, 0, 255), outline=(122, 51, 0, 255), width=max(1, size//32))
    fs = int(bh * 0.72)
    try:
        font = ImageFont.truetype(FONT, fs)
    except Exception:
        font = ImageFont.load_default()
    bb = d.textbbox((0, 0), 'GPU1', font=font)
    tw, th = bb[2]-bb[0], bb[3]-bb[1]
    d.text((x0 + (bw-tw)/2 - bb[0], y0 + (bh-th)/2 - bb[1]), 'GPU1', font=font, fill=(255, 255, 255, 255))
    return img

frames = []
seen = set()
geo256 = None
for e in sorted(entries, key=lambda x: -x['w']):
    key = (e['w'], e['h'])
    if key in seen:
        continue
    seen.add(key)
    im = load_frame(e)
    size = e['w']
    bc, bq = detect(im)
    if not (bc and bq) and geo256 and size < 256:
        k = size / 256.0
        bc = tuple(v * k for v in geo256[0])
        bq = tuple(v * k for v in geo256[1])
        print(f'{size}: 掩码失效, 用256几何x{k:.3f}兜底')
    if bc and bq:
        im = draw_cluster(im, bc, bq)
        if size == 256:
            geo256 = (bc, bq)
            print(f'256: 蓝圈bbox={bc} Q4bbox={bq}')
    else:
        print(f'{size}: 检测失败且无兜底 bc={bc} bq={bq}')
    im = draw_gpu1(im, size)
    buf = io.BytesIO()
    im.save(buf, 'PNG')
    frames.append((size, size, buf.getvalue()))

frames.sort(key=lambda x: -x[0])
out = io.BytesIO()
n = len(frames)
out.write(struct.pack('<HHH', 0, 1, n))
offset = 6 + n * 16
for (w, h, png) in frames:
    out.write(struct.pack('<BBBBHHII', w if w < 256 else 0, h if h < 256 else 0, 0, 0, 1, 32, len(png), offset))
    offset += len(png)
for (_, _, png) in frames:
    out.write(png)
with open(DST, 'wb') as f:
    f.write(out.getvalue())
print('已写入:', DST, os.path.getsize(DST))
chk = Image.open(DST)
chk.save(PREVIEW)
print('预览:', PREVIEW, chk.size)