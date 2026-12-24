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
		"scene": "res://scenes/coop/coop.tscn", "desc": "순덕 할머니가 준 닭들이 사는 작은 닭장", "hint": "순덕 할머니 부탁 세 가지를 들어주면 열려요",
	},
	"grandma": {
		"name": "순덕 할머니 집", "pos": Vector2(0.298, 0.566), "unlock": "met_sundeok", "zone": "hill",
		"scene": "res://scenes/village/sundeok_house.tscn", "desc": "바로 옆집 기와집. 할머니가 가끔 부탁을 한다", "hint": "첫 손님을 받으면 열려요",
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
	"town_road": {
		"name": "읍내 가는 길", "pos": Vector2(0.049, 0.372), "unlock": "first_guest_done", "zone": "street",
		"scene": "", "desc": "가게 거리 서쪽 끝 표지판. 여기서 걸어서 읍내 장터까지 간다",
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
		"scene": "res://scenes/village/hall.tscn", "desc": "게시판에 붙은 마을 의뢰를 들어준다", "hint": "가게를 연 뒤 경자상회에서 이장님을 만나면 열려요",
	},
	"school": {
		"name": "물빛분교", "pos": Vector2(0.537, 0.461), "unlock": "met_haesol", "zone": "hill",
		"scene": "res://scenes/places/school.tscn", "desc": "학생이 한 명뿐인 분교. 오후엔 해솔이가 물고기 문제를 낸다", "hint": "오후에 복자네 밥집에 들르면 열려요",
	},
	"guesthouse": {
		"name": "등대민박", "pos": Vector2(0.195, 0.177), "unlock": "met_jiwoo", "zone": "harbor",
		"scene": "res://scenes/places/guesthouse.tscn", "desc": "방 다섯 개짜리 민박. 조식 생선을 받아 준다", "hint": "버스 정류장에서 손님을 마중하면 열려요",
	},
	"flat": {
		"name": "물빛 갯벌", "pos": Vector2(0.459, 0.853), "unlock": "flat_open", "zone": "shore",
		"scene": "res://scenes/flat/flat.tscn", "desc": "물이 빠지면 드러나는 갯벌. 바지락, 동죽, 칠게, 가끔 낙지. 돌 밑에는 고둥과 해삼",
	},
	"rocks": {
		"name": "검은여 갯바위", "pos": Vector2(0.703, 0.716), "unlock": "learned_tide", "zone": "shore",
		"scene": "res://scenes/fishing/fishing.tscn", "desc": "물때를 알아야 들어갈 수 있는 중급 낚시터", "hint": "감성돔을 낚아 방파제의 만수 할아버지께 보여 드리면 열려요",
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
		"scene": "res://scenes/places/lab.tscn", "desc": "서윤이 일하는 연구소. 잡은 고기를 기록한다", "hint": "이야기가 더 이어지면 열려요",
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

## 길 따라 이동 (12-02, 12-03 다시 찍음). 지도 그림(세로 1024x1536) 위 길의 갈림점과 길. 길마다 가중치(계단, 지그재그 길은 1보다 크다)
## 12-03 사용자: 사람은 길로만 다닌다. 지붕을 넘거나 건물을 지나지 않는다. 그래서 모든 길(선분)은 그림에 그려진 찻길, 보도, 오솔길, 계단 위에 있고
## 장소마다 문 앞 자리(d_<장소>)가 갈림점이다. 주인공은 문 앞에 서고 문 앞에서 문 앞까지 걷는다
## 이동 시간 = 문 앞에서 문 앞까지 길 따라 가장 짧은 거리
const MAP_PX := Vector2(1024, 1536)
const ROAD_NODES := {
	# 뒷산 전망대 계단 (정자 앞 → 지그재그 → 굽이에서 갈라지는 돌계단 → 큰길). 12-07 지도 3차에 돌계단이 생겼다
	"d_lookout": Vector2(222, 150), "lk1": Vector2(182, 168), "lk2": Vector2(186, 200), "lk3": Vector2(237, 190),
	"lk4": Vector2(252, 180), "lk5": Vector2(290, 182), "lk6": Vector2(315, 207), "lk7": Vector2(318, 227),
	"lk8": Vector2(307, 243), "lk9": Vector2(313, 265), "lk10": Vector2(343, 282), "lk11": Vector2(377, 298),
	# 방파제 둑길
	"n1": Vector2(382, 312), "bw0": Vector2(430, 294), "bw1": Vector2(620, 284), "d_breakwater": Vector2(790, 270),
	# 항구에서 내려오는 큰길과 등대민박 계단
	"n2": Vector2(362, 372), "n3": Vector2(352, 440), "h0": Vector2(305, 486), "d_guesthouse": Vector2(285, 445),
	# 항구 둑길 (어시장, 버스 정류장)
	"h1": Vector2(420, 492), "d_boat": Vector2(470, 472), "h2": Vector2(560, 492), "d_market": Vector2(690, 480),
	"h3": Vector2(790, 492), "h4": Vector2(862, 494), "d_bus": Vector2(905, 468),
	# 동쪽으로 돌아 가게 거리로 내려오는 길
	"e1": Vector2(882, 540), "e2": Vector2(874, 600), "st_e": Vector2(835, 638),
	# 가게 거리 (가게마다 문 앞 보도)
	"d_hall": Vector2(752, 634), "d_store": Vector2(575, 634), "d_tackle": Vector2(440, 634),
	"st_m": Vector2(330, 640), "d_diner": Vector2(298, 634), "d_shop": Vector2(168, 634), "st_w2": Vector2(145, 640),
	"st_w": Vector2(84, 628), "d_town": Vector2(46, 614),
	# 서쪽으로 휘어 항구 큰길과 만나는 길
	"w1": Vector2(80, 580), "w2": Vector2(112, 538), "w3": Vector2(195, 507), "w4": Vector2(255, 496),
	# 언덕: 가게 거리 가운데 계단 → 분교 앞 → 한옥 둘레길
	"hs1": Vector2(332, 698), "hs2": Vector2(362, 752), "hs3": Vector2(390, 802), "hs4": Vector2(402, 850),
	"yard": Vector2(480, 842), "d_school": Vector2(612, 795), "yard_e": Vector2(672, 848), "d_garden": Vector2(700, 832),
	"ring_ne": Vector2(410, 886), "ring_e": Vector2(460, 940), "ring_se": Vector2(445, 996), "d_grandma": Vector2(360, 1006),
	"ring_s": Vector2(282, 1020), "ring_sw": Vector2(182, 1006), "ring_w": Vector2(146, 935), "ring_nw": Vector2(190, 886),
	"ring_n": Vector2(290, 880),
	# 우리 집, 닭장
	"hm1": Vector2(492, 1000), "d_home": Vector2(590, 1002), "hm2": Vector2(660, 996), "d_coop": Vector2(702, 965),
	# 가게 거리 서쪽 계단 → 언덕 서쪽 오솔길 → 둘레길
	"wp1": Vector2(130, 690), "wp2": Vector2(86, 712), "wp3": Vector2(40, 770), "wp4": Vector2(40, 815), "wp5": Vector2(76, 860),
	# 연구소 계단 → 모래사장
	"lb1": Vector2(296, 1042), "d_lab": Vector2(256, 1090), "lb2": Vector2(316, 1155), "sand": Vector2(345, 1175),
	"d_beach": Vector2(400, 1190), "fl1": Vector2(420, 1240), "d_flat": Vector2(462, 1296),
	"rk1": Vector2(500, 1162), "rk2": Vector2(590, 1140), "d_rocks": Vector2(680, 1115),
	"hr1": Vector2(780, 1062), "d_hidden_rocks": Vector2(870, 1016),
	"cv1": Vector2(312, 1260), "cv2": Vector2(300, 1340), "d_cave": Vector2(290, 1400),
}
## [갈림점, 갈림점, 가중치]. 계단과 오솔길은 1.2~1.3
const ROAD_EDGES := [
	["d_lookout", "lk1", 1.3], ["lk1", "lk2", 1.3], ["lk2", "lk3", 1.3], ["lk3", "lk4", 1.3], ["lk4", "lk5", 1.3], ["lk5", "lk6", 1.3],
	["lk6", "lk7", 1.3], ["lk7", "lk8", 1.3], ["lk8", "lk9", 1.3], ["lk9", "lk10", 1.2], ["lk10", "lk11", 1.2], ["lk11", "n1", 1.2],
	["n1", "bw0", 1.0], ["bw0", "bw1", 1.0], ["bw1", "d_breakwater", 1.0],
	["n1", "n2", 1.0], ["n2", "n3", 1.0], ["n3", "h0", 1.0], ["d_guesthouse", "h0", 1.2],
	["h0", "h1", 1.0], ["h1", "d_boat", 1.0], ["h1", "h2", 1.0], ["h2", "d_market", 1.0], ["d_market", "h3", 1.0], ["h2", "h3", 1.0],
	["h3", "h4", 1.0], ["h4", "d_bus", 1.0],
	["h4", "e1", 1.0], ["e1", "e2", 1.0], ["e2", "st_e", 1.0],
	["st_e", "d_hall", 1.0], ["d_hall", "d_store", 1.0], ["d_store", "d_tackle", 1.0], ["d_tackle", "st_m", 1.0],
	["st_m", "d_diner", 1.0], ["d_diner", "d_shop", 1.0], ["d_shop", "st_w2", 1.0], ["st_w2", "st_w", 1.0], ["st_w", "d_town", 1.0],
	["st_w", "w1", 1.0], ["w1", "w2", 1.0], ["w2", "w3", 1.0], ["w3", "w4", 1.0], ["w4", "h0", 1.0],
	["st_m", "hs1", 1.3], ["hs1", "hs2", 1.2], ["hs2", "hs3", 1.2], ["hs3", "hs4", 1.2], ["hs4", "ring_ne", 1.2],
	["hs4", "yard", 1.0], ["yard", "d_school", 1.0], ["yard", "yard_e", 1.0], ["yard_e", "d_garden", 1.0],
	["ring_ne", "ring_e", 1.1], ["ring_e", "ring_se", 1.1], ["ring_se", "d_grandma", 1.1], ["d_grandma", "ring_s", 1.1],
	["ring_s", "ring_sw", 1.1], ["ring_sw", "ring_w", 1.1], ["ring_w", "ring_nw", 1.1], ["ring_nw", "ring_n", 1.1], ["ring_n", "ring_ne", 1.1],
	["ring_e", "hm1", 1.1], ["hm1", "d_home", 1.0], ["d_home", "hm2", 1.0], ["hm2", "d_coop", 1.0],
	["st_w2", "wp1", 1.3], ["wp1", "wp2", 1.2], ["wp2", "wp3", 1.2], ["wp3", "wp4", 1.2], ["wp4", "wp5", 1.2], ["wp5", "ring_w", 1.2],
	["ring_s", "lb1", 1.3], ["lb1", "d_lab", 1.3], ["d_lab", "lb2", 1.3], ["lb2", "sand", 1.2],
	["sand", "d_beach", 1.2], ["d_beach", "fl1", 1.3], ["fl1", "d_flat", 1.3],
	["d_beach", "rk1", 1.3], ["rk1", "rk2", 1.3], ["rk2", "d_rocks", 1.3], ["d_rocks", "hr1", 1.5], ["hr1", "d_hidden_rocks", 1.5],
	["sand", "cv1", 1.4], ["cv1", "cv2", 1.4], ["cv2", "d_cave", 1.4],
]
## 잠겨 있어도 지도에 흐린 핀으로 보이는 곳 (12-02 사용자: 회색 덧칠 대신 해금 조건 안내).
## 그림에 건물이 그려져 있어 플레이어가 궁금해할 곳만. 누르면 장소의 "hint"(어떻게 열리는지)를 보여 준다
const TEASE := ["guesthouse", "hall", "school", "grandma", "coop", "lab", "rocks"] # rocks: 12-03 사용자 "갯바위도 있는 건가?"
## 장소마다 서는 문 앞 갈림점. 배로 가는 곳은 항구 배 대는 곳에서 탄다
const LOC_NODE := {
	"shop": "d_shop",
	"diner": "d_diner",
	"tackle": "d_tackle",
	"store": "d_store",
	"hall": "d_hall",
	"market": "d_market",
	"bus": "d_bus",
	"town_road": "d_town",
	"breakwater": "d_breakwater",
	"lookout": "d_lookout",
	"guesthouse": "d_guesthouse",
	"home": "d_home",
	"grandma": "d_grandma",
	"school": "d_school",
	"garden": "d_garden",
	"coop": "d_coop",
	"lab": "d_lab",
	"beach": "d_beach",
	"flat": "d_flat",
	"rocks": "d_rocks",
	"hidden_rocks": "d_hidden_rocks",
	"cave": "d_cave",
	"far_sea": "d_boat",
	"island": "d_boat",
}
## 지도 높이 1.0을 걸어가는 데 드는 분
const MINUTES_PER_UNIT := 16.0 # 집에서 방파제 25분, 식당에서 방파제 10분쯤
## 지도 그림의 가로:세로. pos는 0~1 비율이라 거리를 잴 때 가로를 이만큼 줄인다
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


## 잠겼지만 흐린 핀과 해금 조건을 보여 줄 곳
static func is_teased(id: String, flags: Dictionary) -> bool:
	return id in TEASE and not is_unlocked(id, flags)


## 두 장소 사이 이동 시간(분). 길을 따라 재고 5분 단위로 반올림한다.
static func travel_minutes(from_id: String, to_id: String) -> int:
	if from_id == to_id:
		return 0
	var m := travel_distance(from_id, to_id) * MINUTES_PER_UNIT
	if to_id in BOAT_ONLY or from_id in BOAT_ONLY:
		m += 20.0 # 배 타는 시간
	return maxi(MIN_TRAVEL, int(round(m / 5.0)) * 5)


## 두 장소 사이 길 따라 거리 (지도 높이 = 1.0). 문 앞에서 문 앞까지
static func travel_distance(from_id: String, to_id: String) -> float:
	var na: String = LOC_NODE.get(from_id, "")
	var nb: String = LOC_NODE.get(to_id, "")
	if na.is_empty() or nb.is_empty():
		var pa: Vector2 = get_loc(from_id).get("pos", Vector2.ZERO) * MAP_PX
		var pb: Vector2 = get_loc(to_id).get("pos", Vector2.ZERO) * MAP_PX
		return pa.distance_to(pb) / MAP_PX.y
	return road_px(na, nb) / MAP_PX.y


## 장소의 문 앞 자리 (0~1 비율). 주인공이 서는 곳. 갈림점이 없으면 핀 자리
static func door_pos(id: String) -> Vector2:
	var n: String = LOC_NODE.get(id, "")
	if n.is_empty():
		return get_loc(id).get("pos", Vector2(-1, -1))
	return (ROAD_NODES[n] as Vector2) / MAP_PX


## 두 갈림점 사이 길 따라 가장 짧은 거리(지도 픽셀, 가중치 곱함). 이어지지 않으면 INF
static func road_px(a: String, b: String) -> float:
	if a == b:
		return 0.0
	var dist := {a: 0.0}
	var done := {}
	while true:
		var cur := ""
		var best := INF
		for k in dist:
			if not done.has(k) and dist[k] < best:
				best = dist[k]
				cur = k
		if cur.is_empty():
			return INF
		if cur == b:
			return best
		done[cur] = true
		for e in ROAD_EDGES:
			var other := ""
			if e[0] == cur:
				other = e[1]
			elif e[1] == cur:
				other = e[0]
			if other.is_empty() or done.has(other):
				continue
			var d: float = best + (ROAD_NODES[e[0]] as Vector2).distance_to(ROAD_NODES[e[1]]) * float(e[2])
			if d < dist.get(other, INF):
				dist[other] = d
	return INF


## 두 장소 사이 걸어가는 길 (지도 0~1 비율 점들). 출발 문 앞 → 갈림점들 → 도착 문 앞. 주인공 걷기 연출에 쓴다 (12-03).
## 모든 점이 길 위라 지붕이나 건물을 지나지 않는다
static func route(from_id: String, to_id: String) -> Array:
	var na: String = LOC_NODE.get(from_id, "")
	var nb: String = LOC_NODE.get(to_id, "")
	if na.is_empty() or nb.is_empty():
		return [door_pos(from_id), door_pos(to_id)]
	return road_path(na, nb).map(func(n): return (ROAD_NODES[n] as Vector2) / MAP_PX)


## 두 갈림점 사이 가장 짧은 길의 갈림점 이름들 (양 끝 포함). 이어지지 않으면 빈 배열
static func road_path(a: String, b: String) -> Array:
	var dist := {a: 0.0}
	var prev := {}
	var done := {}
	while true:
		var cur := ""
		var best := INF
		for k in dist:
			if not done.has(k) and dist[k] < best:
				best = dist[k]
				cur = k
		if cur.is_empty():
			return []
		if cur == b:
			break
		done[cur] = true
		for e in ROAD_EDGES:
			var other := ""
			if e[0] == cur:
				other = e[1]
			elif e[1] == cur:
				other = e[0]
			if other.is_empty() or done.has(other):
				continue
			var d: float = best + (ROAD_NODES[e[0]] as Vector2).distance_to(ROAD_NODES[e[1]]) * float(e[2])
			if d < dist.get(other, INF):
				dist[other] = d
				prev[other] = cur
	var path: Array = [b]
	while path[0] != a:
		path.push_front(prev[path[0]])
	return path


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
