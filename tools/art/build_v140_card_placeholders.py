"""1.4.0 생떼 카드 6종 · 초증강 2종 임시 그림 — 2D 아트 AI 납품 전까지 쓰는 코드 생성 그림 (V1_4 10.6 F3).
같은 경로에 정식 그림을 덮어쓰면 그대로 바뀐다. 실행: python3 tools/art/build_v140_card_placeholders.py (저장소 루트에서)
"""
import math
from PIL import Image, ImageDraw


def hexc(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def base(size, top, bottom):
    w, h = size
    im = Image.new("RGB", size)
    d = ImageDraw.Draw(im)
    t, b = hexc(top), hexc(bottom)
    for y in range(h):
        k = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(t[i] + (b[i] - t[i]) * k) for i in range(3)))
    return im, d


def card(name, size=(1448, 1086)):
    w, h = size
    cx, cy = w / 2, h / 2
    ink = hexc("1b1b2f")
    if name == "CNT_16":  # 계획대로: 그을린 노트와 번쩍이는 안경
        im, d = base(size, "1d2b53", "4c6ef5")
        d.rounded_rectangle([cx - 300, cy - 260, cx + 300, cy + 260], 30, fill=hexc("212529"), outline=hexc("f8f9fa"), width=10)
        for k in range(5):
            d.line([(cx - 240, cy - 160 + k * 80), (cx + 240, cy - 160 + k * 80)], fill=hexc("868e96"), width=6)
        for side in (-1, 1):
            d.ellipse([cx + side * 150 - 90, cy - 420, cx + side * 150 + 90, cy - 300], outline=hexc("ffe066"), width=14)
        d.line([(cx - 60, cy - 360), (cx + 60, cy - 360)], fill=hexc("ffe066"), width=12)
    elif name == "TRP_11":  # 역주행 표지판: 거꾸로 뒤집힌 화살표 + 고양이 귀
        im, d = base(size, "3b1f6b", "9775fa")
        d.rectangle([cx - 24, cy, cx + 24, cy + 420], fill=hexc("adb5bd"))
        d.regular_polygon((cx, cy - 60, 300), 8, fill=hexc("fa5252"), outline=hexc("ffffff"))
        d.polygon([(cx + 180, cy - 60), (cx - 20, cy - 220), (cx - 20, cy - 120), (cx - 180, cy - 120), (cx - 180, cy), (cx - 20, cy), (cx - 20, cy + 100)], fill=hexc("ffffff"))
        for side in (-1, 1):
            d.polygon([(cx + side * 200, cy - 330), (cx + side * 120, cy - 470), (cx + side * 60, cy - 340)], fill=hexc("343a40"))
    elif name == "ACT_28":  # 변신!: 점 눈 젤리
        im, d = base(size, "862e9c", "f783ac")
        d.ellipse([cx - 360, cy - 260, cx + 360, cy + 340], fill=hexc("e599f7"), outline=hexc("5f3dc4"), width=14)
        for side in (-1, 1):
            d.ellipse([cx + side * 120 - 16, cy - 40, cx + side * 120 + 16, cy - 8], fill=ink)
        d.arc([cx - 80, cy - 20, cx + 80, cy + 80], 20, 160, fill=ink, width=10)
    elif name == "ACT_31":  # 서버 롤백: 로딩 링 + 되감기
        im, d = base(size, "0b7285", "3bc9db")
        d.arc([cx - 280, cy - 280, cx + 280, cy + 280], 40, 330, fill=hexc("ffffff"), width=40)
        d.polygon([(cx + 230, cy - 170), (cx + 340, cy - 40), (cx + 170, cy - 50)], fill=hexc("ffffff"))
        for k in range(2):
            x = cx - 120 + k * 120
            d.polygon([(x + 90, cy - 100), (x + 90, cy + 100), (x - 30, cy)], fill=hexc("fcc419"))
    elif name == "ACT_32":  # 그림자 분신술: 연기 두 덩이와 실루엣 둘
        im, d = base(size, "212529", "495057")
        for side in (-1, 1):
            x = cx + side * 260
            for k in range(6):
                a = k * math.tau / 6
                d.ellipse([x + math.cos(a) * 110 - 120, cy + math.sin(a) * 70 - 90, x + math.cos(a) * 110 + 120, cy + math.sin(a) * 70 + 90], fill=hexc("dee2e6"))
            d.ellipse([x - 60, cy - 260, x + 60, cy - 140], fill=hexc("fd7e14"))
            d.rounded_rectangle([x - 70, cy - 140, x + 70, cy + 60], 30, fill=hexc("fd7e14"))
    elif name == "TRP_12":  # 미믹 상자 (M6): 입을 쩍 벌린 보물상자 + 보라 이빨·혀
        im, d = base(size, "2b1a4a", "7048e8")
        d.rounded_rectangle([cx - 330, cy - 20, cx + 330, cy + 300], 30, fill=hexc("b0712f"), outline=ink, width=12)
        d.polygon([(cx - 330, cy - 20), (cx + 330, cy - 20), (cx + 290, cy - 330), (cx - 290, cy - 330)], fill=hexc("c98a3f"), outline=ink)
        d.rectangle([cx - 330, cy - 40, cx + 330, cy + 10], fill=hexc("3b1f0f"))
        for k in range(8):
            x = cx - 300 + k * 85
            d.polygon([(x, cy - 30), (x + 40, cy + 70), (x + 80, cy - 30)], fill=hexc("f8f9fa"), outline=ink)
            d.polygon([(x, cy - 45), (x + 40, cy - 140), (x + 80, cy - 45)], fill=hexc("f8f9fa"), outline=ink)
        d.ellipse([cx - 120, cy - 10, cx + 120, cy + 120], fill=hexc("e64980"))
        d.rectangle([cx - 40, cy + 120, cx + 40, cy + 200], fill=hexc("ffd43b"), outline=ink, width=8)
    elif name == "TRP_13":  # 전기자석파 (M6): 노란 번개 링이 감싼 말
        im, d = base(size, "1b1f3b", "f59f00")
        for k in range(3):
            r = 200 + k * 110
            d.ellipse([cx - r, cy - r * 0.6, cx + r, cy + r * 0.6], outline=hexc("ffe066"), width=14)
        d.ellipse([cx - 70, cy - 260, cx + 70, cy - 120], fill=hexc("f8f9fa"), outline=ink, width=8)
        d.polygon([(cx - 110, cy + 120), (cx + 110, cy + 120), (cx + 50, cy - 130), (cx - 50, cy - 130)], fill=hexc("f8f9fa"), outline=ink)
        d.polygon([(cx + 260, cy - 380), (cx + 120, cy - 120), (cx + 220, cy - 120), (cx + 80, cy + 140), (cx + 330, cy - 200), (cx + 230, cy - 200), (cx + 340, cy - 380)], fill=hexc("ffd43b"), outline=ink)
    else:  # ACT_36 핵폭탄: 빨간 레이저 조준점과 경고 링
        im, d = base(size, "2b0a0a", "c92a2a")
        for k in range(4):
            r = 120 + k * 110
            d.ellipse([cx - r, cy - r * 0.55, cx + r, cy + r * 0.55], outline=hexc("ff8787"), width=10)
        d.ellipse([cx - 40, cy - 24, cx + 40, cy + 24], fill=hexc("ff0000"))
        d.line([(cx, 0), (cx, cy)], fill=hexc("ff4d4d"), width=8)
        d.regular_polygon((cx, cy - 330, 110), 3, fill=hexc("ffd43b"), outline=ink)
        d.rectangle([cx - 10, cy - 370, cx + 10, cy - 310], fill=ink)
    return im


def super_art(name, size=(1254, 1254)):
    w, h = size
    cx, cy = w / 2, h / 2
    if name == "SUPER_20":  # 공용 손패: 금빛 탁자 위 카드 더미로 뻗는 4색 손
        im, d = base(size, "5c3d00", "ffd43b")
        d.ellipse([cx - 460, cy - 260, cx + 460, cy + 260], fill=hexc("e67700"), outline=hexc("fff3bf"), width=14)
        for k in range(5):
            d.rounded_rectangle([cx - 90 + k * 12, cy - 140 - k * 14, cx + 90 + k * 12, cy + 100 - k * 14], 18, fill=hexc("f8f9fa"), outline=hexc("343a40"), width=6)
        for k, col in enumerate(["ff6b6b", "4dabf7", "69db7c", "ffd43b"]):
            a = k * math.tau / 4 + math.pi / 4
            x, y = cx + math.cos(a) * 520, cy + math.sin(a) * 520
            d.line([(x, y), (cx + math.cos(a) * 200, cy + math.sin(a) * 200)], fill=hexc(col), width=70)
    else:  # SUPER_21 핑거 스냅: 건틀릿과 흩어지는 재
        im, d = base(size, "3b1f6b", "e8590c")
        d.rounded_rectangle([cx - 200, cy - 80, cx + 160, cy + 300], 60, fill=hexc("fab005"), outline=hexc("5c3d00"), width=12)
        for k in range(4):
            d.rounded_rectangle([cx - 190 + k * 90, cy - 320 + abs(k - 1) * 40, cx - 120 + k * 90, cy - 60], 30, fill=hexc("fab005"), outline=hexc("5c3d00"), width=10)
        import random
        rnd = random.Random(21)
        for _ in range(160):
            x, y, r = rnd.uniform(cx + 120, w), rnd.uniform(0, h), rnd.uniform(4, 14)
            d.ellipse([x - r, y - r, x + r, y + r], fill=hexc("adb5bd") if rnd.random() < 0.6 else hexc("ffa94d"))
        d.ellipse([cx - 60, cy - 420, cx + 60, cy - 300], fill=hexc("ffffff"))
    return im


if __name__ == "__main__":
    import sys
    wanted = sys.argv[1:]  # 이름을 주면 그것만 만든다 (아트 AI가 덮어쓴 그림을 다시 덮지 않게)
    for name in ["CNT_16", "TRP_11", "TRP_12", "TRP_13", "ACT_28", "ACT_31", "ACT_32", "ACT_36"]:
        if not wanted or name in wanted:
            card(name).save("assets/cards/%s.png" % name)
    for name in ["SUPER_20", "SUPER_21"]:
        if not wanted or name in wanted:
            super_art(name).save("content_trickcal/illustrations/augments/%s.png" % name)
    print("ok")
