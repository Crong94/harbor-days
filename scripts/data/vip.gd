class_name Vip
extends RefCounted
## 특별 손님(VIP) 예약 (2026-12-03 사용자):
##   "VIP 방문은 매일 나오는 게 아니라 특별 이벤트로 이야기가 나오고, 어떤 음식을 먹고 싶은지 미리 알아야 재료를 구할 수 있으니
##    최소 3일 전에 방문 이야기가 나오고, 처음엔 마을 주민, 명성이 올라가면 외부 손님이 오는 것도 재밌을 거 같아"
##
## 흐름
##   1) 예고: 방문 LEAD일 전 아침, 그 사람이 직접 찾아오거나(마을 사람) 가게로 전화가 온다(외부 손님). 지도에서 이야기로 보여 준다
##   2) 준비: 바라는 것 세 가지(생선, 요리 갈래, 어떤 놈)를 미리 말해 준다. 하루 서랍 "오늘 부탁"에 D-n으로 남는다
##   3) 방문: 그날 저녁 영업에 문 열자마자 온다. 대접 채점은 SpecialGuest.score 그대로
##   4) 다음 예고는 방문 뒤 GAP일쯤. 가게 문 쪽지(Orders)는 날마다 따로 나오고 그 사람이 저녁에 오지는 않는다
## 누가 오나: 처음엔 만난 마을 사람(Orders.CUSTOMERS). 평판이 OUTSIDERS의 rep를 넘고 마을 VIP를 OUTSIDER_AFTER번 대접한 뒤로는
##   외부 손님이 섞여 온다 (OUTSIDER_CHANCE).
## 보관: flags["vip_plan"] = {day, name, fish, style, trait, told}, flags["vip_served"] 대접한 수, flags["vip_next"] 다음 예고 날, flags["vip_last"] 최근 손님들
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

const LEAD := 3 # 예고하고 며칠 뒤에 오나
const FIRST_ANNOUNCE := 3 # 첫 예고 날 (첫 손님 다음 날은 마을 인사로 바쁘다)
const GAP := [2, 3] # 방문하고 며칠 뒤에 다음 예고가 나오나 [최소, 최대]
const OUTSIDER_AFTER := 3
const OUTSIDER_CHANCE := 0.5

## 외부 손님. rep: 이 평판부터 온다. why: 왜 오는지(예고 때). react: 별 3, 2, 1 (Orders.customer와 같은 꼴)
## 일러스트는 portrait/<art>_*.png (docs/그림_요청_목록.md). 그림이 오기 전엔 대화창에 얼굴 없이 나온다
const OUTSIDERS := [
	{"name": "도윤재", "call": "윤재 사장님", "art": "yunjae", "rep": 60,
		"who": "부산 횟집 사장", "occasion": "물빛울포 볼락이 좋다는 소문을 들었어요. 직접 맛보고 거래할지 정하려고요.",
		"react": ["이 정도면 우리 가게에 바로 올려도 되겠어요. 거래 얘기 좀 합시다.", "괜찮네요. 다음엔 더 기대할게요.", "음, 물건은 좋은데 아직 손이 덜 풀렸네요."]},
	{"name": "강미숙", "call": "강 과장님", "art": "misuk", "rep": 90,
		"who": "군청 관광과 과장", "occasion": "가을 축제에 낼 마을 음식을 찾고 있어요. 이장님이 여기를 추천하셨어요.",
		"react": ["이거예요. 축제 안내지에 꼭 넣을게요.", "맛있네요. 회의 때 말씀드려 볼게요.", "잘 먹었습니다. 조금 더 둘러보고 정할게요."]},
	{"name": "나하늘", "call": "하늘 씨", "art": "haneul", "rep": 120,
		"who": "여행 먹방 유튜버", "occasion": "남해 숨은 맛집 편을 찍고 있어요. 카메라 하나만 켜 둬도 될까요?",
		"react": ["와, 이건 썸네일감이에요. 구독자들 난리 나겠어요.", "맛있어요! 편집 잘해서 올릴게요.", "음... 오늘은 그냥 풍경 위주로 찍을게요."]},
	{"name": "표정숙", "call": "표 선생님", "art": "jeongsuk", "rep": 160,
		"who": "음식 칼럼니스트", "occasion": "신문에 바닷가 작은 식당 이야기를 쓰려고 해요. 이름은 미리 말하지 않을게요.",
		"react": ["오랜만에 쓸 말이 많은 접시네요.", "성실한 맛이에요. 한 줄은 쓸 수 있겠어요.", "아직은 칼럼에 쓰기엔 이르네요."]},
]

## 마을 사람이 찾아와서 하는 말 (예고). 표에 없으면 DEFAULT_VISIT
const VISIT := {
	"최순덕": "사흘 뒤에 부산 사는 아들네가 내려온다는구먼. {shop}에서 저녁 한 끼 먹이고 싶은디.",
	"박만수": "사흘 뒤에 옛날 배 타던 놈들이 온다. 니 가게서 한잔할란다.",
	"이준호": "형, 사흘 뒤에 낚시 동호회 회장님이 오세요. 형네 가게로 모셔도 돼요?",
	"문경자": "사흘 뒤엔 가게 문 일찍 닫을란다. 남이 해 주는 밥 한번 먹어 보자.",
	"김복자": "사흘 뒤엔 우리 가게 쉬는 날이다. 니가 얼마나 늘었나 보러 갈란다.",
	"오용팔": "사흘 뒤에 도시 중매인들 접대가 있다. 니 가게서 하자.",
	"정태식": "사흘 뒤에 마을 회의가 있는데요, 끝나고 사장님 가게에서 식사하려고요.",
	"김해솔": "아저씨! 사흘 뒤에 할머니 밥집 쉬는 날이에요. 할머니 모시고 갈게요!",
}
const DEFAULT_VISIT := "사흘 뒤 저녁에 가게로 갈게. 미리 말해 두는 거여."


static func outsider(name: String) -> Dictionary:
	for o in OUTSIDERS:
		if o.name == name:
			return o
	return {}


static func is_outsider(name: String) -> bool:
	return not outsider(name).is_empty()


## 말투 (SpecialGuest.tone이 표에 없을 때 묻는다). 외부 손님은 모두 존댓말
static func tone_of(name: String) -> String:
	return "polite" if is_outsider(name) else "elder"


static func plan(gs: Object) -> Dictionary:
	return gs.flags.get("vip_plan", {})


## 그날 오는 VIP. 없으면 빈 Dictionary
static func on_day(flags: Dictionary, day: int) -> Dictionary:
	var p: Dictionary = flags.get("vip_plan", {})
	return p if not p.is_empty() and int(p.day) == day else {}


## 방문까지 남은 날 (예약이 없으면 -1)
static func days_left(gs: Object) -> int:
	var p := plan(gs)
	return -1 if p.is_empty() else int(p.day) - int(gs.day)


## 하루가 시작될 때(지도에 올 때마다 불러도 된다): 지난 방문을 정리하고, 예고할 날이면 새 예약을 만든다.
## 새 예약을 만들면 true
static func sync(gs: Object) -> bool:
	var f: Dictionary = gs.flags
	if not f.get("first_guest_done", false):
		return false
	var day: int = gs.day
	var p: Dictionary = f.get("vip_plan", {})
	if not p.is_empty() and int(p.day) < day:
		# 지난 방문: 대접 수를 세고 다음 예고 날을 잡는다
		f["vip_served"] = int(f.get("vip_served", 0)) + 1
		var last: Array = f.get("vip_last", [])
		last.append(p.name)
		f["vip_last"] = last.slice(maxi(0, last.size() - 2))
		var rng := _rng("vip간격", int(p.day))
		f["vip_next"] = int(p.day) + rng.randi_range(GAP[0], GAP[1])
		f.erase("vip_plan")
		p = {}
	if not p.is_empty():
		return false
	if day < int(f.get("vip_next", FIRST_ANNOUNCE)):
		return false
	var name := pick(gs)
	if name.is_empty():
		return false
	f["vip_plan"] = make_plan(gs, name, day + LEAD)
	return true


## 누가 올지. 최근 두 손님은 빼고 고른다
static func pick(gs: Object) -> String:
	var f: Dictionary = gs.flags
	var day: int = gs.day
	var last: Array = f.get("vip_last", [])
	var rng := _rng("vip손님", day)
	var outs := OUTSIDERS.filter(func(o): return int(gs.reputation) >= int(o.rep) and not o.name in last)
	if int(f.get("vip_served", 0)) >= OUTSIDER_AFTER and not outs.is_empty() and rng.randf() < OUTSIDER_CHANCE:
		return outs[rng.randi() % outs.size()].name
	var town := Orders.customers_met(f).filter(func(c): return not c.name in last)
	if town.is_empty():
		town = Orders.customers_met(f)
	if town.is_empty():
		return ""
	return town[rng.randi() % town.size()].name


## 예약 하나: 바라는 생선, 요리 갈래, 어떤 놈. 갈래는 예고하는 날 메뉴판에 오른 것 안에서 (SpecialGuest.styles_ok)
static func make_plan(gs: Object, name: String, visit_day: int) -> Dictionary:
	var rng := _rng("vip바람-" + name, visit_day)
	var month := int(Calendar.date(visit_day).month)
	var pool := Orders.POOL.filter(func(q): return FishDB.season_mult(q[0], month) >= 0.3 and not FishDB.is_closed(q[0], month))
	if pool.is_empty():
		pool = [["bolak", 1]]
	var fish: String = pool[rng.randi() % pool.size()][0]
	var styles := SpecialGuest.styles_ok(gs.flags, fish)
	var style: String = styles[rng.randi() % styles.size()]
	var kind: String = SpecialGuest.TRAITS.keys()[rng.randi() % SpecialGuest.TRAITS.size()]
	return {"day": visit_day, "name": name, "fish": fish, "style": style, "trait": kind, "told": false}


## 대접 채점용 바람 (SpecialGuest.score에 넣는 꼴). 방문 날 손님이 다시 짚어 주는 말 세 줄도 붙인다
static func want(p: Dictionary) -> Dictionary:
	var th: Dictionary = SpecialGuest.TONE_HINTS.get(SpecialGuest.tone(p.name), {})
	var st_hints: Array = th.get(p.style, SpecialGuest.STYLES[p.style].hints)
	var tr_hints: Array = th.get(p.trait, SpecialGuest.TRAITS[p.trait].hints)
	return {
		"fish": p.fish, "style": p.style, "trait": p.trait,
		"hints": [str(th.get("fish", "%s 생각이 나서 왔어.")) % FishDB.get_fish(p.fish).name, st_hints[0], tr_hints[0]],
	}


## 무엇을 준비하면 되는지 한 줄. 예: "볼락 · 국물 요리 · 큼직한 놈"
static func need_text(p: Dictionary) -> String:
	return "%s · %s 요리 · %s" % [FishDB.get_fish(p.fish).name, SpecialGuest.STYLES[p.style].name, TRAIT_NAME[p.trait]]


## 예고 때 바라는 것을 말하는 투 [요리 한 줄, 어떤 놈]
const DISH_WORD := {"soup": "매운탕", "grill": "구이", "fry": "튀김", "braise": "조림", "raw": "회"}
const WISH := {
	"elder": ["그날은 %s 먹고 싶구먼.", {"live": "살아 있는 활어로 해 줘. 수조에 살려 두든지.", "fresh": "숙성 말고 선어 이상으로 부탁하자.", "big": "큼직한 놈으로 부탁하자.", "small": "자잘한 놈이 먹기 좋더라."}],
	"polite": ["그날은 %s 먹고 싶어요.", {"live": "살아 있는 활어로 부탁드려요.", "fresh": "숙성 말고 선어 이상으로 부탁드려요.", "big": "큼직한 걸로 부탁드려요.", "small": "작고 야들야들한 걸로 부탁드려요."}],
	"kid": ["저는 %s 먹고 싶어요!", {"live": "살아서 헤엄치던 거요!", "fresh": "오래된 거 말고 싱싱한 걸로요!", "big": "제일 큰 걸로요!", "small": "작은 거요. 큰 건 다 못 먹어요."}],
}
## 리마인드에서 고기 바람을 말하는 꼴 ("고기는 ~")
const TRAIT_WORD := {"live": "살아 있는 활어로요", "fresh": "숙성 말고 선어 이상으로요", "big": "큼직한 걸로요", "small": "자잘한 걸로요"}
const TRAIT_NAME := {"live": "활어", "fresh": "선어 이상", "big": "큼직한 놈", "small": "자잘한 놈"}


## 예고 이야기 (지도 대화창). 마을 사람은 직접 찾아오고, 외부 손님은 가게로 전화가 온다
static func announce_lines(p: Dictionary) -> Array:
	var lines: Array = []
	var name: String = p.name
	var o := outsider(name)
	if o.is_empty():
		lines.append({"speaker": "", "text": "%s 가게 앞으로 찾아왔다." % Josa.attach(Orders.call_name(name), "이/가")})
		lines.append({"speaker": name, "text": VISIT.get(name, DEFAULT_VISIT)})
	else:
		lines.append({"speaker": "", "text": "가게 전화가 울렸다. %s %s 했다." % [o.who, Josa.attach(name, "이라고/라고")]})
		lines.append({"speaker": name, "text": o.occasion})
		lines.append({"speaker": name, "text": "사흘 뒤 저녁에 찾아가도 될까요?"})
	var tn := SpecialGuest.tone(name)
	var dish := Josa.attach("%s %s" % [FishDB.get_fish(p.fish).name, DISH_WORD[p.style]], "이/가")
	lines.append({"speaker": name, "text": WISH[tn][0] % dish})
	lines.append({"speaker": name, "text": WISH[tn][1][p.trait]})
	lines.append({"speaker": "", "text": "특별 손님 예약 · %s · %s" % [Calendar.text(int(p.day)), need_text(p)]})
	return lines


## 예고를 보여 줬다고 적는다
static func mark_told(gs: Object) -> void:
	var p := plan(gs)
	if not p.is_empty():
		p["told"] = true
		gs.flags["vip_plan"] = p


## 방문 날 바람에 맞는 생선 (수조와 아이스박스에서 찾는다). 없으면 빈 Dictionary
## 방문 전날이면 오늘 밤을 못 넘기는 고기는 빼고, 상태는 방문 날 기준으로 본다 (오늘 잡은 활어는 내일 선어)
static func ready_fish(gs: Object) -> Dictionary:
	var p := plan(gs)
	if p.is_empty():
		return {}
	var visit := int(p.day)
	var best := {}
	for e in gs.tank + gs.inventory:
		if e.id != p.fish:
			continue
		if visit > int(gs.day) and not e.get("alive", false) and int(gs.day) - int(e.get("day", gs.day)) >= 1:
			continue
		if not SpecialGuest.trait_ok(p.trait, e, visit):
			continue
		if best.is_empty() or Freshness.of(e, visit) > Freshness.of(best, visit):
			best = e
	return best


## 리마인드 (12-08 사용자: "특별 손님 리마인드 만들어 줘"). 방문 전날과 당일 아침, 지도에서 세라가 한 번 짚어 준다.
## 보여 줄 게 없으면 빈 배열. 보여 줬으면 mark_reminded
static func remind_lines(gs: Object) -> Array:
	var p := plan(gs)
	if p.is_empty() or not p.get("told", false):
		return []
	var left := int(p.day) - int(gs.day)
	if left < 0 or left > 1 or int(gs.flags.get("vip_remind", -1)) == int(gs.day):
		return []
	var who := Orders.call_name(p.name)
	var dish := "%s %s" % [FishDB.get_fish(p.fish).name, DISH_WORD[p.style]]
	var lines: Array = []
	if left == 1:
		lines.append({"speaker": "최세라", "text": "사장님, 내일 저녁에 %s 오시는 거 잊지 않으셨죠?" % who})
	else:
		lines.append({"speaker": "최세라", "text": "오늘 저녁 첫 손님은 %s. 문 열자마자 오신대요." % Josa.attach(who, "이에요/예요")})
	lines.append({"speaker": "최세라", "text": "%s 드시고 싶다고 하셨어요. 고기는 %s." % [Josa.attach(dish, "을/를"), TRAIT_WORD[p.trait]]})
	lines.append({"speaker": "최세라", "text": ready_text(gs)})
	return lines


## 준비 상태 한 줄 (세라 말투)
static func ready_text(gs: Object) -> String:
	var p := plan(gs)
	var fname: String = FishDB.get_fish(p.fish).name
	var e := ready_fish(gs)
	if not e.is_empty():
		var where := "수조" if e.get("alive", false) else "아이스박스"
		return "%s에 딱 맞는 %s %.0fcm가 있어요. 그대로 두면 돼요." % [where, fname, float(e.size)]
	if p.trait == "live":
		if int(gs.tank_level) > 0 and int(p.day) > int(gs.day):
			return "활어는 수조에 살려 둬야 해요. 오늘 %s 잡으면 바로 수조에 넣어요." % Josa.attach(fname, "을/를")
		return "활어는 그날 잡은 것이나 수조 고기뿐이에요. 오늘 낚시에서 %s 꼭 잡아 와요." % Josa.attach(fname, "을/를")
	return "아직 맞는 %s 없어요. 낚시에서 한 마리 잡아 와요." % Josa.attach(fname, "이/가")


static func mark_reminded(gs: Object) -> void:
	gs.flags["vip_remind"] = int(gs.day)


## 하루 서랍 "오늘 부탁" 줄 (Quests.daily_quests). 예약이 없으면 빈 Dictionary
static func quest_row(gs: Object) -> Dictionary:
	var p := plan(gs)
	if p.is_empty() or not p.get("told", false):
		return {}
	var left := int(p.day) - int(gs.day)
	return {"who": Orders.call_name(p.name), "why": outsider(p.name).get("occasion", VISIT.get(p.name, DEFAULT_VISIT)),
		"goal": "특별 손님 준비 · " + need_text(p), "progress": "오늘 저녁" if left <= 0 else "D-%d" % left,
		"target": "shop" if left <= 0 else "breakwater"}


static func _rng(tag: String, day: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s-%d" % [tag, day])
	return rng
