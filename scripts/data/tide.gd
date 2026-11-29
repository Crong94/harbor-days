class_name Tide
extends RefCounted
## 물때에 따른 입질 (2026-11-19). 사용자의 낚시 계획 앱 "끌어올려"(FishingPlan 레포 core/plan/Skeleton.kt)의 규칙을 옮겼다.
## - 정조(만조, 간조 앞뒤 30분): 물이 멈춰서 입질이 뜸하다
## - 집중: 물이 움직이고 해뜰녘(일출 60분 전 ~ 90분 뒤)이나 해질녘(일몰 90분 전 ~ 60분 뒤)이 겹치는 때
## - 물살: 밀물과 썰물 한가운데 앞뒤 60분도 집중. 물이 가장 세게 흐른다 (2026-11-25: 낮에도 좋은 때가 날마다 다르게)
## - 보조: 그 밖에 물이 움직이는 때
## 간조 시각은 Spots.low_tides(검은여 갯바위와 같은 물때), 만조는 간조 사이 가운데. 해 시각은 봄 남해 기준으로 고정한다.
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

const SLACK := 30
const FLOW := 60
const SUNRISE := 6 * 60 + 20
const SUNSET := 18 * 60 + 40
const DAWN_BEFORE := 60
const DAWN_AFTER := 90
const DUSK_BEFORE := 90
const DUSK_AFTER := 60
## 입질 배율
const BITE := {"rest": 0.75, "peak": 1.25, "support": 1.0}


## 그날 물이 멈추는 때(간조와 만조) [분...]. 하루 앞뒤로 조금 넘친 것도 넣는다
static func extremes(day: int) -> Array:
	var out := []
	for d in [day - 1, day, day + 1]:
		for low in Spots.low_tides(d):
			var t: int = int(low) + (d - day) * 24 * 60
			out.append(t)
			out.append(t + Spots.TIDE_CYCLE / 2)
	out.sort()
	return out


## 그 시각의 물 상태: "rest"(정조), "peak"(집중), "support"(보조)
static func phase(day: int, minutes: int) -> String:
	for e in extremes(day):
		if absi(int(e) - minutes) < SLACK:
			return "rest"
	var dawn := minutes >= SUNRISE - DAWN_BEFORE and minutes < SUNRISE + DAWN_AFTER
	if minutes >= 9 * 60 and minutes < 17 * 60 and flowing(day, minutes):
		return "peak"
	var dusk := minutes >= SUNSET - DUSK_BEFORE and minutes < SUNSET + DUSK_AFTER
	return "peak" if dawn or dusk else "support"


## 밀물이나 썰물 한가운데인지 (앞 만조·간조와 다음 것의 중간)
static func flowing(day: int, minutes: int) -> bool:
	var ex := extremes(day)
	for i in ex.size() - 1:
		# 하루 앞뒤 값이 겹쳐 들어오므로 붙은 것은 건너뛴다
		if int(ex[i + 1]) - int(ex[i]) > FLOW * 2 and absi((int(ex[i]) + int(ex[i + 1])) / 2 - minutes) < FLOW:
			return true
	return false


## 오늘 낮 낚시(DAY_SESSION분)를 시작하기 가장 좋은 시각. 같으면 늦은 쪽 (아침에만 몰리지 않게)
static func best_start(day: int) -> int:
	var best := 6 * 60
	var top := 0.0
	for at in range(6 * 60, 17 * 60 - DayFlow.DAY_SESSION + 1, 30):
		var sum := 0.0
		for m in range(at, at + DayFlow.DAY_SESSION, 10):
			sum += bite(day, m)
		if sum >= top - 0.01:
			best = at
			top = maxf(top, sum)
	return best


static func bite(day: int, minutes: int) -> float:
	return float(BITE[phase(day, minutes)])


## from~to 사이 집중 시간 [[시작, 끝]...] (10분 단위로 훑는다)
static func peak_times(day: int, from: int, to: int) -> Array:
	var out := []
	var start := -1
	var m := from
	while m <= to:
		var p := m < to and phase(day, m) == "peak"
		if p and start < 0:
			start = m
		elif not p and start >= 0:
			out.append([start, m])
			start = -1
		m += 10
	return out


## 낚시 시간대 안의 집중 시간 (조황 앱을 만든 뒤 하루 서랍에 보인다)
static func fishing_peaks(day: int) -> Array:
	var out := []
	for s in DayFlow.FISHING_SLOTS:
		out.append_array(peak_times(day, int(s[2]), int(s[3])))
	return out


## 그날 0~24시 안의 간조와 만조 시각 {"low": [분...], "high": [분...]}
static func today_times(day: int) -> Dictionary:
	var low := []
	var high := []
	for d in [day - 1, day]:
		for t in Spots.low_tides(d):
			var lt: int = int(t) + (d - day) * 24 * 60
			var ht: int = lt + Spots.TIDE_CYCLE / 2
			if lt >= 0 and lt < 24 * 60 and not lt in low:
				low.append(lt)
			if ht >= 0 and ht < 24 * 60 and not ht in high:
				high.append(ht)
	low.sort()
	high.sort()
	return {"low": low, "high": high}


## "간조 03:00, 15:25 · 만조 09:12, 21:37"
static func times_text(day: int) -> String:
	var t := today_times(day)
	var f := func(a: Array) -> String: return ", ".join(PackedStringArray(a.map(func(m): return "%02d:%02d" % [int(m) / 60, int(m) % 60])))
	return "간조 %s · 만조 %s" % [f.call(t.low), f.call(t.high)]
