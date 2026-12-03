"""세 표정 초상 시트(초록 바탕 3:1)를 표정별 투명 PNG로 자른다.

쓰는 법: python tools/slice_portrait.py <시트.png> <id>
결과: assets/art/portrait/<id>_normal.png, <id>_smile.png, <id>_sad.png (높이 560px)
- 초록(#00FF00) 바탕을 지우고 가장자리 초록 번짐을 누른다
- 알파 세로 합이 가장 작은 열(1/3, 2/3 둘레)에서 자른다
"""
import sys

import numpy as np
from PIL import Image

H = 560
FACES = ["normal", "smile", "sad"]


def key_green(im: Image.Image) -> np.ndarray:
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    other = np.maximum(r, b)
    # 초록이 다른 색보다 얼마나 센지로 투명도를 정한다 (경계는 부드럽게)
    excess = g - other
    alpha = np.clip(1.0 - (excess - 40.0) / 60.0, 0.0, 1.0)
    alpha[(g > 200) & (r < 90) & (b < 90)] = 0.0
    # 번짐 누르기: 초록이 남은 픽셀은 g를 r, b 쪽으로 내린다
    g2 = np.where(excess > 0, other + np.minimum(excess, 8.0), g)
    out = np.dstack([r, g2, b, alpha * 255.0])
    return np.clip(out, 0, 255).astype(np.uint8)


def cut_columns(alpha: np.ndarray) -> list:
    w = alpha.shape[1]
    col = alpha.sum(axis=0)
    cuts = []
    for k in (1, 2):
        c = int(w * k / 3)
        lo, hi = c - w // 10, c + w // 10
        cuts.append(lo + int(np.argmin(col[lo:hi])))
    return [0] + cuts + [w]


def main() -> None:
    src, pid = sys.argv[1], sys.argv[2]
    rgba = key_green(Image.open(src))
    xs = cut_columns(rgba[..., 3].astype(np.float32))
    for i, face in enumerate(FACES):
        part = Image.fromarray(rgba[:, xs[i]:xs[i + 1]])
        box = part.getchannel("A").point(lambda v: 255 if v > 16 else 0).getbbox()
        part = part.crop(box)
        scale = H / part.height
        part = part.resize((max(1, round(part.width * scale)), H), Image.LANCZOS)
        out = f"assets/art/portrait/{pid}_{face}.png"
        part.save(out)
        print(out, part.size)


if __name__ == "__main__":
    main()
