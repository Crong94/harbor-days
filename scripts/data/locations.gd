class_name Locations
extends RefCounted
## 물빛울포 장소 목록과 지도 규칙.
##
## pos는 지도 그림 위의 위치를 0~1 비율로 적는다 (왼쪽 위가 0,0).
## 지도 그림: 세로 2:3 지도 map_village.png (2026-12-02, 1024x1536, 드라이브 ref의 map_village_세로). 위가 북, 오른쪽이 동쪽 바다.
## 위쪽에 뒷산 전망대와 민박, 빨간 등대 방파제와 항구, 그 아래 가게 거리, 가운데 언덕 마을, 아래 바닷가(연구소, 해변, 갯벌, 갯바위).
## 숨은 갯바위와 해식동굴은 그림에 따로 그리지 않은 바위 자리다. 언덕의 파란 지붕 벽돌집은 아직 쓰지 않는다.
## 핀은 보통 pos 위에 서서 아래 끝이 pos를 가리킨다. "pin": "below"면 pos 아래에 매달린다 (위에 자리가 없을 때).
## unlock은 GameState.flags 이름이다. 빈 문자열이면 처음부터 열려 있다.
## 할 일이 아직 없는 곳(마을회관, 분교, 민박)은 그곳 이야기가 생길 때 켤 표시로 잠가 둔다 (hall_open, met_haesol, met_jiwoo)
## 잠긴 곳은 열리기 전까지 지도에 아무것도 보이지 않는다. "hidden": true는 찾아야 열리는 숨은 장소 표시.

## 지도 구역 (12-01 지도 개편). 위쪽 칩으로 구역을 골라 그쪽으로 지도를 옮긴다. 순서는 북에서 남
const ZONES := [["harbor", "항구"], ["street", "가게 거리"], ["hill", "언덕 마을"], ["shore", "바닷가"]]

const LIST := {
	"shop": {
		"name": "{shop}", "pos": Vector2(0.161, 0.355), "unlock": "", "zone": "street",
		"scene": "", "desc": "내 작은 식당",
	},
	"home": {
		"name": "우리 집", "pos": Vector2(0.557, 0.586), "unlock": "", "zone": "hill",
		"scene": "", "desc": "오래된 작은 단층집",
	},
	"garden": {
		"name": "우리 텃밭", "pos": Vector2(0.762, 0.501), "unlock": "", "zone": "hill",
		"scene": "res://scenes/garden/garden.tscn", "desc": "이랑 네 줄에 채소를 기르는 작은 텃밭",
	},
	"coop": {
		"name": "닭장", "pos": Vector2(0.747, 0.622), "unlock": "coop_open", "zone": "hill", "pin": "below",
		"scene": "res://scenes/coop/coop.tscn", "desc": "순덕 할머니가 준 닭들이 사는 작은 닭장",
	},
	"grandma": {
		"name": "순덕 할머니 집", "pos": Vector2(0.298, 0.566), "unlock": "met_sundeok", "zone": "hill",
		"scene": "res://scenes/village/sundeok_house.tscn", "desc": "바로 옆집 기와집. 할머니가 가끔 부탁을 한다",
	},
	"breakwater": {
		"name": "북쪽 방파제", "pos": Vector2(0.832, 0.109), "unlock": "", "zone": "harbor",
		"scene": "res://scenes/fishing/fishing.tscn", "desc": "빨간 등대가 있는 입문 낚시터",
	},
	"market": {
		"name": "물빛 수산시장", "pos": Vector2(0.674, 0.218), "unlock": "", "zone": "harbor",
		"scene": "res://scenes/market/market.tscn", "desc": "반쯤 문을 닫은 오래된 시장. 잡은 생선을 판다",
	},
	"tackle": {
		"name": "준호네 낚시방", "pos": Vector2(0.425, 0.348), "unlock": "", "zone": "street",
		"scene": "res://scenes/shop/tackle_shop.tscn", "desc": "장비, 미끼, 수리",
	},
	"diner": {
		"name": "복자네 밥집", "pos": Vector2(0.293, 0.355), "unlock": "", "zone": "street",
		"scene": "", "desc": "마을에 하나 남은 밥집",
	},
	"store": {
		"name": "경자상회", "pos": Vector2(0.555, 0.350), "unlock": "", "zone": "street",
		"scene": "res://scenes/shop/store.tscn", "desc": "50년 된 구멍가게. 식재료, 선물, 주방 장비, 수조를 판다",
	},
	"bus": {
		"name": "버스 정류장", "pos": Vector2(0.884, 0.270), "unlock": "", "zone": "harbor",
		"scene": "", "desc": "요금을 내고 정해진 시간에 옆마을 가는 버스를 탄다",
	},
	"lookout": {
		"name": "뒷산 전망대", "pos": Vector2(0.229, 0.088), "unlock": "", "zone": "harbor", "pin": "below",
		"scene": "res://scenes/places/lookout.tscn", "desc": "마을과 바다가 한눈에 보이는 정자. 망원경으로 내일 바다를 본다",
	},
	"hall": {
		"name": "마을회관", "pos": Vector2(0.728, 0.332), "unlock": "hall_open", "zone": "street",
		"scene": "res://scenes/village/hall.tscn", "desc": "게시판에 붙은 마을 의뢰를 들어준다",
	},
	"school": {
		"name": "물빛분교", "pos": Vector2(0.537, 0.461), "unlock": "met_haesol", "zone": "hill",
		"scene": "res://scenes/places/school.tscn", "desc": "학생이 한 명뿐인 분교. 오후엔 해솔이가 물고기 문제를 낸다",
	},
	"guesthouse": {
		"name": "등대민박", "pos": Vector2(0.195, 0.177), "unlock": "met_jiwoo", "zone": "harbor",
		"scene": "res://scenes/places/guesthouse.tscn", "desc": "방 다섯 개짜리 민박. 조식 생선을 받아 준다",
	},
	"flat": {
		"name": "물빛 갯벌", "pos": Vector2(0.459, 0.853), "unlock": "flat_open", "zone": "shore",
		"scene": "res://scenes/flat/flat.tscn", "desc": "물이 빠지면 드러나는 갯벌. 바지락, 동죽, 칠게, 가끔 낙지",
	},
	"rocks": {
		"name": "검은여 갯바위", "pos": Vector2(0.703, 0.716), "unlock": "learned_tide", "zone": "shore",
		"scene": "res://scenes/fishing/fishing.tscn", "desc": "물때를 알아야 들어갈 수 있는 중급 낚시터",
	},
	"hidden_rocks": {
		"name": "숨은 갯바위", "pos": Vector2(0.879, 0.658), "unlock": "found_hidden_rocks", "zone": "shore", "hidden": true,
		"scene": "", "desc": "절벽 아래 밧줄 길로만 내려가는 비밀 낚시터",
	},
	"cave": {
		"name": "해식동굴", "pos": Vector2(0.293, 0.924), "unlock": "found_sea_cave", "zone": "shore", "hidden": true,
		"scene": "", "desc": "물이 빠질 때만 들어갈 수 있는 바닷가 동굴",
	},
	"lab": {
		"name": "해양생태 연구소", "pos": Vector2(0.137, 0.674), "unlock": "chapter3_start", "zone": "shore",
		"scene": "res://scenes/places/lab.tscn", "desc": "서윤이 일하는 연구소. 잡은 고기를 기록한다",
	},
	"beach": {
		"name": "야광충 해변", "pos": Vector2(0.391, 0.762), "unlock": "found_glow_beach", "zone": "shore",
		"scene": "", "desc": "여름밤에만 빛나는 작은 만",
	},
	"far_sea": {
		"name": "먼바다 바위섬", "pos": Vector2(0.645, 0.098), "unlock": "has_boat", "zone": "harbor",
		"scene": "", "desc": "배를 타고 나가는 배낚시 포인트",
	},
	"island": {
		"name": "동백섬", "pos": Vector2(0.884, 0.876), "unlock": "has_boat", "zone": "shore",
		"scene": "", "desc": "배로만 갈 수 있는 무인도",
	},
}

## 지도 위 거리 1.0을 걸어가는 데 드는 분
const MINUTES_PER_UNIT := 32.0
## 지도 그림의 가로:세로. pos는 0~1 비율이라 거리를 잴 때 가로를 이만큼 늘린다
const MAP_ASPECT := 1024.0 / 1536.0
const MIN_TRAVEL := 5
const BOAT_ONLY := ["island", "far_sea"]


static func get_loc(id: String) -> Dictionary:
	return LIST.get(id, {})


static func is_unlocked(id: String, flags: Dictionary) -> bool:
	var cond: String = get_loc(id).get("unlock", "")
	return cond.is_empty() or flags.get(cond, false)


## 지도에 핀을 보여 줄지. 열린 곳만 보인다 (11-19 사용자 요청: 잠긴 곳 위 검은 점 없앰. 숨은 장소도 같다)
static func is_visible(id: String, flags: Dictionary) -> bool:
	return is_unlocked(id, flags)


## 두 장소 사이 이동 시간(분). 5분 단위로 반올림한다.
static func travel_minutes(from_id: String, to_id: String) -> int:
	if from_id == to_id:
		return 0
	var a: Vector2 = get_loc(from_id).get("pos", Vector2.ZERO)
	var b: Vector2 = get_loc(to_id).get("pos", Vector2.ZERO)
	var m := Vector2(a.x * MAP_ASPECT, a.y).distance_to(Vector2(b.x * MAP_ASPECT, b.y)) * MINUTES_PER_UNIT
	if to_id in BOAT_ONLY or from_id in BOAT_ONLY:
		m += 20.0 # 배 타는 시간
	return maxi(MIN_TRAVEL, int(round(m / 5.0)) * 5)


static func zone_of(id: String) -> String:
	return get_loc(id).get("zone", "")


## 구역 가운데 (보이는 장소 위치의 평균, 0~1 비율). 보이는 곳이 없으면 구역 모든 장소의 평균
static func zone_center(zone: String, flags: Dictionary) -> Vector2:
	var seen := Vector2.ZERO
	var n := 0
	var all := Vector2.ZERO
	var m := 0
	for id in LIST:
		if zone_of(id) != zone:
			continue
		all += LIST[id].pos
		m += 1
		if is_visible(id, flags):
			seen += LIST[id].pos
			n += 1
	if n > 0:
		return seen / n
	return all / maxi(m, 1)
