"""미니 장난감 계열 진화 기물(1.4.0 M5 EVO_11) 임시 토큰 그림 — 2D 아트 AI 납품 전까지 쓰는 코드 생성 그림 (V1_4 10.6 F3).
같은 경로에 정식 그림을 덮어쓰면 그대로 바뀐다. 실행: python3 tools/art/build_toy_pawn_placeholders.py (저장소 루트에서)
"""
import math
from PIL import Image, ImageDraw

S = 512
OUT = "content_trickcal/illustrations/pawns/"
INK = (40, 30, 40, 255)


def canvas():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def face(d, cx, cy, gap=44, r=12):
    for side in (-1, 1):
        d.ellipse([cx + side * gap - r, cy - r, cx + side * gap + r, cy + r], fill=INK)
    d.arc([cx - 24, cy + 4, cx + 24, cy + 36], 20, 160, fill=INK, width=7)


def domino():
    im, d = canvas()
    d.rounded_rectangle([156, 40, 356, 470], 36, fill=(250, 250, 245, 255), outline=INK, width=12)
    d.line([(166, 255), (346, 255)], fill=INK, width=10)
    for x, y in [(206, 100), (306, 100), (256, 150), (206, 320), (306, 320), (206, 400), (306, 400)]:
        d.ellipse([x - 20, y - 20, x + 20, y + 20], fill=INK)
    face(d, 256, 200, gap=38, r=0)
    return im


def ball():
    im, d = canvas()
    d.ellipse([66, 66, 446, 446], fill=(105, 219, 124, 235), outline=INK, width=12)
    for k, col in enumerate([(255, 212, 59, 220), (77, 171, 247, 220)]):
        d.arc([96 + k * 30, 120 + k * 30, 416 - k * 30, 390 - k * 30], 200, 340, fill=col, width=26)
    d.ellipse([140, 120, 200, 170], fill=(255, 255, 255, 180))
    face(d, 256, 280)
    return im


def spinner():
    im, d = canvas()
    cx, cy = 256, 256
    for k in range(3):
        a = math.radians(-90 + k * 120)
        x, y = cx + math.cos(a) * 150, cy + math.sin(a) * 150
        d.line([(cx, cy), (x, y)], fill=(173, 181, 189, 255), width=90)
        d.ellipse([x - 80, y - 80, x + 80, y + 80], fill=(204, 93, 232, 255), outline=INK, width=10)
        d.ellipse([x - 34, y - 34, x + 34, y + 34], fill=(233, 236, 239, 255), outline=INK, width=6)
    d.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(252, 196, 25, 255), outline=INK, width=10)
    face(d, cx, cy - 6, gap=26, r=9)
    return im


def lego():
    im, d = canvas()
    d.rounded_rectangle([76, 200, 436, 460], 24, fill=(240, 62, 62, 255), outline=INK, width=12)
    for x in (156, 356):
        d.rounded_rectangle([x - 60, 120, x + 60, 214], 18, fill=(250, 82, 82, 255), outline=INK, width=10)
        d.ellipse([x - 60, 100, x + 60, 150], fill=(255, 135, 135, 255), outline=INK, width=8)
    face(d, 256, 320)
    return im


if __name__ == "__main__":
    for name, fn in [("TOY_DOMINO", domino), ("TOY_BALL", ball), ("TOY_SPINNER", spinner), ("TOY_LEGO", lego)]:
        fn().save(OUT + name + ".png")
    lego().save(OUT + "PAWN_TOY.png")
    print("ok")
