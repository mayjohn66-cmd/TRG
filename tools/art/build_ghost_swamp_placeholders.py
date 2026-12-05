"""유령 늪(1.4.0) 임시 그림 — 2D 아트 AI 납품 전까지 쓰는 코드 생성 그림 (V1_4 10.6 F3).
호박밭·차원문 칸 그림, 판 바닥, 잭 오 랜턴 법전 아이콘, 보드 미리보기. 같은 경로에 정식 그림을 덮어쓰면 그대로 바뀐다.
실행: python3 tools/art/build_ghost_swamp_placeholders.py (저장소 루트에서)
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter


def hexc(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def pumpkin(size=256):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy, w, h = size / 2, size * 0.58, size * 0.40, size * 0.32
    outline = hexc("7a3306")
    for k, (off, col) in enumerate([(-0.55, "e8590c"), (0.55, "e8590c"), (-0.25, "fd7e14"), (0.25, "fd7e14"), (0.0, "ff922b")]):
        rx = w * (0.62 if abs(off) > 0.4 else 0.55)
        x0 = cx + off * w - rx
        d.ellipse([x0, cy - h, x0 + rx * 2, cy + h], fill=hexc(col), outline=outline, width=max(3, size // 48))
    d.rounded_rectangle([cx - size * 0.04, cy - h - size * 0.13, cx + size * 0.04, cy - h + size * 0.03], radius=size // 40, fill=hexc("2b8a3e"), outline=hexc("1b5e20"), width=3)
    d.ellipse([cx + size * 0.02, cy - h - size * 0.12, cx + size * 0.2, cy - h - size * 0.03], fill=hexc("51cf66"), outline=hexc("1b5e20"), width=3)
    return im


def rift(size=256):
    s = size
    y, x = np.mgrid[0:s, 0:s].astype(np.float32)
    cx = cy = s / 2
    dx, dy = x - cx, y - cy
    r = np.sqrt(dx * dx + dy * dy) / (s * 0.46)
    a = np.arctan2(dy, dx)
    swirl = 0.5 + 0.5 * np.sin(a * 3 + r * 9.0)
    purple, teal, core = np.array(hexc("7048e8"), np.float32), np.array(hexc("20c997"), np.float32), np.array(hexc("f3f0ff"), np.float32)
    col = purple[None, None] * (1 - swirl[..., None]) + teal[None, None] * swirl[..., None]
    glow = np.clip(1 - r / 0.35, 0, 1)[..., None]
    col = col * (1 - glow) + core[None, None] * glow
    alpha = np.clip((1 - r) * 4.0, 0, 1) * 255
    rgba = np.dstack([np.clip(col, 0, 255), alpha]).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA")
    d = ImageDraw.Draw(im)
    d.ellipse([s * 0.04, s * 0.04, s * 0.96, s * 0.96], outline=hexc("3b1f8a") + (255,), width=max(4, s // 40))
    return im


def surface(src, dst):
    base = Image.open(src).convert("RGBA")
    arr = np.asarray(base).astype(np.float32)
    rgb, alpha = arr[..., :3], arr[..., 3:]
    lum = (rgb @ np.array([0.299, 0.587, 0.114], np.float32))[..., None] / 255.0
    misty_dark, misty_light = np.array(hexc("2b3a55"), np.float32), np.array(hexc("dfe9ef"), np.float32)
    tinted = misty_dark * (1 - lum) + misty_light * lum
    out = np.dstack([np.clip(tinted, 0, 255), alpha]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(dst)


def jack_icon(size=1024):
    s = size
    y, x = np.mgrid[0:s, 0:s].astype(np.float32)
    top, bot = np.array(hexc("140b24"), np.float32), np.array(hexc("2b1d4f"), np.float32)
    img = top + (bot - top) * (y / s)[..., None]
    d = np.sqrt((x - s / 2) ** 2 + (y - s * 0.52) ** 2)[..., None]
    img = img + np.clip(1 - d / (s * 0.55), 0, 1) ** 2 * np.array(hexc("ff8c1a"), np.float32) * 0.45
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(im)
    # 늪 안개와 도깨비불
    rng = np.random.default_rng(5)
    for _ in range(18):
        fx, fy, r = rng.uniform(0, s), rng.uniform(s * 0.1, s * 0.9), rng.uniform(6, 16)
        dr.ellipse([fx - r, fy - r, fx + r, fy + r], fill=hexc("a678ff") if rng.uniform() < 0.5 else hexc("52e5b7"))
    lantern = pumpkin(int(s * 0.86)).resize((int(s * 0.86), int(s * 0.86)))
    im.paste(lantern, (int(s * 0.07), int(s * 0.04)), lantern)
    dr = ImageDraw.Draw(im)
    cx, cy = s / 2, s * 0.56
    glow = hexc("ffd43b")
    ink = hexc("2b1205")
    for side in (-1, 1):  # 세모 눈
        ex = cx + side * s * 0.13
        dr.polygon([(ex - s * 0.07, cy - s * 0.02), (ex + s * 0.07, cy - s * 0.02), (ex, cy - s * 0.14)], fill=glow, outline=ink)
    mouth = [(cx - s * 0.2, cy + s * 0.06)]
    for k in range(9):
        mouth.append((cx - s * 0.2 + k * s * 0.05, cy + s * (0.12 if k % 2 else 0.08)))
    mouth += [(cx + s * 0.2, cy + s * 0.06), (cx + s * 0.12, cy + s * 0.18), (cx - s * 0.12, cy + s * 0.18)]
    dr.polygon(mouth, fill=glow, outline=ink)
    im = im.filter(ImageFilter.SMOOTH)
    return im


if __name__ == "__main__":
    pumpkin().save("assets/board/decals/BOARD_PUMPKIN.png")
    rift().save("assets/board/decals/BOARD_RIFT.png")
    import os
    os.makedirs("assets/board/ghost_swamp", exist_ok=True)
    surface("assets/board/spirit_mountain/board_surface.png", "assets/board/ghost_swamp/board_surface.png")
    icon = jack_icon()
    icon.resize((512, 512), Image.LANCZOS).save("content_trickcal/illustrations/laws/LAW_02_JACK_O_LANTERN.png")
    # Once native board artwork is delivered, do not overwrite its real-render preview.
    if not os.path.exists("assets/board/ghost_swamp/board_surface_v2.png"):
        preview = Image.open("assets/board/ghost_swamp/board_surface.png").convert("RGB").resize((888, 500))
        canvas = Image.new("RGB", (888, 572), hexc("223147"))
        canvas.paste(preview, (0, 36))
        canvas.save("assets/ui/trickcal/board_preview/ghost_swamp.webp", quality=82)
    print("ok")
