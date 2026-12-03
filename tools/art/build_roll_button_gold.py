"""HUD-02 (HANDOFF-059): [굴리기] 버튼을 골드·크림 입체 버튼으로.

원본 그림(roll_button_v01/roll_button_states.png)의 초록 버튼 면만 금색(#FFDC60 → #F0AE26)으로 옮기고,
크림 테두리·갈색 외곽선·붓질 질감은 그대로 둔다. 같은 배치(2칸 시트)라 roll_button_skin.gd가 그대로 자른다.
실행: python3 tools/art/build_roll_button_gold.py
"""
import colorsys
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "assets/ui/trickcal/roll_button_v01/roll_button_states.png")
OUT = os.path.join(ROOT, "assets/ui/trickcal/roll_button_gold/roll_button_states.png")

TOP = (0xFF, 0xDC, 0x60)
BOTTOM = (0xF0, 0xAE, 0x26)


def main() -> None:
    image = Image.open(SRC).convert("RGBA")
    width, height = image.size
    pixels = image.load()
    for y in range(height):
        t = y / (height - 1)
        base = tuple(TOP[i] + (BOTTOM[i] - TOP[i]) * t for i in range(3))
        base_h, _base_l, base_s = colorsys.rgb_to_hls(*(c / 255.0 for c in base))
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            h, l, s = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
            # 초록 면(색상 60°~170°, 채도 있음)만 바꾼다. 크림 테두리(노랑 계열·낮은 채도)와 외곽선은 둔다.
            if not (60.0 / 360.0 <= h <= 170.0 / 360.0 and s > 0.25):
                continue
            # 원래 밝기(그늘·하이라이트)를 살리되 금색 쪽으로 밝게 끌어올린다
            light = min(1.0, 0.30 + l * 0.95)
            nr, ng, nb = colorsys.hls_to_rgb(base_h, light, min(1.0, base_s * 0.95 + s * 0.05))
            pixels[x, y] = (round(nr * 255), round(ng * 255), round(nb * 255), a)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    image.save(OUT, optimize=True)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
