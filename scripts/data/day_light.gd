class_name DayLight
extends RefCounted
## 시각에 따라 지도에 덧입히는 빛 (12-03 사용자: 지도에서 시간이 고정된 것 같다).
## 그림을 새로 그리지 않고 색만 곱한다. 날씨 색(SeaDay.map_tint)과 곱해서 쓴다.
## 밤 지도 그림을 따로 받으면 그때 밤은 그림으로 바꾼다.
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

## [분, 색] 사이를 부드럽게 잇는다. 하루를 한 바퀴 돈다
const KEYS := [
	[0, Color(0.34, 0.40, 0.68)],
	[4 * 60 + 30, Color(0.36, 0.42, 0.70)],
	[6 * 60, Color(0.90, 0.78, 0.84)], # 해 뜰 녘 분홍
	[8 * 60, Color.WHITE],
	[16 * 60 + 30, Color.WHITE],
	[18 * 60, Color(1.0, 0.80, 0.60)], # 노을 금빛
	[19 * 60 + 30, Color(0.66, 0.56, 0.78)], # 해 진 뒤 보랏빛
	[21 * 60, Color(0.36, 0.42, 0.70)], # 밤
	[24 * 60, Color(0.34, 0.40, 0.68)],
]


static func tint(minutes: float) -> Color:
	var m := fposmod(minutes, 24.0 * 60.0)
	for i in range(1, KEYS.size()):
		var a: Array = KEYS[i - 1]
		var b: Array = KEYS[i]
		if m <= float(b[0]):
			var t := (m - float(a[0])) / maxf(1.0, float(b[0]) - float(a[0]))
			return (a[1] as Color).lerp(b[1], smoothstep(0.0, 1.0, t))
	return KEYS[KEYS.size() - 1][1]
