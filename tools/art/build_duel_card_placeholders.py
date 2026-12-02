"""1.4.0 종목별 일기토 6종(ACT_09A~F) 임시 카드 그림 — 기존 ACT_09 그림에 종목 심볼 배지를 얹는다 (V1_4 9.4 · 10.7 I3).
2D 아트 AI가 같은 경로에 정식 그림을 덮어쓰면 그대로 바뀐다. 실행: python3 tools/art/build_duel_card_placeholders.py
"""
import math
from PIL import Image, ImageDraw

INK = (30, 24, 32)


def badge(d, cx, cy, r, color):
    d.ellipse([cx - r - 10, cy - r - 10, cx + r + 10, cy + r + 10], fill=(255, 255, 255))
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color, outline=INK, width=8)


def rps(d, cx, cy, r):  # 주먹
    d.rounded_rectangle([cx - r * .5, cy - r * .35, cx + r * .5, cy + r * .45], 30, fill=(255, 224, 189), outline=INK, width=8)
    for k in range(4):
        x = cx - r * .45 + k * r * .25
        d.ellipse([x, cy - r * .55, x + r * .25, cy - r * .2], fill=(255, 224, 189), outline=INK, width=6)


def gun(d, cx, cy, r):  # 리볼버
    d.rectangle([cx - r * .6, cy - r * .3, cx + r * .5, cy - r * .05], fill=(73, 80, 87), outline=INK, width=6)
    d.polygon([(cx - r * .6, cy - r * .05), (cx - r * .2, cy - r * .05), (cx - r * .35, cy + r * .55), (cx - r * .7, cy + r * .5)], fill=(134, 89, 45), outline=INK)
    d.ellipse([cx - r * .2, cy - r * .35, cx + r * .1, cy + r * .1], fill=(173, 181, 189), outline=INK, width=5)


def cap(d, cx, cy, r):  # 병뚜껑
    pts = []
    for k in range(42):
        a = k * math.tau / 42
        rr = r * (.6 if k % 2 == 0 else .52)
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=(250, 82, 82), outline=INK)
    d.ellipse([cx - r * .3, cy - r * .3, cx + r * .3, cy + r * .3], fill=(255, 255, 255), outline=INK, width=5)


def ecard(d, cx, cy, r):  # E카드 (황제 왕관 카드)
    d.rounded_rectangle([cx - r * .4, cy - r * .6, cx + r * .4, cy + r * .6], 16, fill=(255, 249, 219), outline=INK, width=8)
    d.polygon([(cx - r * .25, cy + r * .1), (cx - r * .25, cy - r * .25), (cx - r * .1, cy - r * .05), (cx, cy - r * .3), (cx + r * .1, cy - r * .05), (cx + r * .25, cy - r * .25), (cx + r * .25, cy + r * .1)], fill=(252, 196, 25), outline=INK)


def bell(d, cx, cy, r):  # 할리갈리 종
    d.ellipse([cx - r * .55, cy + r * .15, cx + r * .55, cy + r * .45], fill=(173, 181, 189), outline=INK, width=6)
    d.chord([cx - r * .45, cy - r * .5, cx + r * .45, cy + r * .5], 180, 360, fill=(252, 196, 25), outline=INK, width=8)
    d.ellipse([cx - r * .12, cy - r * .62, cx + r * .12, cy - r * .4], fill=INK)


def spiky(d, cx, cy, r):  # 스피키 (가시 유령)
    pts = []
    for k in range(20):
        a = k * math.tau / 20
        rr = r * (.62 if k % 2 == 0 else .46)
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=(140, 233, 154), outline=INK)
    for side in (-1, 1):
        d.ellipse([cx + side * r * .18 - 12, cy - 16, cx + side * r * .18 + 12, cy + 8], fill=INK)


def stopwatch(d, cx, cy, r):  # 스톱워치 (5초의 심판, 1.4.0 M6)
    d.rectangle([cx - r * .1, cy - r * .78, cx + r * .1, cy - r * .58], fill=(173, 181, 189), outline=INK, width=5)
    d.ellipse([cx - r * .58, cy - r * .55, cx + r * .58, cy + r * .6], fill=(248, 249, 250), outline=INK, width=8)
    d.line([(cx, cy + r * .02), (cx, cy - r * .38)], fill=INK, width=8)
    d.line([(cx, cy + r * .02), (cx + r * .28, cy + r * .02)], fill=(250, 82, 82), width=8)
    d.ellipse([cx - 9, cy - 7, cx + 9, cy + 11], fill=INK)


if __name__ == "__main__":
    import sys
    wanted = sys.argv[1:]  # 글자를 주면 그것만 만든다 (아트 AI가 덮어쓴 그림을 다시 덮지 않게)
    base = Image.open("assets/cards/ACT_09.png").convert("RGB")
    w, h = base.size
    for letter, draw, color in [("A", rps, (255, 146, 43)), ("B", gun, (134, 89, 45)), ("C", cap, (77, 171, 247)), ("D", ecard, (151, 117, 250)), ("E", bell, (64, 192, 87)), ("F", spiky, (112, 72, 232)), ("G", stopwatch, (250, 176, 5))]:
        if wanted and letter not in wanted:
            continue
        im = base.copy()
        d = ImageDraw.Draw(im)
        r = int(min(w, h) * 0.12)
        cx, cy = int(r * 1.35), int(r * 1.35)  # 왼쪽 위 빈 하늘 (인물 얼굴을 가리지 않는다)
        badge(d, cx, cy, r, color)
        draw(d, cx, cy, r)
        im.save("assets/cards/ACT_09%s.png" % letter)
    print("ok")
