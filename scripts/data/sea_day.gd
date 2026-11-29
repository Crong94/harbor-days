class_name SeaDay
extends RefCounted
## 〈오늘의 바다〉 카드: 날마다 바뀌는 물때와 날씨.
## 같은 날짜는 언제나 같은 결과가 나온다 (날짜로 정한 난수).
##
## 물때: 남해 기준 15일 주기. 사리(물이 많이 움직이는 때) 무렵 입질이 좋고 조금, 무시 무렵은 느리다.
## 날씨: 하늘(맑음, 흐림, 비)과 바람 세기(m/s)를 따로 정한다 (11-29 사용자: 비가 많이 와도 바람이 약한 날,
##   비는 조금인데 태풍급 바람인 날이 있다). 바람이 WINDY_AT 이상이면 "바람 부는 날"(windy)이라
##   어종의 바람 습성(FishDB weather.windy)이 하늘 습성과 함께 붙는다. 어종마다 좋아하는 날씨가 다르다

const TIDES := ["1물", "2물", "3물", "4물", "5물", "6물", "7물", "8물", "9물", "10물", "11물", "12물", "13물", "조금", "무시"]
## 물때별 입질 속도 배율 (클수록 빨리 문다)
const TIDE_BITE := [0.9, 0.95, 1.0, 1.1, 1.2, 1.3, 1.35, 1.3, 1.2, 1.1, 1.0, 0.95, 0.9, 0.8, 0.85]

const WEATHER := {
	"sunny": {"name": "맑음", "icon": "☀", "bite": 1.0},
	"cloudy": {"name": "흐림", "icon": "☁", "bite": 1.1},
	"rain": {"name": "비", "icon": "☂", "bite": 1.15},
	"windy": {"name": "바람", "icon": "≋", "bite": 0.95},
}
## 하늘 (예전 표에서 바람 칸은 맑음으로. 같은 날은 예전과 같은 하늘이 나온다)
const WEATHER_ORDER := ["sunny", "sunny", "cloudy", "cloudy", "rain", "sunny"]
## 바람 세기 (m/s). 하늘과 따로 날짜로 정한다: [확률 누적, 최소, 최대]
## 약한 바람 40%, 보통 35%, 강풍 20%, 태풍급 5%
const WIND_ODDS := [[0.40, 1, 3], [0.75, 4, 7], [0.95, 8, 12], [1.0, 13, 18]]
const WINDY_AT := 9 # 이 이상이면 바람 부는 날 (어종 바람 습성, 바람 배경 그림)
const STORM_AT := 14 # 이 이상이면 태풍급


## 첫날은 이야기에 맞춰 맑은 7물(사리 무렵)로 고정한다
static func of(day: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("오늘의바다-%d" % day)
	var tide_i := (day + 5) % TIDES.size() # 1일차 = 7물
	var w: String = "sunny" if day <= 1 else WEATHER_ORDER[rng.randi() % WEATHER_ORDER.size()]
	var wd := 2 if day <= 1 else wind(day)
	var windy := wd >= WINDY_AT
	return {
		"day": day,
		"school": school(day),
		"tide": TIDES[tide_i],
		"tide_bite": TIDE_BITE[tide_i],
		"tide_good": TIDE_BITE[tide_i] >= 1.2,
		"weather": w,
		"weather_name": WEATHER[w].name + ((" · " + wind_name(wd)) if windy else ""),
		"weather_icon": WEATHER[w].icon,
		"bite": TIDE_BITE[tide_i] * WEATHER[w].bite * (WEATHER.windy.bite if windy else 1.0),
		"wind": wd,
		"windy": windy,
	}


## 그날 바람 세기 (m/s, 정수). 하늘 난수와 따로 정한다
static func wind(day: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("바람-%d" % day)
	var r := rng.randf()
	for o in WIND_ODDS:
		if r < float(o[0]):
			return rng.randi_range(int(o[1]), int(o[2]))
	return 3


## 마을 지도에 씌우는 날씨 빛 (11-29 사용자: 지도와 날씨 연계). 흐리면 잿빛, 비 오면 더 어둡고 푸르게
static func map_tint(info: Dictionary) -> Color:
	match str(info.get("weather", "sunny")):
		"cloudy":
			return Color(0.86, 0.88, 0.93)
		"rain":
			return Color(0.70, 0.75, 0.86)
	return Color.WHITE


## 바람 세기 이름
static func wind_name(wd: int) -> String:
	if wd >= STORM_AT:
		return "태풍급 바람"
	if wd >= WINDY_AT:
		return "강풍"
	if wd >= 4:
		return "바람"
	return "약한 바람"


## 오늘 떼로 들어온 어종 (없으면 ""). 나흘에 하루쯤, 그 달에 나오는 고기 가운데 하나가 SCHOOL_MULT배 잘 문다
const SCHOOL_MULT := 2.5
const SCHOOL_CHANCE := 0.28


static func school(day: int) -> String:
	if day < 3:
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("고기떼-%d" % day)
	if rng.randf() >= SCHOOL_CHANCE:
		return ""
	var month := int(Calendar.date(day).month)
	var pool := FishDB.FISH.keys().filter(func(id): return FishDB.FISH[id].rarity != "legend" and not FishDB.is_bycatch(id) and FishDB.season_mult(id, month) >= 0.5 and Spots.fish_mult("breakwater", id) >= 0.5 and not FishDB.is_closed(id, month))
	return pool[rng.randi() % pool.size()] if not pool.is_empty() else ""


## 이 날씨, 이 밝기에 잘 무는 어종 (가중치 큰 순서로 n개)
static func best_fish(info: Dictionary, brightness: float, n := 2, spot := "breakwater") -> Array:
	var month := int(Calendar.date(int(info.get("day", 1))).month)
	var scored: Array = []
	for id in FishDB.FISH:
		if FishDB.is_closed(id, month) or FishDB.FISH[id].rarity == "legend":
			continue
		var base: float = FishDB.FISH[id].weight
		var w := FishDB.weight_of(id, {"brightness": brightness, "depth": 0.5, "spot": spot, "weather": info.weather, "windy": info.get("windy", false), "school": info.get("school", ""), "month": month}) / base
		scored.append([w, id])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	var out: Array = []
	for i in mini(n, scored.size()):
		out.append(scored[i][1])
	return out


## 카드 한 줄 요약. 예: "7물 · 맑음 · 물때 좋음"
static func summary(info: Dictionary) -> String:
	return "%s · %s%s" % [info.tide, info.weather_name, " · 물때 좋음" if info.tide_good else ""]
