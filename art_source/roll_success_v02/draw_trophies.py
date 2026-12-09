"""HANDOFF-094 RollSuccess v02 전리품 선반 스프라이트 12종을 그린다.

손으로 짠 벡터 도형(PIL)을 4배 크기로 그린 뒤 256x256으로 줄여 WebP로 저장한다.
트릭컬 셀 채색 화풍: 굵은 갈색 외곽선(#3B2A1E) + 밑색 + 그림자 띠 + 하이라이트.
잉크 도장 계열(노래방 100 · 붉은 6 · 불스아이)은 v01 별·초승달·엄지척처럼 외곽선 없는 평면 잉크.

실행: python3 art_source/roll_success_v02/draw_trophies.py  (저장소 루트에서)
결과: assets/ui/trickcal/roll_success_v02/*.webp + art.source.json(SHA 기록)
"""
import hashlib
import json
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "ui", "trickcal", "roll_success_v02")
FONT = os.path.join(ROOT, "assets", "fonts", "TRGComicResultDigits.ttf")
S = 4                 # 슈퍼샘플 배율
N = 256 * S           # 작업 캔버스
LINE = "#3B2A1E"      # 굵은 갈색 외곽선
W = 9 * S             # 외곽선 두께 (256px 기준 9px)
QUALITY = 85


def canvas():
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def p(*values):
    """256 기준 좌표를 작업 캔버스 좌표로."""
    return [v * S for v in values]


def poly(draw, points, fill, outline=LINE, width=W):
    pts = [(x * S, y * S) for x, y in points]
    draw.polygon(pts, fill=fill)
    if outline:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")
        for x, y in pts:
            r = width / 2
            draw.ellipse([x - r, y - r, x + r, y + r], fill=outline)


def rrect(draw, box, radius, fill, outline=LINE, width=W):
    draw.rounded_rectangle(p(*box), radius=radius * S, fill=fill, outline=outline, width=width if outline else 0)


def ellipse(draw, box, fill, outline=LINE, width=W):
    draw.ellipse(p(*box), fill=fill, outline=outline, width=width if outline else 0)


def masked(img, mask_draw_fn, paint_fn):
    """mask_draw_fn이 그린 영역 안에만 paint_fn(그림자·하이라이트)을 칠한다."""
    mask = Image.new("L", (N, N), 0)
    mask_draw_fn(ImageDraw.Draw(mask))
    layer = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    paint_fn(ImageDraw.Draw(layer))
    layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", (N, N), 0), mask))
    img.alpha_composite(layer)


def finish(img, name, flat=False):
    small = img.resize((256, 256), Image.LANCZOS)
    path = os.path.join(OUT, name)
    small.save(path, "WEBP", quality=QUALITY, method=6, exact=flat)
    return path


# ---------------------------------------------------------------- A. 실물 계열

def casing():
    """황동 탄피: 옆으로 누운 빈 탄피 (뒤쪽 테두리 림 + 열린 입구)."""
    img, d = canvas()
    body = (58, 96, 206, 160)
    rrect(d, body, 10, "#E8B84A")
    masked(img, lambda m: m.rounded_rectangle(p(*body), radius=10 * S, fill=255),
           lambda l: (l.rectangle(p(58, 140, 206, 166), fill="#C38A2C"), l.rectangle(p(66, 106, 200, 117), fill="#FFE9A8")))
    d = ImageDraw.Draw(img)
    rrect(d, body, 10, None)
    rrect(d, (38, 86, 66, 170), 7, "#D9A23A")  # 뒤쪽 림(테두리)
    ellipse(d, (47, 117, 59, 139), "#8A5A1E", outline=None)  # 뇌관
    ellipse(d, (188, 94, 222, 162), "#5A3A18")  # 열린 입구
    ellipse(d, (197, 106, 213, 150), "#2E1E10", outline=None)
    return finish(img, "casing.webp")


def icecream_stick():
    """나무 아이스크림 막대: 둥근 끝 + 결 + 가운데 별 불도장."""
    img, d = canvas()
    body = (30, 104, 226, 152)
    rrect(d, body, 24, "#EBC68C")
    masked(img, lambda m: m.rounded_rectangle(p(*body), radius=24 * S, fill=255),
           lambda l: (l.rectangle(p(30, 136, 226, 156), fill="#C99A5C"), l.rectangle(p(46, 112, 210, 119), fill="#FBE3B8")))
    d = ImageDraw.Draw(img)
    for x0, x1, y in ((52, 92, 128), (150, 200, 126), (110, 140, 140)):
        d.line(p(x0, y, x1, y), fill="#B9864A", width=3 * S)
    rrect(d, body, 24, None)
    star = []
    for i in range(10):
        r = 17 if i % 2 == 0 else 7.5
        a = -math.pi / 2 + i * math.pi / 5
        star.append((128 + r * math.cos(a), 128 + r * math.sin(a)))
    poly(d, star, "#7A3E1A", outline=None)
    return finish(img, "icecream_stick.webp")


def omikuji():
    """끈에 묶인 오미쿠지 종이: 위 매듭 + 길게 접힌 종이 + 붉은 줄."""
    img, d = canvas()
    slip = [(102, 74), (154, 74), (150, 236), (106, 236)]
    poly(d, slip, "#FFFBF0")
    masked(img, lambda m: m.polygon([(x * S, y * S) for x, y in slip], fill=255),
           lambda l: (l.rectangle(p(132, 70, 160, 240), fill="#E4DCC8"), l.rectangle(p(118, 96, 124, 220), fill="#D8404A")))
    d = ImageDraw.Draw(img)
    poly(d, slip, None)
    for y in (122, 172):
        d.line(p(106, y, 152, y), fill="#C9BFA8", width=3 * S)
    # 매듭(끈에 감긴 부분)
    poly(d, [(84, 46), (172, 46), (160, 84), (96, 84)], "#FFFBF0")
    rrect(d, (96, 30, 160, 62), 12, "#D8404A")
    d.line(p(110, 46, 146, 46), fill="#9E2A32", width=4 * S)
    return finish(img, "omikuji.webp")


def scratch_ticket():
    """다 긁은 당첨 복권: 크림색 표 + 황금 별 3개 + 가장자리에 남은 은박 부스러기."""
    img, d = canvas()
    ticket = (26, 64, 230, 192)
    rrect(d, ticket, 16, "#FFF1C9")
    masked(img, lambda m: m.rounded_rectangle(p(*ticket), radius=16 * S, fill=255),
           lambda l: l.rectangle(p(26, 172, 230, 196), fill="#E8CF94"))
    d = ImageDraw.Draw(img)
    rrect(d, ticket, 16, None)
    rrect(d, (44, 88, 212, 164), 12, "#F7E3A6", width=5 * S)  # 긁는 창
    rnd = random.Random(94)
    for _ in range(24):  # 남은 은박
        x = rnd.choice([rnd.uniform(48, 64), rnd.uniform(192, 208)])
        y = rnd.uniform(92, 160)
        r = rnd.uniform(2.5, 5.0)
        d.ellipse(p(x - r, y - r, x + r, y + r), fill="#BFC6CC")
    for cx in (82, 128, 174):
        star = []
        for i in range(10):
            r = 22 if i % 2 == 0 else 9.5
            a = -math.pi / 2 + i * math.pi / 5
            star.append((cx + r * math.cos(a), 128 + r * math.sin(a)))
        poly(d, star, "#FFC531", width=5 * S)
        d.ellipse(p(cx - 6, 116, cx - 1, 121), fill="#FFF3B5")
    return finish(img, "scratch_ticket.webp")


def soda_can():
    """빈 탄산 캔: 하늘색·흰 띠, 윗면이 열린 구멍 + 풀탭."""
    img, d = canvas()
    body = (70, 64, 186, 226)
    rrect(d, body, 18, "#4FB6E0")
    masked(img, lambda m: m.rounded_rectangle(p(*body), radius=18 * S, fill=255),
           lambda l: (l.rectangle(p(64, 120, 192, 168), fill="#FFFFFF"),
                      l.rectangle(p(156, 60, 192, 230), fill=(30, 80, 120, 70)),
                      l.rectangle(p(84, 76, 94, 216), fill=(255, 255, 255, 120))))
    d = ImageDraw.Draw(img)
    rrect(d, body, 18, None)
    d.line(p(72, 120, 184, 120), fill=LINE, width=4 * S)
    d.line(p(72, 168, 184, 168), fill=LINE, width=4 * S)
    ellipse(d, (66, 44, 190, 86), "#D7DEE3")          # 윗면 뚜껑
    ellipse(d, (98, 56, 140, 74), "#2A2A2A", width=4 * S)  # 열린 구멍
    rrect(d, (138, 54, 170, 70), 8, "#AEB8BF", width=5 * S)  # 풀탭
    ellipse(d, (148, 58, 160, 66), "#7E888F", outline=None)
    return finish(img, "soda_can.webp")


def rainbow_ball():
    """후쿠비키 무지개 구슬: 띠 6색 + 하이라이트."""
    img, d = canvas()
    box = (58, 58, 198, 198)
    colors = ["#FF5A5F", "#FF9F40", "#FFD93D", "#5BD27A", "#4FA8F0", "#9B6BE8"]
    def paint(l):
        for i, c in enumerate(colors):
            y0 = 58 + i * 24
            l.rectangle(p(40, y0, 216, y0 + 25), fill=c)
    masked(img, lambda m: m.ellipse(p(*box), fill=255), paint)
    masked(img, lambda m: m.ellipse(p(*box), fill=255), lambda l: l.ellipse(p(96, 120, 236, 236), fill=(60, 20, 80, 60)))
    d = ImageDraw.Draw(img)
    ellipse(d, box, None)
    ellipse(d, (86, 80, 118, 104), "#FFFFFF", outline=None)
    ellipse(d, (124, 82, 134, 92), "#FFFFFF", outline=None)
    return finish(img, "rainbow_ball.webp")


def capsule_shell():
    """열린 황금 캡슐: 아래 황금 반구 + 비스듬히 벗겨진 투명 뚜껑."""
    img, d = canvas()
    # 아래 반쪽(황금 그릇)
    d.pieslice(p(52, 92, 204, 228), 0, 180, fill="#F2B632", outline=LINE, width=W)
    masked(img, lambda m: m.pieslice(p(52, 92, 204, 228), 0, 180, fill=255),
           lambda l: (l.rectangle(p(40, 196, 220, 232), fill="#C7861C"), l.rectangle(p(70, 166, 186, 174), fill="#FFE07A")))
    d = ImageDraw.Draw(img)
    ellipse(d, (52, 146, 204, 174), "#8A5A16")      # 그릇 안쪽(빈 속)
    ellipse(d, (64, 152, 192, 170), "#5E3B0E", outline=None)
    # 위 반쪽(뚜껑) — 비스듬히 기울여 붙인다
    lid = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lid)
    ld.pieslice(p(60, 40, 196, 176), 180, 360, fill="#FFF6DC", outline=LINE, width=W)
    ld.line(p(64, 108, 192, 108), fill=LINE, width=W)
    ld.ellipse(p(92, 60, 118, 76), fill="#FFFFFF")
    lid = lid.rotate(28, resample=Image.BICUBIC, center=(128 * S, 108 * S), translate=(30 * S, -28 * S))
    img.alpha_composite(lid)
    return finish(img, "capsule_shell.webp")


# ---------------------------------------------------------------- B. 마크·도장 계열

def croc_tooth():
    """하얀 악어 이빨: 분홍 잇몸 위에 박힌 둥근 송곳니."""
    img, d = canvas()
    tooth = [(78, 84), (178, 84), (172, 120), (152, 172), (136, 214), (128, 226), (120, 214), (104, 172), (84, 120)]
    poly(d, tooth, "#FFFDF5")
    masked(img, lambda m: m.polygon([(x * S, y * S) for x, y in tooth], fill=255),
           lambda l: l.polygon(p(142, 80, 190, 80, 160, 176, 132, 232), fill="#E2D9C6"))
    d = ImageDraw.Draw(img)
    poly(d, tooth, None)
    rrect(d, (60, 50, 196, 94), 20, "#F49AA0")  # 잇몸
    d.line(p(82, 64, 116, 64), fill="#FFD0D3", width=6 * S)
    ellipse(d, (100, 104, 114, 150), "#FFFFFF", outline=None)
    return finish(img, "croc_tooth.webp")


def pirate_sword():
    """미니 장난감 칼: 은빛 칼날 + 빨강 손잡이·노랑 코등이."""
    img, d = canvas()
    blade = [(116, 96), (140, 96), (140, 206), (128, 234), (116, 206)]
    poly(d, blade, "#E6EEF2")
    masked(img, lambda m: m.polygon([(x * S, y * S) for x, y in blade], fill=255),
           lambda l: l.rectangle(p(129, 90, 146, 240), fill="#B7C5CE"))
    d = ImageDraw.Draw(img)
    poly(d, blade, None)
    rrect(d, (82, 82, 174, 104), 10, "#FFC531")  # 코등이
    rrect(d, (114, 28, 142, 86), 10, "#E2474F")  # 손잡이
    d.line(p(116, 46, 140, 46), fill="#A8262E", width=4 * S)
    d.line(p(116, 64, 140, 64), fill="#A8262E", width=4 * S)
    ellipse(d, (110, 14, 146, 40), "#FFC531")  # 머리 구슬
    return finish(img, "pirate_sword.webp")


def _ink_texture(img, color, seed):
    """평면 잉크 도장: 한 가지 잉크색 (v01 도장과 같은 결).
    투명한 곳까지 RGB를 잉크색으로 채워 손실 압축·밉맵에서 가장자리 색이 번지지 않게 한다.
    (닳은 틈 구멍은 흰 테두리 셰이더가 안쪽에 점을 찍어 지저분해 보여 넣지 않는다.)"""
    flat = Image.new("RGBA", (N, N), color)
    flat.putalpha(img.getchannel("A"))
    return flat


def karaoke_100():
    """노래방 100점 도장: 붉은 원 테두리 + 100 + 아래 음표."""
    img, d = canvas()
    d.ellipse(p(24, 24, 232, 232), outline="#FFFFFF", width=14 * S)
    font = ImageFont.truetype(FONT, 104 * S)
    d.text((128 * S, 112 * S), "100", font=font, fill="#FFFFFF", anchor="mm")
    d.ellipse(p(108, 180, 132, 200), fill="#FFFFFF")          # 음표 머리
    d.rectangle(p(126, 150, 133, 192), fill="#FFFFFF")        # 기둥
    d.polygon(p(133, 150, 152, 162, 152, 172, 133, 162), fill="#FFFFFF")  # 꼬리
    return finish(_ink_texture(img, "#C7323F", 100), "karaoke_100.webp", flat=True)


def red_six():
    """친치로 붉은 6 도장: 둥근 주사위 면 테두리 + 붉은 눈 6개."""
    img, d = canvas()
    d.rounded_rectangle(p(40, 40, 216, 216), radius=34 * S, outline="#FFFFFF", width=14 * S)
    for x in (92, 164):
        for y in (88, 128, 168):
            d.ellipse(p(x - 17, y - 17, x + 17, y + 17), fill="#FFFFFF")
    return finish(_ink_texture(img, "#C7323F", 6), "red_six.webp", flat=True)


def bullseye():
    """불스아이 과녁 도장: 동심원 3겹 + 가운데 점."""
    img, d = canvas()
    for r, w in ((104, 14), (70, 14)):
        d.ellipse(p(128 - r, 128 - r, 128 + r, 128 + r), outline="#FFFFFF", width=w * S)
    d.ellipse(p(128 - 34, 128 - 34, 128 + 34, 128 + 34), fill="#FFFFFF")
    return finish(_ink_texture(img, "#D2453A", 50), "bullseye.webp", flat=True)


SPRITES = [
    ("REVOLVER", casing), ("DICE_ICECREAM", icecream_stick), ("DICE_OMIKUJI", omikuji),
    ("DICE_SCRATCH", scratch_ticket), ("DICE_SODA", soda_can), ("DICE_FUKUBIKI", rainbow_ball),
    ("DICE_CAPSULE", capsule_shell), ("DICE_CROC", croc_tooth), ("DICE_PIRATE", pirate_sword),
    ("DICE_KARAOKE", karaoke_100), ("CHINCHIRO", red_six), ("DICE_DARTS", bullseye),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    files = []
    for tool, fn in SPRITES:
        path = fn()
        data = open(path, "rb").read()
        files.append({"tool": tool, "path": os.path.basename(path), "bytes": len(data),
                      "sha256": hashlib.sha256(data).hexdigest(), "size": [256, 256]})
    script = open(os.path.abspath(__file__), "rb").read()
    manifest = {
        "handoff": "HANDOFF-094 RollSuccess v02",
        "tool": "PIL vector drawing (art_source/roll_success_v02/draw_trophies.py)",
        "source_sha256": hashlib.sha256(script).hexdigest(),
        "style": "Trickcal cel: bold brown outline #3B2A1E, base + shadow band + highlight; ink stamps flat (v01 style)",
        "encoding": "WebP lossy q85, 256x256 RGBA (4x supersampled, Lanczos)",
        "total_bytes": sum(f["bytes"] for f in files),
        "budget_bytes": 250 * 1024,
        "tris": 0,
        "files": files,
    }
    with open(os.path.join(OUT, "art.source.json"), "w", encoding="utf-8") as fh:
        json.dump(manifest, fh, ensure_ascii=False, indent=2)
        fh.write("\n")
    print("total", manifest["total_bytes"], "bytes")


if __name__ == "__main__":
    main()
