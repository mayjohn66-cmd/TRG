"""간식 계열 진화 기물(1.4.0 EVO_12) 임시 토큰 그림 — 2D 아트 AI 납품 전까지 쓰는 코드 생성 그림 (V1_4 10.6 F3).
같은 경로에 정식 그림을 덮어쓰면 그대로 바뀐다. 실행: python3 tools/art/build_snack_pawn_placeholders.py (저장소 루트에서)
"""
from PIL import Image, ImageDraw

S = 512
OUT = "content_trickcal/illustrations/pawns/"
INK = (60, 30, 40, 255)


def canvas():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def eyes(d, cx, cy, gap=46, r=14):
    for side in (-1, 1):
        d.ellipse([cx + side * gap - r, cy - r, cx + side * gap + r, cy + r], fill=INK)
        d.ellipse([cx + side * gap - r * 0.3, cy - r * 0.7, cx + side * gap + r * 0.3, cy - r * 0.1], fill=(255, 255, 255, 255))
    d.arc([cx - 26, cy + 4, cx + 26, cy + 40], 20, 160, fill=INK, width=7)


def jelly_bear():
    im, d = canvas()
    body = (255, 107, 157, 230)
    for ear in (-1, 1):
        d.ellipse([256 + ear * 110 - 52, 70, 256 + ear * 110 + 52, 174], fill=body, outline=INK, width=10)
    d.ellipse([136, 220, 376, 470], fill=body, outline=INK, width=10)
    d.ellipse([146, 96, 366, 300], fill=body, outline=INK, width=10)
    d.ellipse([196, 130, 250, 170], fill=(255, 220, 235, 200))
    eyes(d, 256, 200)
    return im


def donut():
    im, d = canvas()
    d.ellipse([56, 96, 456, 456], fill=(232, 170, 100, 255), outline=INK, width=10)
    d.ellipse([76, 106, 436, 420], fill=(255, 158, 197, 255))
    d.ellipse([196, 216, 316, 316], fill=(0, 0, 0, 0), outline=INK, width=10)
    hole = Image.new("L", (S, S), 0)
    ImageDraw.Draw(hole).ellipse([201, 221, 311, 311], fill=255)
    im.paste((0, 0, 0, 0), (0, 0), hole)
    for x, y, c in [(140, 180, "fff"), (330, 170, "74c0fc"), (370, 300, "ffe066"), (150, 330, "8ce99a"), (250, 380, "fff")]:
        col = tuple(int((c * 2)[i:i + 2], 16) for i in (0, 2, 4)) if len(c) == 3 else tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
        d.rounded_rectangle([x - 18, y - 6, x + 18, y + 6], radius=6, fill=col + (255,))
    eyes(d, 256, 160, gap=70, r=12)
    return im


def pudding():
    im, d = canvas()
    d.polygon([(120, 450), (392, 450), (350, 170), (162, 170)], fill=(255, 224, 130, 255), outline=INK)
    d.line([(120, 450), (392, 450), (350, 170), (162, 170), (120, 450)], fill=INK, width=10)
    d.ellipse([150, 120, 362, 220], fill=(150, 80, 30, 255), outline=INK, width=10)
    d.polygon([(170, 175), (200, 250), (230, 180), (280, 240), (320, 178), (345, 180)], fill=(150, 80, 30, 255))
    d.ellipse([90, 420, 422, 480], outline=(255, 255, 255, 180), width=8)
    eyes(d, 256, 320, gap=56)
    return im


def macaron():
    im, d = canvas()
    shell = (178, 151, 252, 255)
    d.rounded_rectangle([86, 120, 426, 250], radius=64, fill=shell, outline=INK, width=10)
    d.rounded_rectangle([96, 240, 416, 296], radius=24, fill=(255, 245, 250, 255), outline=INK, width=8)
    d.rounded_rectangle([86, 286, 426, 416], radius=64, fill=shell, outline=INK, width=10)
    for x in range(110, 410, 34):
        d.ellipse([x, 236, x + 16, 252], fill=shell)
    eyes(d, 256, 180, gap=60, r=12)
    return im


if __name__ == "__main__":
    for name, fn in [("SNACK_JELLY_BEAR", jelly_bear), ("SNACK_DONUT", donut), ("SNACK_PUDDING", pudding), ("SNACK_MACARON", macaron)]:
        fn().save(OUT + name + ".png")
    jelly_bear().save(OUT + "PAWN_SNACK.png")
    print("ok")
