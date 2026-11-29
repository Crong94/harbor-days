class_name FishDB
extends RefCounted
## 물빛울포 어종 (방파제, 갯바위). 그림은 assets/art/fish_<id>.png (docs/물고기_그림_목록.md)
##
## rarity: common 일반, rare 희귀, legend 전설. 남해 방파제에서 실제로 얼마나 흔한지로 정한다
##   (학공치는 겨울에 떼로 몰려와 흔하다. 우럭은 방파제에선 볼락, 노래미보다 드물다. 감성돔은 꾼들이 노리는 귀한 고기)
## strength: 당기는 힘 0~1 (파이팅 체력과 줄다리기 세기)
## weight: 기본 출현 가중치
## night: 어두운 걸 좋아하는 정도 -1~1 (볼락은 밝아지면 숨고, 학공치는 낮에 수면 가까이 올라온다)
## zone: 던진 거리별 출현 배율 [발밑, 중간, 먼 물] (바다 한 접시 species.json zone)
## weather: 날씨별 배율 (SeaDay.WEATHER id)
## catalog: Catalog(바다 한 접시 데이터) 어종 id, grill: 생선구이 레시피 id
## min_cm, max_cm: 방파제에서 낚이는 크기 폭. max_cm은 FishBase 최대 전장을 넘지 않게 잡는다 (2026-11-23 사용자 요청, 실제 어종 자료 반영)
## legal_cm: 포획금지체장. 이 크기 이하는 잡아도 놓아줘야 한다 (수산자원관리법 시행령 별표 2: 볼락 15, 조피볼락 23, 감성돔 25cm 이하).
##   노래미(쥐노래미 아님), 망상어, 쏨뱅이, 학공치는 금지체장이 없다
## season_floor: 철이 아닐 때 출현 배율의 바닥. 달별 배율은 바다 한 접시 데이터(Catalog.month_factor)를 쓰고,
##   여름에도 방파제에서 잡히는 고기(노래미, 쏨뱅이, 망상어 등)가 아예 사라지지 않게 이 값 밑으로는 안 내린다.
##   학공치는 늦가을부터 봄까지 오는 겨울 고기라 여름엔 거의 없다 (기본 0.3)
## bycatch: 보통 먹지 않고 놓아주는 고기 (망상어. 사용자 11-24). 값이 싸고 주문과 의뢰, 선물로 찾는 사람이 없다.
##   팔거나 식당에 내는 건 막지 않는다 (굳이 팔려면 팔 수 있다. 사용자 11-24). 손님은 값진 생선부터 받으니 자연히 마지막에 나간다
## habit: 줄다리기 버릇 (FishingLogic). dive 처음에 바위로 세게 파고듦, shake 짧고 잦게 처박음, long 길게 차고 나감, jump 바늘털이(수면 위로 뛰어 머리를 턴다. 농어),
##   tap 짧고 가볍게 툭툭, side 몸을 눕혀 같은 쪽으로 버팀, hole 발밑에서 바위틈으로 처박음
## tana: 채비 수심별 출현 배율 [상층, 중층, 바닥]. 없으면 어디서나 같다
## closed: 금어기 달. 그달에는 크기와 상관없이 놓아준다 (감성돔 5월, 도다리(문치가자미) 12~1월)
## price: 마리당 기본값. 2026-11-26 실제 남해 산지 값(자연산 kg 값 × 흔히 낚이는 크기 무게)에 맞췄다.
##   중간 크기 한 마리: 망상어 약 1천, 학공치 약 1.5천(80g 남짓, 전갱이·고등어보다 싸다), 노래미 약 4천, 볼락 약 5.5천,
##   쏨뱅이 약 6.5천, 우럭 약 1.6만, 농어 약 2.8만, 감성돔 약 6.6만 (희귀도 배율 포함). 시장 시세는 Market.daily로 날마다 움직인다
## bite: 입질 모양 (11-26, 남해 찌낚시 조과 글 정리). nibbles 예신(톡톡) 배율, window 본신(찌가 잠기는) 길이 배율,
##   zone 채기 좋은 때 가운데(0.5 보통, 작으면 일찍 채야 하고 크면 늦게). bite_text는 도감과 잡은 카드의 한 줄
## beat: 당기는 힘이 오르내리는 박자 (낚싯대 떨림과 진동). 클수록 잘게 툭툭, 작을수록 묵직하게

const RARITY := {
	"common": {"name": "일반", "color": Color("7fb59a"), "price": 1.0},
	"rare": {"name": "희귀", "color": Color("6e9cf0"), "price": 1.6},
	"legend": {"name": "전설", "color": Color("f2a93b"), "price": 2.5},
}

## 채비 수심 이름
const TANA_NAMES := ["상층", "중층", "바닥"]

const FISH := {
	"bolak": {
		"name": "볼락", "rarity": "common",
		"min_cm": 12.0, "max_cm": 30.0, "legal_cm": 15.0, "strength": 0.45, "price": 5000, "stamina": 0.75,
		"weight": 6.0, "night": 0.8, "zone": [1.6, 1.0, 0.4],
		"weather": {"cloudy": 1.3, "rain": 1.2},
		"tana": [0.8, 1.0, 1.0], "habit": "tap", "beat": 7.5, "catalog": "bollak", "grill": "bollak-gui",
		"desc": "눈이 크고 어두운 바다를 좋아하는 물고기. 새벽과 밤에 잘 물고 해가 뜨면 바위틈에 숨는다.",
		"bite": {"nibbles": 1.6, "window": 0.85, "zone": 0.44},
		"bite_text": "톡톡 건드리다가 쭉 빨아들여요. 예신에 참고 본신에 채요",
	},
	"mangsang": {
		"name": "망상어", "rarity": "common",
		"min_cm": 12.0, "max_cm": 27.0, "strength": 0.35, "price": 800, "bycatch": true,
		"weight": 4.0, "night": 0.0, "zone": [1.6, 1.0, 0.5],
		"weather": {},
		"tana": [0.6, 1.0, 1.0], "habit": "side", "beat": 2.0, "catalog": "mangsangeo", "grill": "mangsangeo-gui",
		"desc": "몸이 납작하고 은빛이 도는 방파제 단골. 알 대신 새끼를 낳는다. 살이 무르고 맛이 덜해서 꾼들은 보통 놓아준다.",
		"bite": {"nibbles": 2.2, "window": 1.25, "zone": 0.56},
		"bite_text": "깔짝깔짝 오래 건드리다 천천히 가져가요",
	},
	"noraemi": {
		"name": "노래미", "rarity": "common",
		"min_cm": 12.0, "max_cm": 30.0, "strength": 0.55, "price": 3500,
		"weight": 3.0, "night": 0.1, "zone": [1.4, 1.0, 0.6],
		"weather": {"windy": 1.2},
		"beat": 5.5, "tana": [0.1, 0.8, 1.7], "habit": "shake", "catalog": "noraemi", "grill": "noraemi-gui",
		"desc": "바위틈에 숨어 사는 얼룩무늬 물고기. 작아도 끌어올릴 때 힘이 좋다.",
		"bite": {"nibbles": 0.7, "window": 1.0, "zone": 0.48},
		"bite_text": "묵직하게 쑥 가져가요",
	},
	"ssombaengi": {
		"name": "쏨뱅이", "rarity": "common",
		"min_cm": 12.0, "max_cm": 32.0, "strength": 0.5, "price": 6000,
		"weight": 2.4, "night": 0.5, "zone": [1.3, 1.0, 0.6],
		"weather": {"cloudy": 1.2},
		"tana": [0.1, 0.8, 1.7], "habit": "hole", "beat": 3.4, "catalog": "ssombaengi", "grill": "ssombaengi-gui",
		"desc": "붉고 울퉁불퉁한 바위 물고기. 등가시가 따가우니 잡을 때 조심한다.",
		"bite": {"nibbles": 0.5, "window": 0.95, "zone": 0.42},
		"bite_text": "바닥에서 덥석 물고 그대로 박혀요",
	},
	"ureok": {
		"name": "우럭", "rarity": "rare",
		"min_cm": 18.0, "max_cm": 45.0, "legal_cm": 23.0, "strength": 0.7, "price": 9000,
		"weight": 1.3, "night": 0.6, "zone": [1.0, 1.2, 0.8],
		"weather": {"cloudy": 1.3, "rain": 1.4},
		"beat": 2.6, "tana": [0.2, 0.9, 1.6], "habit": "dive", "catalog": "ureok", "grill": "ureok-gui",
		"desc": "바위틈의 듬직한 대장. 한번 물면 바위로 파고들어서 처음 힘싸움이 세다.",
		"bite": {"nibbles": 0.4, "window": 0.9, "zone": 0.38},
		"bite_text": "예신 없이 단번에 쭉 끌고 들어가요. 빨리 채요",
	},
	"hakgongchi": {
		"name": "학공치", "rarity": "common",
		"min_cm": 15.0, "max_cm": 35.0, "strength": 0.25, "price": 1400, "stamina": 0.6,
		"weight": 2.5, "night": -0.7, "zone": [0.7, 1.3, 1.1], "season_floor": 0.03,
		"weather": {},
		"beat": 8.5, "tana": [1.9, 0.8, 0.05], "habit": "tap", "catalog": "hakgongchi", "grill": "hakgongchi-gui",
		"desc": "바늘처럼 뾰족한 아래턱을 가진 은빛 물고기. 겨울에 방파제로 몰려와 수면 바로 아래를 떼 지어 다닌다. 몸이 가늘고 가벼워서 파르르 떨며 금방 끌려온다.",
		"bite": {"nibbles": 1.9, "window": 0.75, "zone": 0.45},
		"bite_text": "수면에서 찌를 톡톡 치다 옆으로 끌고 가요",
	},
	"nongeo": {
		"name": "농어", "rarity": "rare",
		"min_cm": 25.0, "max_cm": 72.0, "legal_cm": 30.0, "strength": 0.8, "price": 16000, "stamina": 1.3,
		"weight": 0.9, "night": 0.4, "zone": [0.4, 1.0, 1.6],
		"weather": {"windy": 1.5, "rain": 1.2},
		"beat": 3.0, "tana": [1.4, 1.0, 0.4], "habit": "jump", "catalog": "nongeo", "grill": "nongeo-gui",
		"desc": "은빛 몸에 입이 큰 사냥꾼. 늦봄부터 가을까지 파도가 일어 물이 흐린 날 잘 문다. 걸리면 물 위로 뛰어올라 머리를 흔들며 바늘을 턴다.",
		"bite": {"nibbles": 0.3, "window": 0.7, "zone": 0.34},
		"bite_text": "순식간에 찌를 쭉 끌고 가요. 바로 채요",
	},
	"gamseongdom": {
		"name": "감성돔", "rarity": "legend",
		"min_cm": 22.0, "max_cm": 52.0, "closed": [5], "legal_cm": 25.0, "strength": 1.12, "price": 24000, "gear_help": 0.52, "stamina": 2.0,
		"weight": 0.22, "night": 0.3, "zone": [0.2, 0.8, 1.8],
		"weather": {"cloudy": 1.4, "windy": 1.5},
		"tana": [0.2, 0.9, 1.6], "habit": "long", "catalog": "gamseongdom", "grill": "gamseongdom-gui",
		"desc": "방파제 꾼들의 꿈. 먼 물에서 드물게 모습을 보인다. 힘이 엄청나서 장비가 약하면 버티기 어렵다.",
		"bite": {"nibbles": 1.2, "window": 1.5, "zone": 0.64},
		"bite_text": "예민해요. 찌가 끝까지 천천히 잠길 때까지 기다렸다 채요",
	},
	# ─── 2026-11-25 추가. 철은 바다 한 접시 달별 배율, 금지체장은 수산자원관리법 시행령 별표 2 ───
	"dodari": {
		"name": "도다리", "rarity": "common",
		"min_cm": 15.0, "max_cm": 38.0, "legal_cm": 20.0, "closed": [12, 1], "strength": 0.4, "price": 7000,
		"weight": 2.4, "night": -0.4, "zone": [0.4, 1.0, 1.6], "tana": [0.0, 0.15, 2.2], "season_floor": 0.05,
		"weather": {"sunny": 1.2},
		"beat": 4.0, "habit": "glide", "catalog": "dodari", "grill": "dodari-gui",
		"desc": "모래펄 바닥에 납작 엎드려 사는 고기. 봄이면 쑥과 함께 국을 끓인다. 눈이 오른쪽에 몰려 있다.",
	},
	"gwangeo": {
		"name": "광어", "rarity": "rare",
		"min_cm": 30.0, "max_cm": 80.0, "legal_cm": 35.0, "strength": 0.68, "price": 14000, "stamina": 1.2,
		"weight": 0.9, "night": 0.2, "zone": [0.3, 0.9, 1.8], "tana": [0.0, 0.15, 2.2], "season_floor": 0.05,
		"weather": {"cloudy": 1.3},
		"beat": 2.8, "habit": "glide", "catalog": "gwangeo", "grill": "gwangeo-gui",
		"desc": "모래 속에 숨어 있다가 작은 고기를 덮치는 사냥꾼. 해 뜰 무렵과 해 질 무렵에 잘 문다. 눈이 왼쪽에 몰려 있다.",
	},
	"bengedom": {
		"name": "벵에돔", "rarity": "rare",
		"min_cm": 18.0, "max_cm": 45.0, "strength": 0.72, "price": 10000, "stamina": 1.1,
		"weight": 1.4, "night": -0.3, "zone": [1.3, 1.1, 0.6], "tana": [2.0, 0.8, 0.1], "season_floor": 0.05,
		"weather": {"windy": 1.4},
		"beat": 3.6, "habit": "bolt", "catalog": "bengedom", "grill": "bengedom-gui",
		"desc": "파도 부서지는 갯바위 위쪽에 떠다니는 새까만 돔. 걸리면 물속 바위굴로 곧장 내달린다.",
	},
	"chamdom": {
		"name": "참돔", "rarity": "rare",
		"min_cm": 22.0, "max_cm": 75.0, "legal_cm": 24.0, "strength": 0.82, "price": 16000, "stamina": 1.5, "gear_help": 0.9,
		"weight": 0.6, "night": 0.1, "zone": [0.1, 0.7, 2.0], "tana": [0.2, 0.9, 1.6], "season_floor": 0.05,
		"weather": {"cloudy": 1.2},
		"beat": 2.6, "habit": "nod", "catalog": "chamdom", "grill": "chamdom-gui",
		"desc": "분홍빛 몸에 파란 점이 박힌 바다의 여왕. 물살이 흐르는 깊은 암초에 산다. 머리를 크게 흔들며 버틴다.",
	},
	"doldom": {
		"name": "돌돔", "rarity": "legend",
		"min_cm": 20.0, "max_cm": 50.0, "legal_cm": 24.0, "strength": 0.92, "price": 26000, "stamina": 1.8, "gear_help": 0.75,
		"weight": 0.25, "night": -0.5, "zone": [1.6, 0.9, 0.2], "tana": [0.0, 0.5, 2.0], "season_floor": 0.05,
		"weather": {"sunny": 1.2, "windy": 1.2},
		"beat": 3.2, "habit": "bolt", "catalog": "doldom", "grill": "doldom-gui",
		"desc": "새 부리 같은 이빨로 성게와 소라를 깨 먹는 갯바위의 폭군. 한여름 바위 벽에 바짝 붙는다.",
	},
	"bulgbari": {
		"name": "붉바리", "rarity": "legend",
		"min_cm": 25.0, "max_cm": 50.0, "strength": 0.8, "price": 38000, "stamina": 1.5, "gear_help": 0.85,
		"weight": 0.12, "night": 0.5, "zone": [0.6, 1.2, 1.2], "tana": [0.0, 0.4, 2.2], "season_floor": 0.0,
		"weather": {"cloudy": 1.3},
		"beat": 2.8, "habit": "hole", "catalog": "bulgbari", "grill": "bulgbari-gui",
		"desc": "붉은 점이 박힌 귀한 바위 고기. 물이 따뜻한 여름과 가을 저녁에만 먹이를 찾아 나온다.",
	},
	"jeongaengi": {
		"name": "전갱이", "rarity": "common",
		"min_cm": 13.0, "max_cm": 35.0, "strength": 0.4, "price": 3500, "stamina": 0.8,
		"weight": 3.2, "night": 0.6, "zone": [0.7, 1.4, 1.0], "tana": [1.4, 1.2, 0.2], "season_floor": 0.03,
		"weather": {},
		"beat": 6.5, "habit": "speed", "catalog": "jeongaengi", "grill": "jeongaengi-gui",
		"desc": "여름과 가을 밤 방파제 불빛에 떼로 모인다. 작아도 달리는 힘이 좋다.",
	},
	"godeungeo": {
		"name": "고등어", "rarity": "common",
		"min_cm": 18.0, "max_cm": 42.0, "legal_cm": 21.0, "strength": 0.5, "price": 4000, "stamina": 0.9,
		"weight": 2.8, "night": -0.3, "zone": [0.5, 1.3, 1.5], "tana": [1.6, 1.1, 0.1], "season_floor": 0.03,
		"weather": {},
		"beat": 6.0, "habit": "speed", "catalog": "godeungeo", "grill": "godeungeo-gui",
		"desc": "가을이면 떼로 몰려오는 등 푸른 고기. 걸리면 쉬지 않고 이리저리 내달린다.",
	},
	"borimyeol": {
		"name": "보리멸", "rarity": "common",
		"min_cm": 12.0, "max_cm": 28.0, "strength": 0.3, "price": 3500, "stamina": 0.7,
		"weight": 2.4, "night": -0.6, "zone": [0.5, 1.1, 1.4], "tana": [0.0, 0.2, 2.0], "season_floor": 0.03,
		"weather": {"sunny": 1.2},
		"beat": 7.0, "habit": "shake", "catalog": "borimyeol", "grill": "borimyeol-gui",
		"desc": "여름 모래밭의 은빛 아가씨. 깨끗한 모래 바닥을 떼 지어 다닌다.",
	},
	"busiri": {
		"name": "부시리", "rarity": "rare",
		"min_cm": 45.0, "max_cm": 95.0, "strength": 0.88, "price": 15000, "stamina": 1.6, "gear_help": 0.85,
		"weight": 0.45, "night": -0.2, "zone": [0.0, 0.6, 2.2], "tana": [1.6, 1.1, 0.2], "season_floor": 0.03,
		"weather": {"windy": 1.3},
		"beat": 2.6, "habit": "speed", "catalog": "busiri", "grill": "busiri-gui",
		"desc": "빠른 물살을 타고 다니는 힘센 떠돌이. 걸리면 줄이 다 풀릴 듯 먼바다로 내달린다.",
	},
}


static func get_fish(id: String) -> Dictionary:
	return FISH.get(id, {})


static func rarity(id: String) -> Dictionary:
	return RARITY.get(get_fish(id).get("rarity", "common"), RARITY.common)


## 지금 상황에서 한 종이 나올 가중치.
## ctx: brightness(0~1), depth(던진 거리 0~1), bait(미끼 id), weather(SeaDay id), rare_boost(희귀 이상 배율), spot(낚시터 id)
static func weight_of(id: String, ctx: Dictionary) -> float:
	var f := get_fish(id)
	if f.is_empty():
		return 0.0
	var b: float = clampf(ctx.get("brightness", 0.0), 0.0, 1.0)
	var w: float = f.weight
	# 밝기: night가 크면 어두울수록, 작으면 밝을수록 잘 문다
	w *= maxf(0.15, 1.0 + f.night * (0.5 - b) * 1.4)
	# 거리: 발밑(0) 중간(0.5) 먼 물(1) 사이를 이어서 본다
	var d: float = clampf(ctx.get("depth", 0.5), 0.0, 1.0)
	var z: Array = f.zone
	w *= lerpf(z[0], z[1], d * 2.0) if d < 0.5 else lerpf(z[1], z[2], (d - 0.5) * 2.0)
	# 채비 수심 (안 주면 따지지 않는다)
	if ctx.has("tana") and f.has("tana"):
		w *= float(f.tana[clampi(int(ctx.tana), 0, 2)])
	# 미끼
	var bait: String = ctx.get("bait", "")
	if not bait.is_empty():
		w *= BaitDB.like_mult(bait, id)
	# 날씨
	w *= f.weather.get(ctx.get("weather", ""), 1.0)
	if ctx.get("windy", false):
		w *= f.weather.get("windy", 1.0) # 하늘과 바람은 따로: 비 오고 바람도 센 날은 둘 다
	# 철 (1~12월. 0이면 따지지 않는다)
	w *= season_mult(id, int(ctx.get("month", 0)))
	# 낚시터 (갯바위는 바위 고기와 감성돔이 잘 나온다. Spots)
	w *= Spots.fish_mult(ctx.get("spot", "breakwater"), id)
	# 오늘 떼로 들어온 고기 (SeaDay.school)
	if ctx.get("school", "") == id:
		w *= SeaDay.SCHOOL_MULT
	# 연속 PERFECT 같은 버프
	if f.rarity != "common":
		w *= ctx.get("rare_boost", 1.0)
	return w


## 그 달에 얼마나 잘 나오는지. 바다 한 접시 달별 배율을 쓰되 season_floor 밑으로는 안 내린다
static func season_mult(id: String, month: int) -> float:
	var f := get_fish(id)
	if f.is_empty() or month < 1 or month > 12:
		return 1.0
	return maxf(Catalog.month_factor(f.get("catalog", id), month), float(f.get("season_floor", 0.3)))


## 그 어종이 제철인 달들 (도감 표시)
static func season_months(id: String) -> Array:
	var out: Array = []
	for m in range(1, 13):
		if season_mult(id, m) >= 1.0:
			out.append(m)
	return out


## 가중치대로 한 종을 고른다.
static func pick_ctx(rng: RandomNumberGenerator, ctx: Dictionary) -> String:
	var total := 0.0
	var weights := {}
	for id in FISH:
		var w := weight_of(id, ctx)
		weights[id] = w
		total += w
	var r := rng.randf() * total
	for id in weights:
		r -= weights[id]
		if r <= 0.0:
			return id
	return "bolak"


## 이 거리(0 발밑 ~ 1 먼 물)에서 지금 가장 잘 나오는 어종 (거리 게이지 옆 표시)
static func top_at(ctx: Dictionary, depth: float) -> String:
	var c := ctx.duplicate()
	c["depth"] = depth
	var best := ""
	var best_w := -1.0
	for id in FISH:
		var w := weight_of(id, c)
		if w > best_w:
			best_w = w
			best = id
	return best


## 버릇 한 줄 설명 (도감, 잡은 카드)
static func habit_text(id: String) -> String:
	return {
		"dive": "물자마자 바위로 세게 파고들어요. 첫 번째 차고 나갈 때를 버텨요",
		"shake": "짧게 자주 처박아요. 좌우를 부지런히 맞춰요",
		"long": "곧게 길게 내달려요. 손을 떼 줄을 내주고 다시 감아요",
		"jump": "물 위로 뛰어올라 바늘을 털어요. 뛰는 동안 끌지 말고 누른 채 버텨요",
		"tap": "툭툭 가볍게 자주 당겨요. 손맛이 잘고 빨리 올라와요",
		"side": "납작한 몸을 눕혀 같은 쪽으로만 버텨요. 반대로 끌어 줘요",
		"glide": "바닥에 납작 붙어 묵직하게 버텨요. 대를 세워 떼어 내요",
		"bolt": "바위굴로 곧장 처박아요. 첫 동작에 대를 세워 버텨요",
		"speed": "쉬지 않고 내달려요. 달릴 땐 손을 떼 줄을 내줘요",
		"nod": "머리를 크게 흔들어요. 톡톡 끊어 누르며 달래요",
		"hole": "다 끌려왔다 싶을 때 발밑 바위틈으로 처박아요. 끝까지 버텨요",
	}.get(get_fish(id).get("habit", ""), "")


## 입질 한 줄 설명 (도감)
static func bite_text(id: String) -> String:
	return str(get_fish(id).get("bite_text", ""))


## 예전 방식 (밝기만 본다)
static func pick(rng: RandomNumberGenerator, brightness: float) -> String:
	return pick_ctx(rng, {"brightness": brightness})


## size_bonus: 0~1. 나이스 캐스트, 좋은 미끼 같은 걸로 큰 개체가 조금 더 잘 나온다
static func roll_size(rng: RandomNumberGenerator, id: String, size_bonus := 0.0) -> float:
	var f := get_fish(id)
	# 작은 개체가 더 흔하게: 두 번 뽑아 작은 쪽에 가깝게
	var k := minf(rng.randf(), rng.randf()) * 0.6 + rng.randf() * 0.4
	k = clampf(k + size_bonus * rng.randf() * 0.35, 0.0, 1.0)
	return snappedf(lerpf(f.min_cm, f.max_cm, k), 0.1)


## 크기 별점 1~3
static func stars(id: String, size_cm: float) -> int:
	var f := get_fish(id)
	var k := inverse_lerp(f.min_cm, f.max_cm, size_cm)
	return 3 if k >= 0.72 else (2 if k >= 0.4 else 1)


## 포획금지체장 이하라 놓아줘야 하는지
static func must_release(id: String, size_cm: float, month := 0) -> bool:
	var f := get_fish(id)
	if is_closed(id, month):
		return true
	return f.has("legal_cm") and size_cm <= float(f.legal_cm)


## 그 달이 금어기인지
static func is_closed(id: String, month: int) -> bool:
	return month in get_fish(id).get("closed", [])


## 보통 먹지 않고 놓아주는 고기인지
static func is_bycatch(id: String) -> bool:
	return bool(get_fish(id).get("bycatch", false))


## 놓아줘야 하는 까닭 한 줄 (잡은 카드)
static func legal_text(id: String, month := 0) -> String:
	var f := get_fish(id)
	if is_closed(id, month):
		return "%d월은 %s 금어기라 놓아줘야 해요" % [month, f.name]
	if not f.has("legal_cm"):
		return ""
	return "%s %dcm 이하는 법으로 놓아줘야 해요" % [f.name, int(f.legal_cm)]


## 그 어종 최대 크기의 90% 이상이면 대물
static func is_trophy(id: String, size_cm: float) -> bool:
	var f := get_fish(id)
	return inverse_lerp(f.min_cm, f.max_cm, size_cm) >= 0.9


## 팔 때 값: 기본값 × 크기 × 희귀도
static func value_of(id: String, size_cm: float) -> int:
	var f := get_fish(id)
	var k := inverse_lerp(f.min_cm, f.max_cm, size_cm)
	var v: float = f.price * (0.7 + k * 0.8) * rarity(id).price
	return int(roundf(v / 100.0) * 100.0)
