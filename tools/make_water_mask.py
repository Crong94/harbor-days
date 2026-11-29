"""낚시터 배경의 물 마스크를 만든다 (그림이 아니라 셰이더가 쓰는 자료).

물결 셰이더(scripts/ui/sea_water.gdshader)는 이 마스크가 흰 곳만 움직인다.
11-29 사용자: 색으로 물을 고르니 테트라포드 남색 외곽선과 바닥까지 같이 움직였다.
그래서 맑은 아침 그림에서 바다만 정확히 골라 낚시터마다 한 장 만든다.
같은 낚시터의 시각, 날씨 그림은 구도가 같으니(어긋남 0px 확인) 이 한 장을 같이 쓴다.

- 수평선(HORIZON) 위 하늘은 뺀다
- 물 후보: 파랑이 빨강보다 훨씬 진하고 밝은 픽셀 (외곽선 남색은 어두워서 빠진다)
- 바다 가운데에서 이어진 덩어리만 (섬, 등대 바위 밑 바다는 이어지면 들어간다)
- 흰 물결 줄 같은 구멍은 메운다
- 경계에서 안쪽으로 줄이고 부드럽게 흐려서 바위 가장자리는 건드리지 않는다

쓰기: python tools/make_water_mask.py assets/art/bg_fishing_morning_v.png assets/art/water_mask/breakwater.png
"""
import sys

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

SCALE = 0.5  # 마스크 해상도 (셰이더가 늘려 쓴다)
ERODE = 5  # 경계에서 안쪽으로 줄이는 픽셀 (마스크 해상도 기준)
BLUR = 3.0

HORIZON = 0.345  # 이보다 위(하늘)는 물이 아니다. 낚시터마다 다르면 세 번째 인자로

src, out = sys.argv[1], sys.argv[2]
horizon = float(sys.argv[3]) if len(sys.argv) > 3 else HORIZON
img = Image.open(src).convert("RGB")
w, h = int(img.width * SCALE), int(img.height * SCALE)
a = np.asarray(img.resize((w, h), Image.LANCZOS)).astype(float) / 255.0
r, g, b = a[..., 0], a[..., 1], a[..., 2]
cand = (b - r > 0.3) & (b > 0.55) & (g > 0.35)
cand[: int(h * horizon) + 2] = False
lab, _ = ndimage.label(cand)
seed = lab[int(h * 0.5), int(w * 0.5)]
assert seed != 0, "바다 가운데가 물 후보가 아니다"
water = lab == seed
water = ndimage.binary_fill_holes(ndimage.binary_closing(water, iterations=4))
water = ndimage.binary_erosion(water, iterations=ERODE)
m = Image.fromarray((water * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(BLUR))
m.save(out)
print(out, m.size, "물 비율 %.2f" % water.mean())
