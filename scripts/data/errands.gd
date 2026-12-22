class_name Errands
extends RefCounted
## 마을 사람 부탁 (서브퀘스트, 11-26 사용자: 마을과 장터에서 NPC에게 말을 걸면 서브퀘스트를 받았으면).
##
## - 지도에서 걷는 주민을 누르거나, 장소 창의 사람 카드에서 "말 걸기"를 누르면 그 사람의 다음 부탁을 듣는다
## - 읍내 장터에는 장 보러 나온 마을 사람이 하루 한 명 있다 (market_visitor). 거기서도 부탁을 듣고 전할 수 있다
## - 한 사람에게 부탁은 한 번에 하나. 끝내면 다음 날부터 그 사람의 다음 부탁을 들을 수 있다
## - 물건(생선, 텃밭 채소, 달걀)을 갖고 그 사람을 만나면 "부탁 전하기"로 끝낸다. 돈과 친밀도를 받는다
## - 받은 부탁은 수첩의 이야기(Quests 서브)에 누가, 왜와 함께 보인다
## 보관: flags["er_<id>"] 1 받음, 2 끝냄 / flags["er_day_<이름>"] 마지막으로 받거나 끝낸 날
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

const FRIEND := 8 # 끝내면 오르는 친밀도
const REWARD_RATE := 1.25 # 보상 = 게시판 의뢰 값(Board.reward_of) × 이만큼

## 사람마다 차례로 듣는 부탁. need: [종류(fish, produce), id, 몇 개]. needs_flag: 이게 켜져야 나온다
const LIST := {
	# 순덕 할머니는 닭장으로 이어지는 〈할머니의 부탁〉(Coop.QUESTS)을 다 들어준 뒤부터 (12-03 사용자: 할머니 부탁이 두 개씩 나온다)
	"sundeok_jesa": {"who": "최순덕", "title": "아들네 오는 날", "need": ["fish", "bolak", 2], "needs_flag": "coop_open",
		"ask": ["부산 사는 아들네가 내려온다는구먼.", "볼락 두 마리만 구해 줄 수 있겄어? 지 아버지 닮아서 볼락을 좋아해."],
		"done": ["아이고 실하네. 아들이 좋아하겄다.", "이거 들고 가. 내 맘이여."]},
	"sundeok_kkakdugi": {"who": "최순덕", "title": "깍두기 담그기", "need": ["produce", "mu", 2], "needs_flag": "coop_open",
		"ask": ["무 두 개만 있으면 깍두기를 담글 텐데.", "텃밭 무가 그렇게 잘 컸다며?"],
		"done": ["이 무 때깔 좀 봐. {player} 몫도 한 통 담가 줄게."]},
	"mansu_anju": {"who": "박만수", "title": "저녁 술안주", "need": ["fish", "noraemi", 2],
		"ask": ["노래미 두 마리.", "저녁에 한잔할 거다. 바위틈 노래미가 맛이 좋지."],
		"done": ["...고맙다.", "니도 언제 한잔하러 와라."]},
	"mansu_gasi": {"who": "박만수", "title": "쏨뱅이 손질", "need": ["fish", "ssombaengi", 1],
		"ask": ["쏨뱅이 한 마리 잡아 와라.", "등가시 손질하는 법 보여 주마. 식당 하는 놈이 그것도 모르믄 안 된다."],
		"done": ["봐라. 가시는 이렇게 가위로 먼저 끊는 거다.", "이제 니 손으로 해 봐라."]},
	"junho_tank": {"who": "이준호", "title": "가게 수조 구경거리", "need": ["fish", "ssombaengi", 1],
		"ask": ["형, 부탁 하나만요.", "쏨뱅이 한 마리만 구해 주세요. 가게 수조에 넣어 두면 손님들이 신기해해요."],
		"done": ["우와 색 좋다! 형 최고예요.", "손님 오면 형이 잡은 거라고 자랑할게요."]},
	"junho_sandwich": {"who": "이준호", "title": "새벽 손님 간식", "need": ["produce", "egg", 3], "needs_flag": "coop_open",
		"ask": ["새벽 손님들한테 달걀 샌드위치를 팔아 볼까 해요.", "달걀 세 알만 구해 주실 수 있어요?"],
		"done": ["첫 개시는 형한테 드릴게요. 진짜로요."]},
	"gyeongja_daepa": {"who": "문경자", "title": "가게에 놓을 대파", "need": ["produce", "daepa", 3],
		"ask": ["대파 세 단만 가져와 봐.", "장 서기 전에 가게 앞에 좀 놓게. 값은 섭섭지 않게 쳐 주마."],
		"done": ["옳지. 이 정도면 오늘 장사 되겠다."]},
	"gyeongja_oesang": {"who": "문경자", "title": "장부 덮는 날", "need": ["fish", "bolak", 3],
		"ask": ["오늘은 장부 일찍 덮고 저녁을 제대로 먹을란다.", "볼락 세 마리만 구해 와라."],
		"done": ["실하네. 값은 바로 준다.", "니 이름은 내 장부에 적을 일이 없어서 좋다."]},
	"bokja_maeuntang": {"who": "김복자", "title": "점심 매운탕", "need": ["fish", "noraemi", 1],
		"ask": ["노래미 한 마리만 구해 온나.", "점심에 매운탕을 끓일라 카는데 고기가 똑 떨어졌다."],
		"done": ["하이고 싱싱하네. 점심 먹고 가라.", "니 몫은 따로 떠 놓으꾸마."]},
	"bokja_dadaegi": {"who": "김복자", "title": "다대기 고추", "need": ["produce", "gochu", 3],
		"ask": ["고추 세 개만 있으믄 다대기를 만들 낀데.", "읍내 고추는 맛이 영 밍밍하다."],
		"done": ["이 정도믄 한 달은 쓰겠다. 고맙다."]},
	"yongpal_city": {"who": "오용팔", "title": "도시 횟집 주문", "need": ["fish", "ureok", 1],
		"ask": ["도시 횟집에서 우럭을 찾는다.", "한 마리만 구해 와. 값은 제대로 쳐 줄게."],
		"done": ["오 물건 좋네.", "이런 건 도시 사람들이 먼저 알아봐."]},
	"yongpal_taste": {"who": "오용팔", "title": "경매 맛보기", "need": ["fish", "hakgongchi", 2],
		"ask": ["학공치 두 마리.", "새로 온 중매인들 맛보기로 회를 좀 떠 주려고."],
		"done": ["됐다. 니 덕에 장사 좀 되겠다."]},
	"taesik_gotjeori": {"who": "정태식", "title": "경로당 겉절이", "need": ["produce", "baechu", 1],
		"ask": ["사장님, 배추 한 통 구할 수 있을까요?", "경로당 어르신들 겉절이를 해 드리고 싶어서요."],
		"done": ["어르신들이 좋아하시겠어요.", "회의 때 사장님 칭찬 많이 해 둘게요."]},
	"taesik_hoeui": {"who": "정태식", "title": "마을 회의 생선구이", "need": ["fish", "bolak", 2],
		"ask": ["다음 마을 회의 때 생선구이를 내려고요.", "볼락 두 마리면 될 것 같아요."],
		"done": ["역시 사장님이에요. 회의가 짧아지겠네요."]},
	"haesol_diary": {"who": "김해솔", "title": "관찰 일기", "need": ["fish", "mangsang", 1],
		"ask": ["아저씨! 망상어 한 마리 보여 줄 수 있어요?", "알 말고 새끼를 낳는 물고기래요. 관찰 일기에 쓸 거예요."],
		"done": ["진짜 납작하다! 그려 놓고 바다에 놓아줄게요."]},
	"haesol_kkaennip": {"who": "김해솔", "title": "할머니 깻잎", "need": ["produce", "kkaennip", 2],
		"ask": ["할머니가 깻잎장아찌 담근대요.", "깻잎 두 묶음 있어요? 제가 심부름하는 거예요."],
		"done": ["할머니가 아저씨 주라고 한 통 남겨 둔대요!"]},
	"seoyun_sample": {"who": "한서윤", "title": "바위 고기 비교", "need": ["fish", "ssombaengi", 1],
		"ask": ["쏨뱅이 한 마리를 구해 줄 수 있어요?", "연구소 표본이랑 무늬를 비교해 보고 싶어요. 먹는 건 그다음이에요."],
		"done": ["무늬가 달라요. 사는 바위가 다르면 색도 바뀌나 봐요.", "기록해 둘게요. 고마워요."]},
	"mija_breakfast": {"who": "윤미자", "title": "민박 아침상", "need": ["produce", "daepa", 2],
		"ask": ["내일 민박 손님 아침상에 파전을 올리려고.", "대파 두 단만 갖다줄 수 있어?"],
		"done": ["어머 손도 커라. 손님들한테 자랑해야지."]},
	"mija_grill": {"who": "윤미자", "title": "손님 저녁 구이", "need": ["fish", "bolak", 2],
		"ask": ["서울 손님들이 생선구이를 찾네.", "볼락 두 마리면 될 것 같은데."],
		"done": ["이거면 손님들 또 오겠다. 고마워."]},
	"jiwoo_model": {"who": "서지우", "title": "그림 모델", "need": ["fish", "hakgongchi", 1],
		"ask": ["학공치 한 마리만 그려 보고 싶어요.", "주둥이가 바늘 같다면서요? 직접 보고 그리고 싶어요."],
		"done": ["은빛이 이렇게 파랗게 도는 줄 몰랐어요. 완성하면 보여 드릴게요."]},
}

## 읍내 장터에 장 보러 나오는 마을 사람 (날짜로 정한다. 만난 사람만)
const MARKET_VISITORS := ["문경자", "김복자", "윤미자", "정태식", "오용팔"]


static func get_errand(id: String) -> Dictionary:
	return LIST.get(id, {})


static func state(gs: Object, id: String) -> int:
	return int(gs.flags.get("er_" + id, 0))


## 그 사람이 지금 하고 있는 부탁 id (없으면 "")
static func active_of(gs: Object, who: String) -> String:
	for id in LIST:
		if LIST[id].who == who and state(gs, id) == 1:
			return id
	return ""


## 받은 부탁 전부
static func active(gs: Object) -> Array:
	return LIST.keys().filter(func(id): return state(gs, id) == 1)


## 그 사람이 지금 새로 해 줄 부탁 (없으면 빈 Dictionary). 하고 있는 게 있거나 오늘 이미 주고받았으면 없다
static func offer_for(gs: Object, who: String) -> Dictionary:
	var p := Friends.person(who)
	if p.is_empty() or not gs.flags.get(p.met, false):
		return {}
	if not active_of(gs, who).is_empty():
		return {}
	if int(gs.flags.get("er_day_" + who, -99)) >= int(gs.day):
		return {}
	for id in LIST:
		var e: Dictionary = LIST[id]
		if e.who != who or state(gs, id) != 0:
			continue
		if e.has("needs_flag") and not gs.flags.get(e.needs_flag, false):
			continue
		var out := e.duplicate()
		out["id"] = id
		return out
	return {}


## 그 장소에 있는 사람이 줄 부탁
static func offer_at(gs: Object, place: String, minutes: int) -> Dictionary:
	var who := Friends.who_at(place, minutes, gs.flags)
	return {} if who.is_empty() else offer_for(gs, who)


## 그 사람에게 들을 부탁이 있나. 순덕 할머니의 닭장 부탁(Coop)도 함께 본다 (핀 표시, 사람 카드)
static func has_offer(gs: Object, who: String) -> bool:
	return not offer_for(gs, who).is_empty() or (who == Coop.WHO and Coop.can_ask(gs))


## 그 사람에게 지금 전할 것이 있나 (Coop 부탁 포함)
static func has_ready(gs: Object, who: String) -> bool:
	return not finishable_for(gs, who).is_empty() or (who == Coop.WHO and Coop.can_give(gs))


## 부탁을 받는다
static func take(gs: Object, id: String) -> void:
	var e := get_errand(id)
	if e.is_empty():
		return
	gs.flags["er_" + id] = 1
	gs.flags["er_day_" + str(e.who)] = int(gs.day)


static func need_of(id: String) -> Dictionary:
	var n: Array = get_errand(id).get("need", ["fish", "bolak", 1])
	return {"kind": n[0], "item": n[1], "count": int(n[2])}


## "볼락 두 마리"
static func need_text(id: String) -> String:
	var n := need_of(id)
	return Board.thing_text(n.kind, n.item, n.count)


static func have(gs: Object, id: String) -> int:
	return Board.have(need_of(id), gs.inventory, gs.produce)


static func can_finish(gs: Object, id: String) -> bool:
	return state(gs, id) == 1 and have(gs, id) >= int(need_of(id).count)


## 그 사람에게 지금 전할 수 있는 부탁 (없으면 "")
static func finishable_for(gs: Object, who: String) -> String:
	var id := active_of(gs, who)
	return id if not id.is_empty() and can_finish(gs, id) else ""


## 이 장소에 있는 사람에게 전할 수 있는 부탁이 있는지
static func can_finish_at(gs: Object, place: String) -> bool:
	var who := Friends.who_at(place, int(gs.time_minutes), gs.flags)
	return not who.is_empty() and not finishable_for(gs, who).is_empty()


static func reward_of(id: String) -> int:
	var n := need_of(id)
	return int(roundf(Board.reward_of(n.kind, n.item, n.count) * REWARD_RATE / 500.0) * 500.0)


## 부탁을 끝낸다: 물건을 빼고 돈과 친밀도를 준다. 받은 돈 (못 끝내면 0)
static func finish(gs: Object, id: String) -> int:
	if not can_finish(gs, id):
		return 0
	var n := need_of(id)
	if n.kind == "fish":
		# 오래된(상하기 직전) 것부터, 같으면 작은 것부터 낸다
		var mine: Array = gs.inventory.filter(func(e): return e.id == n.item)
		mine.sort_custom(func(a, b): return int(a.get("day", 0)) < int(b.get("day", 0)) or (int(a.get("day", 0)) == int(b.get("day", 0)) and float(a.size) < float(b.size)))
		for k in int(n.count):
			gs.inventory.erase(mine[k])
	else:
		gs.produce[n.item] = int(gs.produce[n.item]) - int(n.count)
		if int(gs.produce[n.item]) <= 0:
			gs.produce.erase(n.item)
	var e := get_errand(id)
	gs.flags["er_" + id] = 2
	gs.flags["er_day_" + str(e.who)] = int(gs.day)
	var got := reward_of(id)
	gs.earn(got)
	gs.friendship[e.who] = mini(int(gs.friendship.get(e.who, 0)) + FRIEND, Friends.HEART * Friends.MAX_HEARTS)
	return got


## 부탁 듣는 대사 (말한 사람 이름은 Friends 이름. 주인공 대답까지)
static func ask_lines(id: String) -> Array:
	var out := request_lines(id)
	out.append_array(accept_lines(id))
	return out


## 부탁하는 말만 (11-29 사용자: 들은 뒤에 수락, 거절을 고른다)
static func request_lines(id: String) -> Array:
	var e := get_errand(id)
	var out: Array = []
	for t in e.ask:
		out.append({"speaker": e.who, "text": t})
	return out


static func accept_lines(id: String) -> Array:
	return [accept_line(get_errand(id).who, need_text(id))]


## 주인공이 말을 놓는 사이 (준호, 해솔이)
const CASUAL := ["이준호", "김해솔"]


## 받을 때 주인공 대답. 순덕 할머니 부탁(Coop)도 같이 쓴다
static func accept_line(who: String, need: String) -> Dictionary:
	return {"speaker": "{player}", "text": ("알았어. %s 구해 볼게." if who in CASUAL else "알겠어요. %s 구해 볼게요.") % Josa.attach(need, "을/를")}


## 거절했을 때 그 사람이 하는 말. 말투를 사람마다 맞춘다 (12-22: 해솔이와 이장님까지 똑같은 반말이었다)
const DECLINE := {
	"최순덕": "그려. 바쁠 때는 괜찮아. 생각나면 또 와.",
	"박만수": "...됐다. 바쁘믄 할 수 없지.",
	"이준호": "괜찮아요 형. 시간 될 때 말해 줘요.",
	"문경자": "그래. 급한 거 아니다. 나중에 들러라.",
	"김복자": "바쁘믄 할 수 없지. 나중에 또 온나.",
	"오용팔": "그래. 물건 생기면 그때 보자.",
	"정태식": "괜찮습니다. 편하실 때 말씀해 주세요.",
	"김해솔": "알겠어요. 그럼 다음에 꼭이에요!",
	"한서윤": "괜찮아요. 시간 날 때 들러 주세요.",
	"윤미자": "아유 괜찮아. 바쁜데 붙잡았네!",
	"서지우": "괜찮아요. 저 어디 안 가요.",
}


## 거절해도 손해는 없다. 그날 다시 말을 걸면 또 부탁한다
static func decline_lines(id: String) -> Array:
	return decline_by(get_errand(id).who)


static func decline_by(who: String) -> Array:
	return [
		{"speaker": "{player}", "text": "지금은 좀 어려운데. 다음에 꼭 도와줄게." if who in CASUAL else "지금은 좀 어렵겠어요. 다음에 꼭 도와드릴게요."},
		{"speaker": who, "text": str(DECLINE[who])},
	]


## 지도 핀 위 표시 (11-29 사용자: 주민이 돌아다니기보다 가게 이름 위에 ?로 알려 주면 좋겠다).
## "✓" 전할 부탁이 있음, "?" 새 부탁이 있음, "" 없음
static func mark_at(gs: Object, place: String, minutes: int) -> String:
	var who := Friends.who_at(place, minutes, gs.flags)
	if who.is_empty():
		return ""
	if has_ready(gs, who):
		return "✓"
	if has_offer(gs, who):
		return "?"
	return ""


## 끝낼 때 대사
static func done_lines(id: String, got: int) -> Array:
	var e := get_errand(id)
	var out: Array = [{"speaker": "{player}", "text": ("부탁한 %s 가져왔어." if e.who in CASUAL else "부탁하신 %s 가져왔어요.") % need_text(id)}]
	for t in e.done:
		out.append({"speaker": e.who, "text": t, "face": "smile"})
	if e.who == "김해솔": # 아이에게 돈을 받지 않는다
		out.append({"speaker": "", "text": "나중에 복자 사장님이 고맙다며 %s을 챙겨 주셨다. 해솔이와 조금 더 친해졌다." % _won(got)})
		return out
	out.append({"speaker": "", "text": "부탁을 들어주고 %s을 받았다. %s 조금 더 친해졌다." % [_won(got), Josa.attach(str(Friends.person(e.who).get("call", e.who)), "과/와")]})
	return out


## 그날 읍내 장터에 나온 마을 사람 (만난 사람만. 없으면 "")
static func market_visitor(day: int, flags: Dictionary) -> String:
	var met := MARKET_VISITORS.filter(func(n): return flags.get(Friends.person(n).get("met", ""), false))
	if met.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("장터-%d" % day)
	return met[rng.randi() % met.size()]


## 지도 걷는 주민 id → 사람 이름
const WALKER_PEOPLE := {"junho": "이준호", "gyeongja": "문경자", "bokja": "김복자", "mansu": "박만수", "sundeok": "최순덕", "haesol": "김해솔"}


## 수첩 이야기 목록(서브)에 넣을 줄들
static func quest_rows(gs: Object) -> Array:
	var out: Array = []
	for id in active(gs):
		var e := get_errand(id)
		var p := Friends.person(e.who)
		var place: String = p.get("place", "")
		var call: String = p.get("call", e.who)
		var goal := "%s 갖다드리기 · %s" % [need_text(id), Locations.get_loc(place).get("name", "")]
		out.append({"id": "sub_er_" + id, "kind": "sub", "title": "부탁 · " + str(e.title), "who": call,
			"why": "\"%s\"" % str(e.ask[e.ask.size() - 1]), "goal": goal,
			"progress": "%d/%d" % [mini(have(gs, id), int(need_of(id).count)), int(need_of(id).count)], "target": place})
	return out


static func _won(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out + "원"
