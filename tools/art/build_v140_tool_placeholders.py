"""1.4.0 판정 도구 4종 임시 증강 그림 (V1_4 10.6 F3: 정식 2D 그림은 2D 아트 AI 납품). 같은 경로에 덮어쓰면 바뀐다."""
from PIL import Image, ImageDraw
S = 512
def base(top, bot):
    im = Image.new("RGB", (S, S)); d = ImageDraw.Draw(im)
    for y in range(S):
        t = y / S; d.line([(0, y), (S, y)], fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
    return im, d
def hx(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
INK = hx("1b1b2f")
# 악어
im, d = base(hx("d3f9d8"), hx("69db7c"))
d.rounded_rectangle([80, 230, 440, 380], 60, fill=hx("2f9e44"), outline=INK, width=8)
d.polygon([(110, 240), (430, 160), (440, 250)], fill=hx("37b24d"), outline=INK)
for k in range(8):
    x = 130 + k * 36; d.polygon([(x, 250), (x + 26, 250), (x + 13, 290)], fill="white", outline=INK)
d.ellipse([330, 170, 370, 210], fill="white", outline=INK, width=5); d.ellipse([345, 182, 362, 200], fill=INK)
im.save("content_trickcal/illustrations/dice/DICE_CROC.png")
# 후쿠비키
im, d = base(hx("fff3bf"), hx("ffa94d"))
pts = [(256 + 150 * __import__('math').cos(a * 3.14159 / 4 + 0.39), 230 + 150 * __import__('math').sin(a * 3.14159 / 4 + 0.39)) for a in range(8)]
d.polygon(pts, fill=hx("c08552"), outline=INK); d.line([(256, 230), (430, 120)], fill=INK, width=12); d.ellipse([415, 100, 455, 140], fill=hx("c92a2a"), outline=INK, width=5)
d.rounded_rectangle([150, 380, 362, 440], 20, fill=hx("8f5f3a"), outline=INK, width=6)
cols = ["ffffff", "4dabf7", "fa5252", "fcc419"]
for k, c in enumerate(cols): d.ellipse([170 + k * 48, 392, 206 + k * 48, 428], fill=hx(c), outline=INK, width=3)
im.save("content_trickcal/illustrations/dice/DICE_FUKUBIKI.png")
# 탄산캔
im, d = base(hx("d0ebff"), hx("4dabf7"))
d.rounded_rectangle([170, 120, 342, 420], 30, fill=hx("1c7ed6"), outline=INK, width=8)
d.rounded_rectangle([185, 105, 327, 140], 16, fill=hx("ced4da"), outline=INK, width=6)
d.rectangle([170, 230, 342, 300], fill="white"); d.text((215, 250), "SODA", fill=hx("1c7ed6"))
for k in range(6): d.ellipse([200 + k * 20, 60 - (k % 2) * 20, 230 + k * 20, 90 - (k % 2) * 20], fill="white", outline=hx("74c0fc"), width=3)
im.save("content_trickcal/illustrations/dice/DICE_SODA.png")
# 노래방
im, d = base(hx("f3d9fa"), hx("ae3ec9"))
d.rounded_rectangle([90, 90, 420, 300], 24, fill=hx("212529"), outline=INK, width=8)
d.text((190, 170), "100", fill=hx("69db7c"))
for k in range(3):
    x = 140 + k * 80; d.rectangle([x, 150, x + 60, 160], fill=hx("69db7c")); d.rectangle([x, 230, x + 60, 240], fill=hx("69db7c")); d.rectangle([x, 150, x + 10, 240], fill=hx("69db7c")); d.rectangle([x + 50, 150, x + 60, 240], fill=hx("69db7c"))
d.ellipse([200, 320, 260, 380], fill=hx("adb5bd"), outline=INK, width=6); d.line([(230, 380), (300, 470)], fill=INK, width=18)
im.save("content_trickcal/illustrations/dice/DICE_KARAOKE.png")
print("ok")
