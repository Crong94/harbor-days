class_name Freshness
extends RefCounted
## 생선 상태 (2026-12-08 사용자: "물고기 상태를 활어, 숙성, 선어 등등으로 나누고
##   특별손님은 오늘 잡은 것만을 원하는 게 아니라 특정 상태 이상의 고기를 원하도록, 수조에는 활어만").
##
## 활어: 살아 있는 고기. 수조에 든 것, 그리고 오늘 잡아 아직 물칸에 살아 있는 것 (수조에서 오늘 꺼낸 것도)
## 선어: 밤을 넘겨 얼음에 재운 고기. 오늘 밤을 넘기면 상한다
## 숙성: 냉장고 덕분에 하루 더 버틴 고기 (GameState.end_day의 chilled). 오늘 밤을 넘기면 상한다
## 좋은 순서는 활어 > 선어 > 숙성. 특별 손님은 "활어로", "선어 이상"처럼 바란다 (SpecialGuest.TRAITS)
## 수조에는 활어만 넣는다 (GameState.tank_put). 회처럼 날로 내는 요리는 활어여야 한다 (Menu.fits)

const AGED := 1
const FRESH := 2
const LIVE := 3

const NAME := {LIVE: "활어", FRESH: "선어", AGED: "숙성"}


## 그 생선의 지금 상태
static func of(entry: Dictionary, today: int) -> int:
	if entry.get("alive", false):
		return LIVE
	if entry.get("chilled", false): # 냉장고가 잡은 날을 하루 미뤄 두므로 날짜보다 먼저 본다
		return AGED
	return LIVE if today - int(entry.get("day", today)) <= 0 else FRESH


static func name_of(entry: Dictionary, today: int) -> String:
	return NAME[of(entry, today)]


## need 이상인가 (활어 ≥ 선어 ≥ 숙성)
static func at_least(entry: Dictionary, today: int, need: int) -> bool:
	return of(entry, today) >= need


## 수조에 넣을 수 있나: 활어만
static func can_tank(entry: Dictionary, today: int) -> bool:
	return of(entry, today) == LIVE
