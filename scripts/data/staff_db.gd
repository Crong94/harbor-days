class_name StaffDB
extends RefCounted
## 식당 알바 (2026-11-11 사용자: 한 번 뽑으면 계속 나오고, 역할을 맡긴다).
## 2026-11-16 사용자: 요리는 처음부터 다른 인물이 전담한다. 요리사 최세라(순덕 손녀)는 알바가 아니라 COOK (일당 없음).
## 2026-12-01 사용자: 주인공은 요리하지 않는다. 대신 알바 시스템을 제대로, 뽑을 수 있는 사람을 늘린다.
##   알바는 다섯 명, 역할마다 한 명. 알바 자리는 평판에 따라 하나에서 둘까지 (slots). 다섯 중 둘을 고르는 조합이 재미다.
##   12-01 사용자: 최대 두 명. 셋이면 걷는 알바가 홀 일을 거의 다 해서 주인공이 할 일이 없어진다.
##   일한 날이 쌓이면 솜씨가 오른다 (level 1~3, LEVEL_DAYS). 솜씨가 오르면 하는 일이 좋아진다 (effect).
##   역할이 하는 일 (DiningLogic.apply_staff):
##     serve 서빙: 픽업대에 오래 놓인 접시를 나른다 (주인공이 놓친 접시를 받쳐 준다)
##     host 안내: 문 앞에서 맞이한다. 손님이 더 오래 참는다
##     order 주문: 오래 기다린 손님 주문을 대신 받는다
##     kitchen 주방 보조: 세라 옆에서 손질한다. 굽기가 빨라진다
##     clean 정리: 빈 그릇을 치운다
## 뽑은 알바: GameState.staff {역할: 알바 id}. 일한 날: GameState.staff_days {알바 id: 날 수}.
## 일당은 가게를 연 날 영업이 끝날 때 나간다. 12-01 헤드리스로 잰 하루 도움(보통 사람 매출 +200~3,700원,
## 느린 사람 +800~5,200원)과 하트(평판)를 보고 정했다. 잘하는 사람에게는 본전 조금 아래, 느린 사람에게는 이득이다.
## 그림: 여울은 여울 레포에서 가져와 우리 화풍으로 다시 받았다. 새 알바(지우, 태민, 은비, 봉희)는 그림 세션이 받는다
##   (staff/<id>_portrait, _sd_walk 8칸, _sd_react 3칸, _sd_work 4칸). 그림이 없으면 이름표로 대신한다.

const ROLES := {"serve": "서빙", "host": "안내", "order": "주문", "kitchen": "주방 보조", "clean": "정리"}
## 역할마다 홀에서 걸어 다니는가 (안내와 주방 보조는 제자리에 있다)
const WALKERS := ["serve", "order", "clean"]

## 알바 자리: 평판이 이만큼 되면 [1, 2]자리 (최대 두 명)
const SLOT_REP := [0, 60]
## 솜씨: 일한 날이 이만큼 되면 [1, 2, 3]단계
const LEVEL_DAYS := [0, 5, 15]

## unlock: {"rep": 평판, "day": 날, "met": 만난 깃발, "friend": [이름, 하트]}. 다 맞아야 뽑을 수 있다
## effect: 단계(1~3)마다 값. 무엇인지는 역할마다 다르다 (effect_text)
const LIST := {
	"yeoul": {"name": "여울", "role": "serve", "wage": 6000,
		"desc": "손님 응대가 몸에 밴 알바생이에요. 픽업대에 남아 있는 접시를 손님 자리까지 날라 줘요.",
		"art": "staff/yeoul_stand", "walk": ["staff/yeoul_walk_1", "staff/yeoul_walk_2"], "serve_art": "staff/yeoul_serve",
		"portrait": "staff/yeoul_portrait",
		# 우리 SD 화풍 (11-12 그림 세션): 걷기 8칸(빈 쟁반), 반응 3칸(대기, 쟁반 내밀기, 인사)
		"sd_walk": "staff/yeoul_sd_walk", "sd_react": "staff/yeoul_sd_react",
		"unlock": {}, "effect": [2.5, 1.8, 1.2]}, # 접시가 픽업대에 이만큼(초) 놓여 있으면 나른다
	"bonghui": {"name": "봉희 이모", "role": "clean", "wage": 3000,
		"desc": "손이 크고 푸근한 동네 이모예요. 손님이 떠난 자리를 바로 치워 줘요.",
		"art": "staff/bonghui_portrait", "portrait": "staff/bonghui_portrait",
		"sd_walk": "staff/bonghui_sd_walk", "sd_react": "staff/bonghui_sd_react", "sd_work": "staff/bonghui_sd_work",
		"unlock": {"day": 3}, "effect": [1.5, 0.8, 0.3]}, # 손님이 가고 이만큼(초) 뒤에 치우러 간다
	"jiwoo": {"name": "지우", "role": "host", "wage": 5000,
		"desc": "등대민박에 머무는 일러스트레이터예요. 문 앞에서 손님을 맞이해 기다리는 손님들의 마음을 누그러뜨려요.",
		"art": "staff/jiwoo_portrait", "portrait": "portrait/jiwoo_normal",
		"sd_walk": "staff/jiwoo_sd_walk", "sd_react": "staff/jiwoo_sd_react", "sd_work": "staff/jiwoo_sd_work",
		"unlock": {"met": "met_jiwoo", "friend": ["서지우", 1]}, "effect": [1.12, 1.18, 1.25]}, # 손님 참을성 배수
	"taemin": {"name": "태민", "role": "order", "wage": 5000,
		"desc": "동백호 선장님 아들이에요. 눈치가 빨라서 일손이 모자랄 때 손님 주문을 대신 받아 줘요.",
		"art": "staff/taemin_portrait", "portrait": "staff/taemin_portrait",
		"sd_walk": "staff/taemin_sd_walk", "sd_react": "staff/taemin_sd_react", "sd_work": "staff/taemin_sd_work",
		"unlock": {"rep": 40}, "effect": [4.5, 3.5, 2.5]}, # 손님이 앉고 이만큼(초) 주문을 못 받으면 받으러 간다
	"eunbi": {"name": "은비", "role": "kitchen", "wage": 6000,
		"desc": "수산고 조리과를 나온 손 빠른 막내예요. 세라 옆에서 생선을 미리 손질해 두어 요리가 빨리 나와요.",
		"art": "staff/eunbi_portrait", "portrait": "staff/eunbi_portrait",
		"sd_walk": "staff/eunbi_sd_walk", "sd_react": "staff/eunbi_sd_react", "sd_work": "staff/eunbi_sd_work",
		"unlock": {"rep": 120}, "effect": [0.85, 0.78, 0.7]}, # 굽는 시간 배수
}


## 요리사 (둘째 날부터 늘 주방에 있다. Story sera_arrives)
## 걷기 8칸(1·2 앞, 3·4 뒤, 5~8 오른쪽 옆), 반응 3칸(서 있기, 만족 엄지 척, 곤란)
## 세라 시트 v2 (11-19 그림 세션): 4열 2줄 격자, 칸 384x512. 조리 1 올리기 2 뒤집기 3·4 팬 흔들기 5 소금 6 담기 7 내밀기 8 기다리기
const COOK := {"id": "sera", "name": "세라", "full": "최세라", "sd_cook": "staff/sera_sd_cook_v2",
	"sd_walk": "staff/sera_sd_walk_v2", "sd_react": "staff/sera_sd_react", "grid": true}


static func get_staff(id: String) -> Dictionary:
	return LIST.get(id, {})


## 그 역할을 맡은 알바 id (없으면 빈 문자열)
static func in_role(staff: Dictionary, role: String) -> String:
	var id := str(staff.get(role, ""))
	return id if LIST.has(id) else ""


static func is_hired(staff: Dictionary, id: String) -> bool:
	return staff.values().has(id)


## 뽑은 알바 수 (예전 저장의 "kitchen": "sera"처럼 LIST에 없는 것은 세지 않는다)
static func count(staff: Dictionary) -> int:
	return staff.values().filter(func(id): return LIST.has(str(id))).size()


## 알바 자리 수 (평판)
static func slots(reputation: int) -> int:
	var n := 0
	for r in SLOT_REP:
		if reputation >= int(r):
			n += 1
	return n


## 다음 자리가 열리는 평판 (다 열렸으면 -1)
static func next_slot_rep(reputation: int) -> int:
	for r in SLOT_REP:
		if reputation < int(r):
			return int(r)
	return -1


## 뽑을 수 있는 사람인가 (조건을 다 채웠나). gs는 GameState (reputation, day, flags, friendship)
static func unlocked(gs: Object, id: String) -> bool:
	return lock_reason(gs, id).is_empty()


## 아직 못 뽑는 까닭 한 줄 (뽑을 수 있으면 빈 문자열)
static func lock_reason(gs: Object, id: String) -> String:
	var u: Dictionary = get_staff(id).get("unlock", {})
	if u.has("day") and int(gs.day) < int(u.day):
		return "%d일째부터\n일할 수 있어요" % int(u.day)
	if u.has("met") and not gs.flags.get(u.met, false):
		return "아직 만나지\n않았어요"
	if u.has("friend"):
		var who: String = u.friend[0]
		if Friends.hearts(Friends.points(gs, who)) < int(u.friend[1]):
			return "%s\n더 가까워져야 해요" % Josa.attach(Friends.person(who).get("call", who), "과/와")
	if u.has("rep") and int(gs.reputation) < int(u.rep):
		return "평판 %d\n이상" % int(u.rep)
	return ""


## 뽑기. 그 알바의 역할 자리에 앉힌다. 자리가 꽉 찼으면 못 뽑는다 (같은 역할을 바꾸는 건 된다)
static func hire(staff: Dictionary, id: String, slot_count := 99) -> bool:
	var s := get_staff(id)
	if s.is_empty():
		return false
	if in_role(staff, s.role) == "" and count(staff) >= slot_count:
		return false
	staff[s.role] = id
	return true


static func fire(staff: Dictionary, id: String) -> void:
	for role in staff.keys():
		if staff[role] == id:
			staff.erase(role)


## 하루 일당 합
static func wages(staff: Dictionary) -> int:
	var n := 0
	for role in staff:
		n += int(get_staff(staff[role]).get("wage", 0))
	return n


## 솜씨 단계 (1~3)
static func level(days: int) -> int:
	var n := 0
	for d in LEVEL_DAYS:
		if days >= int(d):
			n += 1
	return n


## 그 알바의 지금 단계 효과 값
static func effect(id: String, lv: int) -> float:
	var e: Array = get_staff(id).get("effect", [0.0])
	return float(e[clampi(lv, 1, e.size()) - 1])


## 하는 일 한 줄 (단계 효과를 숫자로)
static func effect_text(id: String, lv: int) -> String:
	var v := effect(id, lv)
	match get_staff(id).get("role", ""):
		"serve":
			return "%.1f초 넘게 남은 접시를 날라요" % v
		"host":
			return "손님이 %d%% 더 오래 기다려 줘요" % int(roundf((v - 1.0) * 100.0))
		"order":
			return "%.1f초 넘게 기다리면 주문을 받아요" % v
		"kitchen":
			return "요리 시간을 %d%% 줄여요" % int(roundf((1.0 - v) * 100.0))
		"clean":
			return "빈자리를 %.1f초 만에 치워요" % v
	return ""


## 다음 단계까지 남은 날 (다 올랐으면 -1)
static func days_to_next(days: int) -> int:
	for d in LEVEL_DAYS:
		if days < int(d):
			return int(d) - days
	return -1


## 오늘 영업에 나온 알바 {역할: {"id", "level"}}. staff_days는 GameState.staff_days
static func crew(staff: Dictionary, staff_days: Dictionary) -> Dictionary:
	var out := {}
	for role in staff:
		var id := in_role(staff, role)
		if id != "":
			out[role] = {"id": id, "level": level(int(staff_days.get(id, 0)))}
	return out
