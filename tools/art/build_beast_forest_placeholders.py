"""수인 숲(1.5.0) 임시 그림 — 2D 아트 AI 납품 전까지 쓰는 코드 생성 그림.
판 바닥, 칸 그림(잔칫상·광장), 법전 아이콘, 고기·바비큐상, 광장 4인의 문장(사도 원화가 아니라 행동을 뜻하는 그림).
같은 경로에 정식 그림을 덮어쓰면 그대로 바뀐다. 미리보기는 tools/art/capture_board_preview.gd가 실제 판을 그려 만든다.
실행: python3 tools/art/build_beast_forest_placeholders.py (저장소 루트에서)
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SS = 4  # 크게 그려 줄인다 (가장자리 부드럽게)
WOOD = "5e452a"
INK = "3a2412"


def hexc(h, a=255):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


class Pen:
    """0~1 좌표로 그리는 붓 (가로 기준)."""

    def __init__(self, w, h=None, bg=None):
        self.w, self.h = w, h or w
        self.k = w * SS
        self.im = Image.new("RGBA", (self.w * SS, self.h * SS), bg or (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def _p(self, pts):
        return [(x * self.k, y * self.k) for x, y in pts]

    def poly(self, pts, fill, edge=INK, width=0.014):
        q = self._p(pts)
        self.d.polygon(q, fill=hexc(fill))
        if edge and width:
            self.line(pts + pts[:2], edge, width)

    def line(self, pts, color, width):
        q = self._p(pts)
        w = max(1, int(width * self.k))
        self.d.line(q, fill=hexc(color), width=w, joint="curve")
        for x, y in (q[0], q[-1]):
            self.d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=hexc(color))

    def oval(self, cx, cy, rx, ry, fill, edge=INK, width=0.014, turn=0.0):
        pts = []
        for i in range(72):
            a = i * math.tau / 72
            x, y = math.cos(a) * rx, math.sin(a) * ry
            pts.append((cx + x * math.cos(turn) - y * math.sin(turn), cy + x * math.sin(turn) + y * math.cos(turn)))
        self.poly(pts, fill, edge, width)

    def done(self):
        return self.im.resize((self.w, self.h), Image.LANCZOS)


def meat(p, cx, cy, s, turn=-0.5):
    """만화 고기: 뼈 하나에 통고기."""
    c, n = math.cos(turn), math.sin(turn)
    at = lambda x, y: (cx + (x * c - y * n) * s, cy + (x * n + y * c) * s)
    edge = 0.05 * s
    p.line([at(-0.46, 0), at(0.46, 0)], INK, 0.13 * s + edge)
    for side in (-1, 1):
        for k in (-1, 1):
            x, y = at(side * 0.47, k * 0.06)
            p.oval(x, y, 0.085 * s, 0.085 * s, "fff4dc", INK, edge)
    p.line([at(-0.46, 0), at(0.46, 0)], "fff4dc", 0.12 * s)
    x, y = at(0, 0)
    p.oval(x, y, 0.33 * s, 0.25 * s, "b4532a", INK, edge, turn)
    x, y = at(-0.02, -0.05)
    p.oval(x, y, 0.27 * s, 0.17 * s, "d9743a", None, 0, turn)
    x, y = at(-0.10, -0.11)
    p.oval(x, y, 0.10 * s, 0.035 * s, "ffc48a", None, 0, turn)


def paw(p, cx, cy, s, fill, edge=None, width=0.0):
    p.oval(cx, cy + 0.14 * s, 0.25 * s, 0.20 * s, fill, edge, width)
    for x, y, r in ((-0.31, -0.06, -0.35), (-0.12, -0.24, -0.1), (0.12, -0.24, 0.1), (0.31, -0.06, 0.35)):
        p.oval(cx + x * s, cy + y * s, 0.085 * s, 0.12 * s, fill, edge, width, r)


def decal_feast():
    # 칸 그림은 한 색 잉크로 찍힌다: 투명도만 쓰므로 고기와 접시 사이를 비워 모양을 나눈다
    p = Pen(256)
    c, n = math.cos(-0.45), math.sin(-0.45)
    at = lambda x, y: (0.5 + x * c - y * n, 0.40 + x * n + y * c)
    p.line([at(-0.33, 0), at(0.33, 0)], "ffffff", 0.085)
    for side in (-1, 1):
        for k in (-1, 1):
            p.oval(*at(side * 0.35, k * 0.045), 0.06, 0.06, "ffffff", None)
    p.oval(*at(0, 0), 0.235, 0.18, "ffffff", None, 0, -0.45)
    p.poly([(0.08, 0.72), (0.92, 0.72), (0.80, 0.86), (0.20, 0.86)], "ffffff", None)
    im = p.done()
    cut = Pen(256)
    a, b = at(-0.13, -0.075), at(0.05, -0.10)
    cut.line([a, b], "ffffff", 0.035)
    hole = np.asarray(cut.done())[..., 3]
    arr = np.asarray(im).copy()
    arr[..., 3] = np.clip(arr[..., 3].astype(int) - hole, 0, 255).astype(np.uint8)
    arr[..., :3] = 255
    return Image.fromarray(arr, "RGBA")


def decal_plaza():
    p = Pen(256)
    paw(p, 0.5, 0.52, 1.12, "ffffff")
    arr = np.asarray(p.done()).copy()
    arr[..., :3] = 255
    return Image.fromarray(arr, "RGBA")


def surface(w=1024, h=576):
    """올리브 이끼 판면 + 우드 테두리 + 가운데 발바닥 문장 (BoardSkin이 가운데 어두운 잉크를 판에 눕혀 찍는다)."""
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]
    top, bottom = np.array(hexc("d7e4be")[:3], np.float32), np.array(hexc("a8c082")[:3], np.float32)
    base = np.repeat(top * (1 - y) + bottom * y, w, axis=1)
    im = Image.fromarray(base.astype(np.uint8), "RGB").convert("RGBA").resize((w * 2, h * 2))
    d = ImageDraw.Draw(im)
    W, H = w * 2, h * 2
    d.rounded_rectangle([0, 0, W - 1, H - 1], radius=70, outline=hexc(WOOD), width=20)
    d.rounded_rectangle([20, 20, W - 21, H - 21], radius=54, outline=hexc("eadcb4"), width=20)
    d.rounded_rectangle([46, 46, W - 47, H - 47], radius=36, outline=hexc("7d9455"), width=5)
    im = im.resize((w, h), Image.LANCZOS)
    mark = Pen(300)
    paw(mark, 0.5, 0.5, 1.1, "3f4a22")
    emblem = mark.done()
    im.alpha_composite(emblem, ((w - 300) // 2, (h - 300) // 2))
    return im.convert("RGB")


def campfire(p, cx, cy, s):
    for x, top, col, r in ((-0.15, 0.24, "e8590c", 0.13), (0.15, 0.26, "e8590c", 0.13), (0, 0.42, "f08c2e", 0.18), (0, 0.24, "ffd45e", 0.10)):
        pts = []
        for i in range(48):  # 물방울 불꽃: 위가 뾰족하고 아래가 둥글다
            t = i / 48 * math.tau
            pts.append((cx + (x + r * math.sin(t) * math.sin(t / 2) ** 1.4 + 0.02 * math.sin(t * 2)) * s, cy - (top * (0.5 + 0.5 * math.cos(t)) - 0.03) * s))
        p.poly(pts, col, INK if col != "ffd45e" else None, 0.012 * s)
    for a, b in (((-0.3, 0.02), (0.3, 0.12)), ((-0.3, 0.12), (0.3, 0.02))):
        q = [(cx + a[0] * s, cy + a[1] * s), (cx + b[0] * s, cy + b[1] * s)]
        p.line(q, INK, 0.105 * s)
        p.line(q, "8a5a30", 0.075 * s)


def feast_table(w=640, h=170):
    """통나무 상과 접시 (고기는 승리 무대가 하나씩 쌓는다)."""
    p = Pen(w, h)
    up = 0.355
    for x in (0.17, 0.83):
        p.poly([(x - 0.045, 0.44 - up), (x + 0.045, 0.44 - up), (x + 0.055, 0.605 - up), (x - 0.055, 0.605 - up)], "7a4f2a", INK, 0.012)
    p.poly([(0.06, 0.385 - up), (0.94, 0.385 - up), (0.97, 0.47 - up), (0.03, 0.47 - up)], "a8702f", INK, 0.012)
    p.line([(0.10, 0.427 - up), (0.90, 0.427 - up)], "c98f47", 0.010)
    p.poly([(x, y - up) for x, y in [(0.20, 0.40), (0.80, 0.40), (0.76, 0.45), (0.70, 0.415), (0.62, 0.455), (0.5, 0.42), (0.38, 0.455), (0.30, 0.415), (0.24, 0.45)]], "e07a2f", INK, 0.008)
    p.oval(0.5, 0.385 - up, 0.30, 0.020, "f7efd9", INK, 0.010)
    return p.done()


def crest(kind, size=256):
    """광장에 나오는 네 사도의 문장: 원화 대신 누가 무엇을 하는지 알아볼 수 있는 그림."""
    ring = {"tig": "f0932b", "benny": "d9534a", "lupo": "7a5cc4", "diana": "4f7732"}[kind]
    p = Pen(size)
    p.oval(0.5, 0.5, 0.46, 0.46, INK, None)
    p.oval(0.5, 0.5, 0.435, 0.435, ring, None)
    p.oval(0.5, 0.5, 0.365, 0.365, "fbf3dc", None)
    if kind in ("tig", "lupo"):
        fur, inner = ("f7a63b", "fff0d2") if kind == "tig" else ("b9a7e8", "f3edff")
        for s in (-1, 1):
            if kind == "tig":
                p.oval(0.5 + s * 0.19, 0.33, 0.085, 0.085, fur, INK, 0.018)
                p.oval(0.5 + s * 0.19, 0.335, 0.04, 0.04, inner, None)
            else:
                p.poly([(0.5 + s * 0.08, 0.36), (0.5 + s * 0.27, 0.19), (0.5 + s * 0.27, 0.46)], fur, INK, 0.018)
                p.poly([(0.5 + s * 0.15, 0.36), (0.5 + s * 0.235, 0.27), (0.5 + s * 0.235, 0.42)], inner, None)
        p.oval(0.5, 0.52, 0.265, 0.225, fur, INK, 0.018)
        p.oval(0.5, 0.605, 0.13, 0.095, inner, None)
        if kind == "tig":
            for x, y0, y1 in ((0.5, 0.32, 0.40), (0.435, 0.335, 0.39), (0.565, 0.335, 0.39)):
                p.line([(x, y0), (x, y1)], INK, 0.022)
            for s in (-1, 1):
                for y in (0.52, 0.58):
                    p.line([(0.5 + s * 0.235, y), (0.5 + s * 0.165, y + 0.008)], INK, 0.020)
                p.oval(0.5 + s * 0.105, 0.50, 0.030, 0.042, INK, None)
                p.oval(0.5 + s * 0.095, 0.487, 0.010, 0.013, "ffffff", None)
            p.oval(0.5, 0.66, 0.060, 0.045, "a52d2d", INK, 0.014)  # 포효하는 입
        else:
            for s in (-1, 1):  # 얄밉게 웃는 눈
                p.line([(0.5 + s * 0.15, 0.50), (0.5 + s * 0.105, 0.47), (0.5 + s * 0.06, 0.50)], INK, 0.022)
            p.line([(0.42, 0.625), (0.46, 0.655), (0.5, 0.635), (0.54, 0.655), (0.58, 0.625)], INK, 0.018)
        p.oval(0.5, 0.575, 0.030, 0.020, INK, None)
    elif kind == "benny":  # 고기 꼬치
        p.line([(0.27, 0.75), (0.75, 0.25)], INK, 0.050)
        p.line([(0.27, 0.75), (0.75, 0.25)], "d9b27a", 0.026)
        for k, (t, col) in enumerate(((0.24, "b4532a"), (0.40, "6d9a3c"), (0.55, "d9743a"), (0.70, "e8b53a"), (0.85, "b4532a"))):
            x, y = 0.27 + 0.48 * t, 0.75 - 0.50 * t
            r = 0.092 if k % 2 == 0 else 0.070
            p.oval(x, y, r, r * 0.8, col, INK, 0.018, 0.8)
            p.oval(x - 0.02, y - 0.025, r * 0.4, r * 0.18, "ffe0b0", None, 0, 0.8)
    else:  # 꿀밤 주먹
        for a in (-2.5, -2.0, -1.15, -0.65):
            p.line([(0.5 + math.cos(a) * 0.27, 0.54 + math.sin(a) * 0.27), (0.5 + math.cos(a) * 0.335, 0.54 + math.sin(a) * 0.335)], ring, 0.030)
        p.poly([(0.42, 0.66), (0.60, 0.66), (0.62, 0.80), (0.40, 0.80)], "f1c79c", INK, 0.018)
        p.oval(0.5, 0.56, 0.19, 0.145, "f6d3ab", INK, 0.018)
        for x in (0.365, 0.455, 0.545, 0.635):
            p.oval(x, 0.475, 0.052, 0.075, "f6d3ab", INK, 0.016)
        p.oval(0.43, 0.60, 0.115, 0.045, "f6d3ab", INK, 0.016, -0.15)
    return p.done()


def law_icon(size=512):
    s = size
    y, x = np.mgrid[0:s, 0:s].astype(np.float32)
    top, bottom = np.array(hexc("16200f")[:3], np.float32), np.array(hexc("3a2a14")[:3], np.float32)
    img = top + (bottom - top) * (y / s)[..., None]
    glow = np.clip(1 - np.sqrt((x - s / 2) ** 2 + (y - s * 0.62) ** 2) / (s * 0.58), 0, 1)[..., None] ** 1.6
    img = img + glow * np.array(hexc("ff9a3c")[:3], np.float32) * 0.62
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    p = Pen(size)
    campfire(p, 0.5, 0.80, 0.86)
    meat(p, 0.5, 0.36, 0.72, -0.35)
    for cx, cy, r in ((0.16, 0.22, 0.020), (0.84, 0.18, 0.024), (0.12, 0.56, 0.014), (0.88, 0.60, 0.016)):
        p.poly([(cx, cy - r * 2), (cx + r * 0.5, cy - r * 0.5), (cx + r * 2, cy), (cx + r * 0.5, cy + r * 0.5), (cx, cy + r * 2), (cx - r * 0.5, cy + r * 0.5), (cx - r * 2, cy), (cx - r * 0.5, cy - r * 0.5)], "ffe28a", None)
    im.alpha_composite(p.done())
    return im.convert("RGB")


if __name__ == "__main__":
    os.makedirs("assets/board/beast_forest", exist_ok=True)
    os.makedirs("assets/fx/beast_v150", exist_ok=True)
    decal_feast().save("assets/board/decals/BOARD_FEAST.png", optimize=True)
    decal_plaza().save("assets/board/decals/BOARD_PLAZA.png", optimize=True)
    surface().save("assets/board/beast_forest/board_surface.png", optimize=True)
    law_icon().quantize(192, dither=Image.Dither.FLOYDSTEINBERG).save("content_trickcal/illustrations/laws/LAW_02_BEAST_FEAST.png", optimize=True)
    one = Pen(160)
    meat(one, 0.5, 0.5, 0.86, -0.4)
    one.done().save("assets/fx/beast_v150/meat.webp", quality=88)
    feast_table().save("assets/fx/beast_v150/table.webp", quality=88)
    for who in ("tig", "benny", "lupo", "diana"):
        crest(who).save("assets/fx/beast_v150/host_%s.webp" % who, quality=86)
    print("ok")
