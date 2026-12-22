class_name Spots
extends RefCounted
## 낚시터 (2026-11-18). 북쪽 방파제와 검은여 갯바위.
##
## 검은여 갯바위 (기획서: 물때를 알아야 들어가는 중급 낚시터, 만수 개인 퀘스트 〈검은여 가는 길〉의 보상 "물때 읽기, 갯바위 출입"):
## - 방파제에서 감성돔을 한 번 잡으면(flags caught_gamseongdom) 만수가 데려가 준다(Story mansu_rocks → flags learned_tide)
## - 물이 빠질 때만 들어간다. 간조는 하루 두 번(TIDE_CYCLE 간격)이고 날마다 TIDE_SHIFT분씩 늦어진다.
##   간조 앞뒤 LOW_SPAN분 동안 열린다. 그 안에서도 낚시 시간대(DayFlow.FISHING_SLOTS)여야 한다
## - 바위 고기(우럭, 쏨뱅이, 노래미)와 감성돔이 잘 나오고 조금 더 크다. 방파제 단골(망상어, 학공치)은 드물다
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

const SPOTS := {
	"breakwater": {
		"name": "북쪽 방파제",
		# 갯바위 고기는 방파제에 거의 없다 (0은 안 나옴)
		"fish": {"bengedom": 0.35, "chamdom": 0.12, "doldom": 0.0, "bulgbari": 0.0, "busiri": 0.0}, "size_bonus": 0.0,
		"intro": "북쪽 방파제. 빨간 등대 아래 늘 앉던 자리.",
		"bg_prefix": "bg_fishing_",
	},
	"rocks": {
		"name": "검은여 갯바위", "size_bonus": 0.15,
		"fish": {"ureok": 2.6, "ssombaengi": 1.8, "noraemi": 1.5, "gamseongdom": 4.0, "bolak": 0.8, "mangsang": 0.35, "hakgongchi": 0.3, "nongeo": 1.6,
			"bengedom": 1.8, "chamdom": 1.4, "doldom": 1.6, "bulgbari": 1.3, "busiri": 1.2,
			"dodari": 0.1, "gwangeo": 0.2, "borimyeol": 0.0, "jeongaengi": 0.6, "godeungeo": 0.6},
		"intro": "검은여 갯바위. 물이 빠진 틈에 드러난 검은 바위 끝.",
		"bg_prefix": "bg_fishing_rocks_", # 그림 요청 중 (밤, 새벽, 아침, 저녁 _v). 없으면 방파제 그림
		# 해: 산 없이 탁 트인 수평선(그림 세로 0.344)의 해돋이 빛 자리(가로 0.515)에서 떠오른다. 그림이 있을 때만
		"sun_low": Vector2(0.515, 0.36), "sun_clip": 0.344,
	},
}

## 첫날 첫 간조 시각 (분). 간조 사이 간격, 날마다 늦어지는 분, 간조 앞뒤로 열리는 분
const FIRST_LOW := 3 * 60
const TIDE_CYCLE := 745 # 12시간 25분
const TIDE_SHIFT := 50
const LOW_SPAN := 90


static func get_spot(id: String) -> Dictionary:
	return SPOTS.get(id, SPOTS.breakwater)


## 시각별 배경 그림표 (SeaBackdrop.FISHING_SCHEDULE의 이름 앞부분만 바꾼다). 그 낚시터 그림이 하나라도 없으면 방파제 그림표
static func schedule(spot: String, base: Array) -> Array:
	var prefix: String = get_spot(spot).get("bg_prefix", "bg_fishing_")
	if prefix == "bg_fishing_":
		return base
	var out := []
	for e in base:
		var id: String = String(e[1]).replace("bg_fishing_", prefix)
		if not ArtSlot.has_art(id):
			return base
		out.append([e[0], id])
	return out


## 날씨 배경 (11-29 사용자: 지금 배경을 바탕으로 바위, 산, 건물은 그대로 두고 구름과 가시거리만 날씨에 맞게).
## 그림 이름 끝에 _<날씨>가 붙은 그림(예: bg_fishing_morning_v_cloudy)이 있으면 그것으로 바꾼다. 맑음은 원래 그림.
## 시각 하나씩 따로 본다: 아침 흐림 그림만 있으면 아침만 흐린 그림, 나머지는 원래 그림
static func weather_schedule(sched: Array, weather: String) -> Array:
	if weather.is_empty() or weather == "sunny":
		return sched
	var out := []
	for e in sched:
		var id := "%s_%s" % [e[1], weather]
		out.append([e[0], id if ArtSlot.has_art(id) else e[1]])
	return out


## 물결 세기 (바다 물결 셰이더 strength). 바람 세기(m/s)에 비례: 1m/s 0.9배, 13m/s 2.4배 (12-22 사용자: 파도가 조금 더 있으면)
static func wave_strength(wind: float) -> float:
	return lerpf(0.9, 2.4, clampf((wind - 1.0) / 12.0, 0.0, 1.0))


## 물결 셰이더가 쓰는 물 마스크 (tools/make_water_mask.py로 맑은 아침 그림에서 만든다). 그 낚시터 배경을 쓸 때만
static func water_mask(spot: String, sched: Array) -> String:
	var prefix: String = get_spot(spot).get("bg_prefix", "bg_fishing_")
	var uses_own: bool = prefix == "bg_fishing_" or String(sched[0][1]).begins_with(prefix)
	var id := "water_mask/" + (spot if uses_own else "breakwater")
	return id


## 날씨 배경 그림 종류: 하늘 그림을 쓰고, 맑은데 바람이 센 날만 바람 그림(맑은 하늘에 흰 물결, 물보라).
## 흐리거나 비 오는 날의 센 바람은 그 하늘 그림에 물결 셰이더 세기로 보여 준다
static func sky_art(sky: String, windy: bool) -> String:
	return "windy" if sky == "sunny" and windy else sky


## 해가 보이는 날씨인지 (흐림, 비는 구름에 가려 해를 그리지 않는다)
static func sun_visible(weather: String) -> bool:
	return not weather in ["cloudy", "rain"]


## 해가 떠오르는 자리와 수평선 자르기 [sun_low, sun_clip]. 그 낚시터 그림을 쓰지 않으면(schedule이 방파제 그림표) 방파제 값
static func sun_of(spot: String, base: Array, sched: Array) -> Array:
	var sp := get_spot(spot)
	if sched == base or not sp.has("sun_low"):
		return [SeaBackdrop.SUN_LOW, -1.0]
	return [sp.sun_low, float(sp.sun_clip)]


## 지도 장소 id → 낚시터 id. 낚시터가 아니면 방파제
static func of_location(loc: String) -> String:
	return loc if SPOTS.has(loc) else "breakwater"


## 이 낚시터에서 그 어종이 나오는 배율
static func fish_mult(spot: String, fish_id: String) -> float:
	return float(get_spot(spot).fish.get(fish_id, 1.0))


## 그날 간조 시각들 (0~24시 안, 분)
static func low_tides(day: int) -> Array:
	var first := (FIRST_LOW + (day - 1) * TIDE_SHIFT) % TIDE_CYCLE
	var out := []
	var t := first
	while t < 24 * 60:
		out.append(t)
		t += TIDE_CYCLE
	return out


## 그날 갯바위에 들어갈 수 있는 때 [[시작, 끝]...] (0~24시로 자름)
static func rocks_windows(day: int) -> Array:
	var out := []
	for low in low_tides(day):
		out.append([maxi(0, int(low) - LOW_SPAN), mini(24 * 60, int(low) + LOW_SPAN)])
	return out


## 이 시각에 물이 빠져 있는지. 빠져 있으면 물이 다시 들어오는 시각, 아니면 -1
static func rocks_until(day: int, minutes: int) -> int:
	for w in rocks_windows(day):
		if minutes >= int(w[0]) and minutes < int(w[1]):
			return int(w[1])
	return -1


## 갯바위에서 지금 낚시할 수 있는지 (물이 빠졌고 낚시 시간대)
static func can_fish_rocks(day: int, minutes: int, day_fished := false) -> bool:
	return rocks_until(day, minutes) >= 0 and DayFlow.can_fish(minutes, day_fished)


## 갯바위 낚시가 끝나는 시각 (물이 들어오거나 시간대가 끝나는 것 중 먼저)
static func rocks_end(day: int, minutes: int) -> int:
	var until := rocks_until(day, minutes)
	var slot_end := DayFlow.fishing_end(minutes)
	return mini(until, slot_end) if until >= 0 else slot_end


## 오늘 갯바위 낚시를 할 수 있는 때 (물 빠진 때와 낚시 시간대가 겹치는 곳) [[시작, 끝]...]
static func rocks_fishing_times(day: int) -> Array:
	var out := []
	for w in rocks_windows(day):
		for s in DayFlow.FISHING_SLOTS:
			var a := maxi(int(w[0]), int(s[2]))
			var b := mini(int(w[1]), int(s[3]))
			if b - a >= 20:
				out.append([a, b])
	out.sort_custom(func(x, y): return x[0] < y[0])
	return out


## "오전 06:10~07:40" 꼴로 이어 쓴다. 없으면 빈 문자열
static func times_text(times: Array) -> String:
	var parts := PackedStringArray()
	for t in times:
		parts.append("%s~%s" % [Bus.clock(int(t[0])), Bus.clock(int(t[1]))])
	return ", ".join(parts)
