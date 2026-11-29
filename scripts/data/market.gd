class_name Market
extends RefCounted
## 물빛 수산시장 규칙. 잡은 생선을 오용팔 경매사에게 넘긴다.
## - 여는 시간: 새벽 5시 ~ 오후 5시 (저녁 장사 전에 팔고 남길 걸 고른다)
## - 값: 생선 값(FishDB.value_of)의 RATE배 × 오늘 시세(daily). 흔한 고기는 식당에서 굽는 게 낫고,
##   보통 손님에게 내기엔 비싼 고기(감성돔 같은)는 시장에 파는 게 낫다
## - 오늘 시세 (11-26 사용자: 경매장 값이 매일 달랐으면, 다만 고기 가치는 유지): 어종마다 날짜로 정한 난수.
##   어제 시세를 절반쯤 이어받아 하루아침에 뒤집히지 않고, ±DAILY_SWING 안에서만 움직인다(평균 1.0).
##   그날 떼로 들어온 고기(SeaDay.school)는 물량이 많아 싸지고, 비바람 치는 날은 배가 덜 나가 조금 오른다

const OPEN := 5 * 60
const CLOSE := 17 * 60
const RATE := 0.4 # 식당 접시 값에서 재료비를 뺀 것보다 조금 적게 (흔한 고기는 식당이 낫다)
const DAILY_SWING := 0.18 # 오늘 시세가 움직이는 폭 (1.0 ± 이만큼)
const SCHOOL_DROP := 0.82 # 떼로 들어온 날
const ROUGH_RISE := 1.08 # 비, 바람 부는 날


static func is_open(minutes: int) -> bool:
	var m := minutes % (24 * 60)
	return m >= OPEN and m < CLOSE


## 시장에 넘길 때 받는 돈. day가 0이면 시세를 빼고 기본값
static func price(fish_id: String, size_cm: float, day := 0) -> int:
	return int(roundf(FishDB.value_of(fish_id, size_cm) * RATE * daily(fish_id, day) / 100.0) * 100.0)


## 그날 그 어종 시세 배율 (0.7~1.3 안쪽). day 0 이하는 1.0
static func daily(fish_id: String, day: int) -> float:
	if day <= 0:
		return 1.0
	var n := 0.62 * _noise(fish_id, day) + 0.38 * _noise(fish_id, day - 1)
	var m := 1.0 + n * DAILY_SWING
	if SeaDay.school(day) == fish_id:
		m *= SCHOOL_DROP
	var sd := SeaDay.of(day)
	if sd.weather == "rain" or sd.get("windy", false):
		m *= ROUGH_RISE
	return clampf(m, 0.7, 1.3)


## 어제보다 오늘 시세가 얼마나 바뀌었는지 (+0.1이면 10% 올랐다)
static func change(fish_id: String, day: int) -> float:
	if day <= 1:
		return 0.0
	return daily(fish_id, day) / daily(fish_id, day - 1) - 1.0


## 시세 한 줄 (▲ 12%, ▼ 5%, 보합)
static func change_text(fish_id: String, day: int) -> String:
	var c := change(fish_id, day)
	if absf(c) < 0.03:
		return "보합"
	return ("▲ %d%%" if c > 0.0 else "▼ %d%%") % int(round(absf(c) * 100.0))


static func _noise(fish_id: String, day: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("시세-%s-%d" % [fish_id, day])
	return rng.randf_range(-1.0, 1.0)


## 오늘 가장 값이 오른 어종 (오용팔 인사말)
static func hot_fish(day: int) -> String:
	var best := ""
	var best_m := 1.08
	for id in FishDB.FISH:
		if FishDB.is_bycatch(id):
			continue
		var m := daily(id, day)
		if m > best_m:
			best_m = m
			best = id
	return best


## 식당에서 굽기보다 시장에 파는 게 나은 생선인지 (목록에 "시장이 나아요" 표시)
static func better_here(fish_id: String, size_cm: float) -> bool:
	return DayFlow.too_pricey(fish_id, size_cm)
