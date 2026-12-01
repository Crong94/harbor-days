class_name CropDB
extends RefCounted
## 우리 텃밭. 이랑 네 줄이 칸 네 개다. 칸마다 작물을 하나씩 심어서 한 번에 네 종류까지 기른다.
##
## 11-29 사용자: 물을 안 줘도 자라는 건 이상하다. 씨앗과 비료는 경자상회에서 사서 밭에서 뿌리고, 물 주고, 비료 준다.
## - 씨앗(GameState.seeds)이 있어야 심는다. 씨앗 값은 price
## - 물을 준 날만 자란다. 하루 한 번. 물 준 날이 need()일 쌓이면 다음 날부터 거둘 수 있다 (날마다 주면 예전과 같은 days일)
## - 비료(GameState.ferts)는 이랑마다 하나만 준다 (겹쳐 쓸 수 없다). 종류마다 효과 하나: FERTS
##
## 칸 하나는 {} (빈 칸) 또는 {"crop": 작물 id, "day": 심은 날, "water": [물 준 날...], "fert": 비료 id 또는 ""}.
## 예전 저장의 {"crop", "day"}(water 없음)은 예전처럼 날짜만으로 자란다.
## 작물은 식당 요리(Menu)를 만드는 재료다. 주재료는 그대로 직접 낚은 생선만 쓴다.
## price: 씨앗 값, days: 다 자라는 데 물 줄 날, amount: 한 번 수확하는 양, bonus: 한 개 값 (게시판 의뢰 보상 기준)

const SLOTS := 4

## 지도 그림(map_village, 세로 1024x1536)에서 이랑 조각을 덮을 자리. tools/make_garden_rows.py가 알려 준다
const PLOT_RECT := Rect2(698, 743, 154, 135)
const ROW_ART_DIR := "res://assets/art/garden/"

const EMPTY := "empty"
const GROWING := "growing"
const READY := "ready"

const CROPS := {
	"daepa": {
		"name": "대파", "price": 1000, "days": 2, "amount": 4, "bonus": 500,
		"desc": "금방 자란다. 구이에도 탕에도 들어간다.",
	},
	"kkaennip": {
		"name": "깻잎", "price": 1500, "days": 2, "amount": 6, "bonus": 500,
		"desc": "회 한 점을 싸 먹기 좋다.",
	},
	"mu": {
		"name": "무", "price": 2000, "days": 3, "amount": 3, "bonus": 1000,
		"desc": "조림과 맑은탕의 시원한 맛.",
	},
	"gochu": {
		"name": "고추", "price": 2000, "days": 3, "amount": 5, "bonus": 800,
		"desc": "매운탕에 빠지면 섭섭하다.",
	},
	"baechu": {
		"name": "배추", "price": 3000, "days": 4, "amount": 3, "bonus": 1500,
		"desc": "오래 걸리지만 쓸 데가 많다.",
	},
	"maneul": {
		"name": "마늘", "price": 3000, "days": 5, "amount": 6, "bonus": 1200,
		"desc": "가장 오래 걸린다. 구이 옆에 통으로 굽는다.",
	},
}


## 비료. 종류마다 효과 하나, 이랑마다 하나만
const FERTS := {
	"quick": {"name": "속성 비료", "price": 2500, "desc": "물 줄 날이 하루 줄어요"},
	"rich": {"name": "풍년 비료", "price": 3000, "desc": "거두는 양이 1.5배"},
	"moist": {"name": "보습 비료", "price": 2000, "desc": "물 준 다음 날도 촉촉해서 하루 더 자라요"},
}
const FERT_ORDER := ["quick", "rich", "moist"]


static func fert(id: String) -> Dictionary:
	return FERTS.get(id, {})


static func crop(id: String) -> Dictionary:
	return CROPS.get(id, {})


## 빈 텃밭 (빈 칸 네 개)
static func new_garden() -> Array:
	var g: Array = []
	for i in SLOTS:
		g.append({})
	return g


## 칸의 상태: EMPTY, GROWING, READY
static func stage(slot: Dictionary, today: int) -> String:
	if slot.is_empty():
		return EMPTY
	return READY if days_left(slot, today) <= 0 else GROWING


## 다 자라는 데 물 줄 날 (속성 비료는 하루 덜)
static func need(slot: Dictionary) -> int:
	var d := int(crop(slot.crop).days)
	if str(slot.get("fert", "")) == "quick":
		d -= 1
	return maxi(1, d)


## 지금까지 자란 날. 오늘 물 준 것은 내일 친다 (밤새 자란다). 보습 비료는 물 준 다음 날도 친다
static func grown(slot: Dictionary, today: int) -> int:
	if slot.is_empty():
		return 0
	if not slot.has("water"):
		return today - int(slot.day) # 예전 저장: 물 없이 날짜로
	var days := {}
	var moist := str(slot.get("fert", "")) == "moist"
	for d in slot.water:
		if int(d) < today:
			days[int(d)] = true
		if moist and int(d) + 1 < today:
			days[int(d) + 1] = true
	return days.size()


## 수확까지 남은 날 (물 줄 날). 빈 칸은 0
static func days_left(slot: Dictionary, today: int) -> int:
	if slot.is_empty():
		return 0
	return maxi(0, need(slot) - grown(slot, today))


## 오늘 물을 줬는지 (예전 저장 칸은 물이 필요 없다)
static func watered(slot: Dictionary, today: int) -> bool:
	if slot.is_empty():
		return false
	if not slot.has("water"):
		return true
	for d in slot.water:
		if int(d) == today:
			return true
	return false


## 거두는 양 (풍년 비료는 1.5배, 올림)
static func amount(slot: Dictionary) -> int:
	var n := int(crop(slot.crop).amount)
	if str(slot.get("fert", "")) == "rich":
		n = ceili(n * 1.5)
	return n


## 지도 위에 덮을 이랑 조각 그림 경로. 빈 칸이면 빈 문자열 (지도 그림의 빈 밭이 그대로 보인다)
static func row_art(slot: Dictionary, today: int, index: int) -> String:
	var st := stage(slot, today)
	if st == EMPTY:
		return ""
	return ROW_ART_DIR + "%s_%s_%d.png" % [slot.crop, st, index]


## 자란 정도 0~1 (그림을 고를 때 쓴다)
static func growth(slot: Dictionary, today: int) -> float:
	if slot.is_empty():
		return 0.0
	return clampf(float(grown(slot, today)) / float(need(slot)), 0.0, 1.0)


## 새로 심은 칸
static func new_slot(crop_id: String, today: int) -> Dictionary:
	return {"crop": crop_id, "day": today, "water": [], "fert": ""}


## 심을 수 있는지. seeds: 가진 씨앗 {작물 id: 개수}. 문제가 없으면 빈 문자열, 있으면 안내 문구
static func plant_error(garden: Array, index: int, crop_id: String, seeds: Dictionary) -> String:
	if index < 0 or index >= garden.size():
		return "없는 이랑이에요."
	if not CROPS.has(crop_id):
		return "없는 씨앗이에요."
	if not garden[index].is_empty():
		return "이미 심은 이랑이에요."
	if int(seeds.get(crop_id, 0)) <= 0:
		return "%s 씨앗이 없어요. 경자상회에서 사 와요." % crop(crop_id).name
	return ""


static func water_error(garden: Array, index: int, today: int) -> String:
	if index < 0 or index >= garden.size() or garden[index].is_empty():
		return "심은 게 없어요."
	if stage(garden[index], today) == READY:
		return "다 자랐어요. 거둬요."
	if watered(garden[index], today):
		return "오늘은 벌써 물을 줬어요."
	return ""


static func fert_error(garden: Array, index: int, fert_id: String, ferts: Dictionary, today: int) -> String:
	if index < 0 or index >= garden.size() or garden[index].is_empty():
		return "심은 게 없어요."
	if not FERTS.has(fert_id):
		return "없는 비료예요."
	if not str(garden[index].get("fert", "")).is_empty():
		return "이 이랑엔 벌써 비료를 줬어요. 비료는 한 이랑에 하나만 줘요."
	if stage(garden[index], today) == READY:
		return "다 자랐어요. 거둬요."
	if int(ferts.get(fert_id, 0)) <= 0:
		return "%s가 없어요. 경자상회에서 사 와요." % fert(fert_id).name
	return ""


## 오늘 물을 줘야 하는 이랑 수 (심었고, 덜 자랐고, 오늘 물을 안 준 칸)
static func thirsty(garden: Array, today: int) -> int:
	var n := 0
	for slot in garden:
		if stage(slot, today) == GROWING and not watered(slot, today):
			n += 1
	return n


## 지금 자라고 있는 작물 종류 (겹치지 않게)
static func kinds(garden: Array) -> Array:
	var out: Array = []
	for slot in garden:
		if not slot.is_empty() and not slot.crop in out:
			out.append(slot.crop)
	return out
