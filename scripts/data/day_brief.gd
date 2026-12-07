class_name DayBrief
extends RefCounted
## 하루 서랍 내용 (여울 "N일차 오늘" 서랍을 참고해 다시 짬, 2026-11-10).
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다. 화면은 DayDrawer가 그린다.
##
## 여울에서 고친 점
## - 같은 일이 여러 칸(오늘 저녁 VIP, 예약, 아침 소식)에 겹쳐 나오던 것을 한 번만 보여 준다
## - 긴 소식 문장 대신 맨 위 숫자 세 칸(어제 번 돈, 통장, 이번 주 고정비)으로 먼저 보여 준다
## - "지금 할 일"은 지금 시각에 맞춰 할 수 있는 것만, 하는 순서대로. 줄을 누르면 지도에서 그 장소를 고른다
## - 남은 시간과 마감은 오른쪽에 짧게 (예: "~11:00", "D-3")
##
## gs는 GameState(또는 같은 변수를 가진 것). 돌려주는 값:
## {"title", "stats": [{"name", "value", "tone"}], "sections": [{"name", "note"(없을 수 있음), "rows": [{"text", "state", "tone", "target", "why"(없을 수 있음)}]}]}
## 이야기 줄은 "goal"(할 일), "sub"(누가, 어떤 이야기), "kind"(main/sub/daily)도 있다 (12-08 서랍 다시 짬)
## 이야기 칸 셋(메인, 마을 사람, 오늘 부탁)은 Quests가 만든다. why는 누가 왜 부탁했는지 한 줄 (11-19)
## tone: "gold" 챙길 것, "good" 잘 됨, "bad" 나쁨, "info" 그냥 정보. target: 지도 장소 id (없으면 "")


## 서랍 탭마다 들어가는 구역 (DayDrawer, 11-26)
const TAB_SECTIONS := {
	"todo": ["지금 할 일", "이번 주 도전"],
	"story": ["메인 이야기", "마을 사람 이야기", "오늘 부탁"],
	"sea": ["오늘의 바다", "아침 소식"],
}


static func build(gs: Object) -> Dictionary:
	var day: int = gs.day
	var m: int = gs.time_minutes
	return {
		"title": "%s 오늘" % Calendar.text(day),
		"stats": _stats(gs),
		"sections": [
			{"name": "지금 할 일", "rows": _todo(gs, day, m)},
			{"name": "메인 이야기", "rows": _quests(gs, "main")},
			{"name": "이번 주 도전", "rows": _week(gs), "note": _week_note(gs)},
			{"name": "마을 사람 이야기", "rows": _quests(gs, "sub")},
			{"name": "오늘 부탁", "rows": _quests(gs, "daily")},
			{"name": "오늘의 바다", "rows": _sea(gs, day, m)},
			{"name": "아침 소식", "rows": _news(gs)},
		].filter(func(s): return not s.rows.is_empty()),
	}


## 지도 아래 큰 단추가 할 일: "지금 할 일" 중 챙길 것(금색)의 첫 줄. 없으면 첫 줄. {target, label}. 할 일이 없으면 빈 사전
const STEP_LABEL := {
	"breakwater": "낚시 가기", "market": "시장 가기", "flat": "갯벌 가기", "garden": "텃밭 가기",
	"shop": "가게 열기", "home": "집에 가서 자기",
}


static func next_step(gs: Object) -> Dictionary:
	var rows := _todo(gs, gs.day, gs.time_minutes).filter(func(r): return not str(r.get("target", "")).is_empty())
	if rows.is_empty():
		return {}
	var pick: Dictionary = rows[0]
	for r in rows:
		if r.tone == "gold":
			pick = r
			break
	var t: String = pick.target
	return {"target": t, "label": STEP_LABEL.get(t, Locations.get_loc(t).get("name", "") + " 가기")}


## 챙길 것(금색 줄) 수. 지도 "오늘 할 일" 단추 숫자
static func gold_count(gs: Object) -> int:
	var n := 0
	for sec in build(gs).sections:
		n += sec.rows.filter(func(r): return r.get("tone", "") == "gold").size()
	return n


## 맨 위 숫자 세 칸
static func _stats(gs: Object) -> Array:
	var out: Array = []
	if gs.day > 1:
		var net: int = gs.yesterday_sales - gs.yesterday_spent
		out.append({"name": "어제 번 돈", "value": _won(net), "tone": "good" if net >= 0 else "bad"})
	out.append({"name": "통장", "value": _won(gs.money), "tone": "info"})
	# 다음 월요일에 나갈 돈 (대출, 월세, 공과금, 밀린 돈)
	var left := Loan.days_left(gs.day)
	var due := Loan.due(Loan.next_pay_day(gs.day), gs.monthly_repayment, gs.arrears, gs.debt)
	var short: bool = gs.money < due
	out.append({"name": "고정비 D-%d" % left, "value": _won(due), "tone": "bad" if (short and left <= Loan.WARN_DAYS) or gs.arrears > 0 else "info"})
	return out


## 지금 할 수 있는 일, 하는 순서대로
static func _todo(gs: Object, day: int, m: int) -> Array:
	var rows: Array = []
	var slot := DayFlow.fishing_slot(m)
	if not slot.is_empty() and slot.id == "day" and not gs.day_fished:
		rows.append({"text": "낮 낚시 한 번 · %s쯤이 좋아요" % _hm(Tide.best_start(day)) if gs.flags.get("first_guest_done", false) and Tide.best_start(day) >= m else "낮 낚시 한 번 (세 시간) · 방파제", "state": "~%s" % _hm(slot.end), "tone": "gold", "target": "breakwater"})
	elif m < DayFlow.FISHING_SLOTS[DayFlow.DAY][2]:
		rows.append({"text": "낮 낚시 · 방파제", "state": "6:00~", "tone": "info", "target": "breakwater"})
	var spoil: int = gs.spoiling_tonight().size()
	if not gs.inventory.is_empty() and Market.is_open(m):
		var t := "수산시장에서 비싼 고기 팔기"
		if spoil > 0:
			t = "오늘 밤 상할 생선 %d마리 팔기" % spoil
		rows.append({"text": t, "state": "~17:00", "tone": "gold" if spoil > 0 else "info", "target": "market"})
	if gs.has_flag("flat_open"):
		for t in Flat.open_times(day):
			if m < int(t[1]):
				rows.append({"text": "갯벌 캐기 · 물 빠짐", "state": "%s~%s" % [_hm(int(t[0])), _hm(int(t[1]))], "tone": "gold" if m >= int(t[0]) else "info", "target": "flat"})
				break
	var ready := 0
	for slot_g in gs.garden:
		if CropDB.stage(slot_g, day) == CropDB.READY:
			ready += 1
	if ready > 0:
		rows.append({"text": "텃밭에서 %d줄 거두기" % ready, "state": "지금", "tone": "gold", "target": "garden"})
	var thirsty := CropDB.thirsty(gs.garden, day)
	if thirsty > 0:
		rows.append({"text": "텃밭 %d줄 물 주기" % thirsty, "state": "오늘", "tone": "info", "target": "garden"})
	var spots := Places.left_today(gs, m)
	if gs.has_flag("first_guest_done") and not spots.is_empty():
		var names := PackedStringArray(spots.map(func(id): return Locations.get_loc(id).name))
		rows.append({"text": "들를 곳 · " + ", ".join(names), "state": "", "tone": "info", "target": spots[0]})
	if gs.has_flag("first_guest_done") and not gs.opened_today and m < DayFlow.SHOP_CLOSE:
		var n: int = gs.inventory.size()
		var t2 := "저녁 장사 · 아이스박스 %d마리" % n if n > 0 else "저녁 장사 · 팔 생선이 없어요"
		rows.append({"text": t2, "state": "18:00~", "tone": "gold" if n > 0 else "bad", "target": "shop"})
	if m < DayFlow.FISHING_SLOTS[DayFlow.NIGHT][3] and (gs.opened_today or m >= DayFlow.SHOP_CLOSE):
		rows.append({"text": "밤 낚시 (내일은 늦잠)", "state": "21:00~", "tone": "info", "target": "breakwater"})
	if gs.opened_today or m >= DayFlow.SHOP_CLOSE:
		rows.append({"text": "집에 가서 자기", "state": "", "tone": "info", "target": "home"})
	return rows


## 이야기 한 갈래 (Quests). 메인과 서브는 "〈제목〉 할 일", 오늘 부탁은 "누가 · 할 일". 아래 작은 줄에 누가 왜
static func _quests(gs: Object, kind: String) -> Array:
	var rows: Array = []
	for q in Quests.of_kind(gs, kind):
		var done: bool = q.target.is_empty() and q.progress.is_empty()
		var text: String = "%s · %s" % [q.who, q.goal] if kind == "daily" else "〈%s〉 %s" % [q.title, q.goal]
		var why: String = q.why if kind == "daily" or q.who.is_empty() else "%s · %s" % [q.who, q.why]
		# 12-08 서랍 다시 짬: 큰 글은 할 일(goal), 작은 글은 누가와 어떤 이야기(sub). kind는 왼쪽 색 막대
		var sub: String = q.who if kind == "daily" else ("%s 〈%s〉" % [q.who, q.title] if not q.who.is_empty() else "〈%s〉" % q.title)
		rows.append({"text": _ln(gs, text), "why": _ln(gs, why), "goal": _ln(gs, q.goal), "sub": _ln(gs, sub), "kind": kind,
			"state": q.progress, "tone": "good" if done else "gold", "target": q.target})
	return rows


## 이번 주 도전 구역 머리 아래 한 줄 (줄마다 되풀이하던 마감과 상금을 한 번만)
static func _week_note(gs: Object) -> String:
	var left := 7 - (int(gs.day) - 1) % 7
	return "일요일 밤까지 %d일 남았어요. 하나 이룰 때마다 %s, 평판 +%d" % [left, _won(WeekGoals.REWARD), WeekGoals.REP]


static func _ln(gs: Object, t: String) -> String:
	return gs.line(t) if gs.has_method("line") else t


## 이번 주 도전 세 가지 (WeekGoals). 첫 손님을 받은 뒤부터
static func _week(gs: Object) -> Array:
	if not gs.flags.get("first_guest_done", false):
		return []
	var rows: Array = []
	for g in WeekGoals.goals(gs.day):
		var done := WeekGoals.is_done(gs, g)
		var now := WeekGoals.progress(gs, g)
		var state := "이룸" if done else ("%d%%" % int(100.0 * now / float(g.goal)) if g.id == "sales" else "%d/%d" % [now, g.goal])
		rows.append({"text": g.text, "why": "", "state": state, "tone": "good" if done else "gold",
			"target": "breakwater" if g.id in ["caught", "trophy", "rare"] else ("store" if g.id == "gifts" else "shop")})
	return rows


## 날씨와 물때, 오늘 잘 무는 고기
static func _sea(gs: Object, day: int, m: int) -> Array:
	var info := SeaDay.of(day)
	var best: Array = SeaDay.best_fish(info, FishingLogic.brightness_at(m), 2)
	var names := ", ".join(PackedStringArray(best.map(func(id): return FishDB.get_fish(id).name)))
	var sch: String = info.get("school", "")
	var rush := [{"text": "%s 떼가 들어왔어요! 오늘 아주 잘 물어요" % FishDB.get_fish(sch).name, "state": "", "tone": "gold", "target": "breakwater"}] if not sch.is_empty() else []
	return rush + [
		{"text": "%s · %s%s" % [info.weather_name, info.tide, " · 물때 좋음" if info.tide_good else ""], "state": "", "tone": "good" if info.tide_good else "info", "target": ""},
		{"text": "잘 무는 고기: %s" % names, "state": "", "tone": "info", "target": ""},
		{"text": Tide.times_text(day), "state": "", "tone": "info", "target": ""},
	] + _peaks(gs, day)


## 물때 집중 시간 (준호네 조황 앱을 만든 뒤에만 보인다. Tide)
static func _peaks(gs: Object, day: int) -> Array:
	if not gs.flags.get("app_junho_done", false):
		return []
	var parts := PackedStringArray()
	for t in Tide.fishing_peaks(day):
		parts.append("%s~%s" % [_hm(int(t[0])), _hm(int(t[1]))])
	if parts.is_empty():
		return [{"text": "조황 앱: 오늘 낚시 시간엔 집중 시간이 없어요", "state": "", "tone": "info", "target": ""}]
	return [{"text": "조황 앱 집중 시간: " + ", ".join(parts), "state": "", "tone": "good", "target": "breakwater"}]


static func _news(gs: Object) -> Array:
	var rows: Array = []
	for t in gs.news_today:
		var bad: bool = t.contains("못 냈") or t.contains("상해서")
		rows.append({"text": t, "state": "", "tone": "bad" if bad else "info", "target": ""})
	return rows


static func _hm(minutes: int) -> String:
	return "%d:%02d" % [minutes / 60, minutes % 60]


static func _won(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out + "원"
