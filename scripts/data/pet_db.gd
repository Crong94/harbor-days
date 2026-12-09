class_name PetDB
extends RefCounted
## 펫 네 마리 (기획서 챕터 5 펫 시스템, docs/펫_설계.md). 뽑기 없이 마을 사람 이야기로 한 마리씩 만난다.
##
## 고양이: 낚시 (입질이 빨라진다). 해솔이 숙제 뒤 가게 앞에서. 이름은 플레이어가 짓는다 (GameState.pet_name, {pet})
## 갈매기: 손님 (저녁 장사에 손님이 더 온다). 만수 할아버지가 방파제에서
## 강아지: 텃밭 (거둘 때 더 나온다). 닭장이 열린 뒤 순덕 할머니 집에서
## 수달: 식당 (세라가 굽는 시간이 줄어든다). 챕터 3 연구소에서 서윤이
##
## 데려온 펫은 flags["pet_<id>"]. 정(쓰다듬은 횟수)은 GameState.pets, 마지막으로 쓰다듬은 날은 GameState.pet_day.
## 하루 한 번 쓰다듬으면 정이 하나 오르고, 정이 쌓이면 단계(1~3)가 올라 효과가 커진다.

const ORDER := ["cat", "gull", "dog", "otter"]
## 단계가 오르는 정. 0이면 1단계, 5면 2단계, 15면 3단계
const BOND_STEPS := [0, 5, 15]
const MAX_LEVEL := 3

const PETS := {
	"cat": {
		"kind": "고양이", "name": "", "role": "낚시", "art": "pet_cat",
		"power": [10, 15, 20], "power_text": "입질이 %d%% 빨라요",
		"hint": "해솔이 숙제를 도와주면 만날지도 몰라요",
	},
	"gull": {
		"kind": "갈매기", "name": "끼룩이", "role": "손님", "art": "pet_gull",
		"power": [1, 2, 3], "power_text": "저녁 장사에 구경 온 손님이 %d명 더 와요",
		"hint": "방파제 만수 할아버지 옆에 누가 있어요",
	},
	"dog": {
		"kind": "강아지", "name": "백구", "role": "텃밭", "art": "pet_dog",
		"power": [1, 1, 2], "power_text": "텃밭에서 거둘 때 %d개씩 더 나와요",
		"hint": "순덕 할머니 부탁을 다 들어주면 만날지도 몰라요",
	},
	"otter": {
		"kind": "수달", "name": "보리", "role": "식당", "art": "pet_otter",
		"power": [6, 10, 15], "power_text": "세라가 굽는 시간이 %d%% 줄어요",
		"hint": "바닷가에 연구소가 생기면 만날지도 몰라요",
	},
}

## 펫을 만나는 이야기 (Story.all에 붙는다). 고양이는 대사 뒤에 이름을 짓는다 (name_pet, 지도가 이름 창을 띄운다)
const EVENTS := [
	{
		"id": "pet_cat", "note": "고등어 새끼 한 마리가 우리 가게 식구가 됐다. 이름은 {pet}.", "place": "shop", "day": 6,
		"needs": ["haesol_hw_done"], "time": [9 * 60, 19 * 60], "name_pet": true,
		"set": ["pet_cat"],
		"lines": [
			{"speaker": "", "text": "가게 문 앞 화분 옆에 고등어 무늬 새끼 고양이 한 마리가 웅크리고 있다. 네 발만 하얗다."},
			{"speaker": "김해솔", "text": "아저씨! 걔 우리 고등어 새끼예요. 다섯 마리 낳았는데 얘만 자꾸 여기로 와요."},
			{"speaker": "{player}", "face": "smile", "text": "생선 냄새 때문인가 보다."},
			{"speaker": "김해솔", "face": "sad", "text": "할머니가 다섯 마리는 다 못 키운대요. 아저씨가 키우면 안 돼요?"},
			{"speaker": "", "text": "새끼 고양이가 장화 끝에 머리를 비빈다. 어디로 갈 생각이 없어 보인다."},
			{"speaker": "{player}", "face": "smile", "text": "그래. 오늘부터 우리 가게 식구 하자. 이름은 뭐로 할까?"},
			{"speaker": "김해솔", "face": "smile", "text": "엄마가 고등어니까 얘는 멸치 어때요? 아저씨가 지어도 돼요."},
		],
		"after_lines": [
			{"speaker": "김해솔", "face": "smile", "text": "{pet}! 너 이제 사장님 고양이다. 낚시 갈 때 꼭 데려가요. 고등어도 물고기 있는 데를 귀신같이 알아요."},
			{"speaker": "", "text": "{pet|이/가} 식구가 됐어요. 낚시할 때 입질이 빨라져요. 수첩 펫 탭에서 하루 한 번 쓰다듬어 주면 정이 들어요."},
		],
	},
	{
		"id": "pet_gull", "note": "만수 할아버지가 돌보던 갈매기 끼룩이가 우리 가게 지붕에 자리를 잡았다.", "place": "breakwater", "day": 9,
		"needs": ["learned_tide_talk"], "time": [6 * 60, 17 * 60],
		"set": ["pet_gull"],
		"lines": [
			{"speaker": "", "text": "방파제 끝 만수 할아버지 옆에 갈매기 한 마리가 서 있다. 한쪽 날개에 헝겊이 감겨 있다."},
			{"speaker": "박만수", "text": "낚싯줄에 감겨 있던 놈이다. 풀어 줬더니 보름째 내 옆을 안 떠난다."},
			{"speaker": "{player}", "text": "이제 날 수는 있어요?"},
			{"speaker": "박만수", "face": "smile", "text": "날기는 벌써 난다. 근데 날아가질 않아. 밥 얻어먹는 맛을 알아 뿌렀다."},
			{"speaker": "박만수", "text": "니 가게 지붕에 데려다 놔라. 저놈이 끼룩끼룩 울믄 동네 사람들이 다 쳐다본다. 손님 부르는 데는 그만이다."},
			{"speaker": "", "text": "갈매기가 고개를 갸웃하더니 {shop} 쪽으로 먼저 날아간다."},
			{"speaker": "", "text": "끼룩이가 식구가 됐어요. 저녁 장사에 손님을 더 불러 모아요."},
		],
	},
	{
		"id": "pet_dog", "note": "순덕 할머니가 백구를 주셨다. 이제 텃밭은 백구가 지킨다.", "place": "grandma", "day": 1,
		"needs": ["coop_open"],
		"set": ["pet_dog"],
		"lines": [
			{"speaker": "", "text": "순덕 할머니 마당에서 하얀 강아지 한 마리가 꼬리를 흔들며 달려 나온다."},
			{"speaker": "최순덕", "face": "smile", "text": "왔나. 우리 누렁이가 새끼를 낳았는데 이놈이 제일 똘똘하다."},
			{"speaker": "최순덕", "text": "닭장도 생겼으니 밭 지킬 놈이 하나 있어야 안 되겠나. 밤마다 고라니가 내려와서 밭을 다 헤집는다."},
			{"speaker": "{player}", "face": "smile", "text": "저 주시는 거예요?"},
			{"speaker": "최순덕", "face": "smile", "text": "우리 강아지가 강아지를 데려가네. 이름은 백구다. 우리 집 개는 다 백구였다."},
			{"speaker": "", "text": "백구가 식구가 됐어요. 텃밭을 지켜서 거둘 때 더 많이 나와요."},
		],
	},
	{
		"id": "pet_otter", "note": "연구소에서 돌보던 새끼 수달 보리를 가게 뒷마당에 데려왔다.", "place": "lab", "day": 1,
		"needs": ["met_seoyun"], "time": [9 * 60, 18 * 60],
		"set": ["pet_otter"],
		"lines": [
			{"speaker": "", "text": "연구소 뒤 수조에서 갈색 털뭉치가 첨벙거린다. 작은 수달이다."},
			{"speaker": "한서윤", "text": "그물에 걸려 있던 새끼 수달이에요. 다 나았는데 사람 손을 너무 타서 바다로 못 보내요."},
			{"speaker": "한서윤", "face": "sad", "text": "여기 두면 결국 연구 대상이 되고요. 저는 그게 싫어요."},
			{"speaker": "{player}", "text": "우리 가게 뒷마당에 큰 고무 대야가 하나 있는데요."},
			{"speaker": "한서윤", "face": "smile", "text": "정말요? 보리는 생선 손질하는 걸 엄청 좋아해요. 비늘 벗길 때 옆에서 꼭 구경해요."},
			{"speaker": "", "text": "보리가 식구가 됐어요. 세라 옆에서 생선을 건네줘서 굽는 시간이 줄어요."},
		],
	},
]


static func info(id: String) -> Dictionary:
	return PETS.get(id, {})


static func has_pet(flags: Dictionary, id: String) -> bool:
	return flags.get("pet_" + id, false)


## 데려온 펫 id들 (ORDER 순서)
static func owned(flags: Dictionary) -> Array:
	return ORDER.filter(func(id): return has_pet(flags, id))


## 펫 이름. 고양이는 플레이어가 지은 이름
static func name_of(gs: Object, id: String) -> String:
	if id == "cat":
		return str(gs.pet_name)
	return str(info(id).get("name", ""))


static func bond(gs: Object, id: String) -> int:
	return int(gs.pets.get(id, 0))


## 정에 따른 단계 (1~MAX_LEVEL). 데려오지 않았으면 0
static func level(gs: Object, id: String) -> int:
	if not has_pet(gs.flags, id):
		return 0
	var lv := 0
	for s in BOND_STEPS:
		if bond(gs, id) >= int(s):
			lv += 1
	return mini(lv, MAX_LEVEL)


## 다음 단계까지 남은 정. 다 올랐으면 0
static func bond_to_next(gs: Object, id: String) -> int:
	var lv := level(gs, id)
	if lv <= 0 or lv >= MAX_LEVEL:
		return 0
	return int(BOND_STEPS[lv]) - bond(gs, id)


## 그 펫의 지금 효과 수치. 데려오지 않았으면 0
static func power(gs: Object, id: String) -> int:
	var lv := level(gs, id)
	if lv <= 0:
		return 0
	return int(info(id).power[lv - 1])


## 효과 한 줄 (수첩)
static func power_text(gs: Object, id: String) -> String:
	var p := power(gs, id)
	if p <= 0:
		p = int(info(id).power[0])
	return str(info(id).power_text) % p


static func petted_today(gs: Object, id: String) -> bool:
	return int(gs.pet_day.get(id, 0)) == int(gs.day)


## 하루 한 번 쓰다듬는다. 문제가 없으면 빈 문자열, 있으면 안내 문구
static func pet(gs: Object, id: String) -> String:
	if not has_pet(gs.flags, id):
		return "아직 만나지 못했어요."
	if petted_today(gs, id):
		return "오늘은 벌써 쓰다듬어 줬어요."
	var before := level(gs, id)
	gs.pets[id] = bond(gs, id) + 1
	gs.pet_day[id] = int(gs.day)
	if level(gs, id) > before:
		gs.note("%s 나를 보면 먼저 달려온다. 정이 많이 들었다." % Josa.attach(name_of(gs, id), "이/가"), 2)
	return ""


# ─── 효과 ───────────────────────────────────────────

## 낚시: 고양이가 물고기 모인 쪽을 먼저 알아 입질이 빨라진다 (KitDB.apply 다음에 부른다)
static func apply_fishing(logic, gs: Object) -> void:
	logic.bite_mult *= 1.0 + power(gs, "cat") / 100.0


## 영업: 수달이 생선을 건네줘서 굽는 시간이 준다 (KitchenDB.apply 다음에 부른다)
static func apply_service(logic, gs: Object) -> void:
	logic.cook_mult *= 1.0 - power(gs, "otter") / 100.0


## 영업: 갈매기가 지붕에서 울어 더 오는 손님 수 (외지 손님처럼 마지막 몰림에 온다)
static func extra_guests(gs: Object) -> int:
	return power(gs, "gull")


## 텃밭: 강아지가 밭을 지켜 이랑마다 더 나오는 수
static func harvest_bonus(gs: Object) -> int:
	return power(gs, "dog")
