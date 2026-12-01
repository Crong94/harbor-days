"""텃밭 그림(지도 조각을 ChatGPT로 고친 것)을 이랑 네 줄로 잘라 지도 위에 덮을 조각을 만든다.

입력: docs/ref/텃밭그림/garden_<작물>_<growing|ready>.png
      지도 map_village.png의 (885,335)부터 320x320을 1024로 키워 보낸 그림을 고친 결과다 (크기는 달라도 된다)
출력: assets/art/garden/<작물>_<growing|ready>_<0~3>.png (투명 PNG, 모두 같은 크기)
      0번이 뒤쪽(위) 이랑, 3번이 앞쪽(아래) 이랑. 게임은 0번부터 차례로 그린다.
      조각이 놓일 지도 위 자리는 맨 끝에 출력하는 PLOT_RECT (scripts/data/crop_db.gd에 적는다)

12-02 세로 지도: 텃밭 그림은 가로 지도에서 받은 그대로 두고, 텃밭 네 모서리를 세로 지도의 텃밭 네 모서리(MAP_QUAD)로
      원근 변환해 덮는다. 세로 지도 텃밭 전용 그림을 새로 받으면 그 그림 기준으로 모서리만 다시 잰다.

사용법: python tools/make_garden_rows.py [텃밭그림 폴더]
"""
import sys
import glob
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SRC = "docs/ref/텃밭그림"
OUT = "assets/art/garden"
PATCH_ORIGIN = (885, 335)  # 지도 픽셀
PATCH = 320
REF = 1024  # 보낸 그림 크기 (아래 좌표의 기준)

# 텃밭 네 모서리 (보낸 1024 그림 기준). 위쪽 변을 따라 이랑이 놓이고, 왼쪽 변을 따라 네 줄이 쌓인다
TOP_LEFT = (495, 392)
TOP_RIGHT = (722, 455)
BOTTOM_LEFT = (300, 548)
BOTTOM_RIGHT = (610, 628)
ROWS = 4
# 세로 지도(map_village.png, 1024x1536) 위 텃밭 흙판 네 모서리 (TOP_LEFT, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_RIGHT 순)
MAP_QUAD = ((761, 775), (850, 791), (701, 856), (827, 876))
LIFT_BACK = 70  # 맨 뒤 이랑은 키 큰 작물이 텃밭 위로 솟아도 보이게 위로 넉넉히
LIFT = 20  # 나머지 이랑은 앞 이랑을 조금만 덮게


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def row_mask(k):
    t0, t1 = k / ROWS, (k + 1) / ROWS
    quad = [lerp(TOP_LEFT, BOTTOM_LEFT, t0), lerp(TOP_RIGHT, BOTTOM_RIGHT, t0),
            lerp(TOP_RIGHT, BOTTOM_RIGHT, t1), lerp(TOP_LEFT, BOTTOM_LEFT, t1)]
    lift = LIFT_BACK if k == 0 else LIFT
    m = Image.new("L", (REF, REF), 0)
    d = ImageDraw.Draw(m)
    for dy in range(0, lift + 1, 2):
        d.polygon([(x, y - dy) for x, y in quad], fill=255)
    return m


def perspective_coeffs(out_pts, in_pts):
    """PIL PERSPECTIVE 계수: 출력 좌표(out_pts)를 입력 좌표(in_pts)로 보내는 변환"""
    import numpy as np
    a, b = [], []
    for (x, y), (u, v) in zip(out_pts, in_pts):
        a.append([x, y, 1, 0, 0, 0, -u * x, -u * y])
        a.append([0, 0, 0, x, y, 1, -v * x, -v * y])
        b += [u, v]
    return np.linalg.solve(np.array(a, float), np.array(b, float)).tolist()


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else SRC
    os.makedirs(OUT, exist_ok=True)
    masks = [row_mask(k) for k in range(ROWS)]
    # 지도 위 넉넉한 틀 (맨 뒤 이랑이 위로 솟는 자리까지)
    xs = [p[0] for p in MAP_QUAD]
    ys = [p[1] for p in MAP_QUAD]
    fx0, fy0 = min(xs) - 10, min(ys) - 40
    fx1, fy1 = max(xs) + 10, max(ys) + 10
    fw, fh = fx1 - fx0, fy1 - fy0
    out_q = [(x - fx0, y - fy0) for x, y in MAP_QUAD]
    in_q = [TOP_LEFT, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_RIGHT]
    coeffs = perspective_coeffs(out_q, in_q)
    warp = lambda im: im.transform((fw, fh), Image.PERSPECTIVE, coeffs, Image.BICUBIC)
    wmasks = [warp(m).filter(ImageFilter.GaussianBlur(0.5)) for m in masks]
    union = wmasks[0]
    for m in wmasks[1:]:
        union = ImageChops.lighter(union, m)
    bx0, by0, bx1, by1 = union.point(lambda v: 255 if v > 8 else 0).getbbox()
    bx0, by0 = max(0, bx0 - 1), max(0, by0 - 1)
    bx1, by1 = min(fw, bx1 + 1), min(fh, by1 + 1)
    files = sorted(glob.glob(os.path.join(src, "garden_*_*.png")))
    for f in files:
        name = os.path.splitext(os.path.basename(f))[0][len("garden_"):]
        img = warp(Image.open(f).convert("RGB").resize((REF, REF), Image.LANCZOS))
        for k, m in enumerate(wmasks):
            piece = img.copy()
            piece.putalpha(m)
            piece.crop((bx0, by0, bx1, by1)).save(os.path.join(OUT, f"{name}_{k}.png"), optimize=True)
        print(name)
    print("PLOT_RECT := Rect2(%d, %d, %d, %d)" % (fx0 + bx0, fy0 + by0, bx1 - bx0, by1 - by0))


if __name__ == "__main__":
    main()
