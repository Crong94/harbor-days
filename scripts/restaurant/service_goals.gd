class_name ServiceGoals
extends RefCounted
## 오늘 영업 목표 별 세 개 (2026-12-01, docs/식당_영업_재미_개편_2026-12-01.md).
## 저녁마다 목표 셋을 날짜로 정한다. 하트 몇 개는 늘 첫째, 나머지 둘은 오늘 손님에 맞는 것 중에서.
## 영업 중 화면 위에 진행이 보이고, 끝나면 별마다 평판 +REP, 셋 다면 보너스 돈.
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다. logic은 DiningLogic.

const REP := 1
const ALL_BONUS := 5000
const FAST_ORDER := 8.0 # "주문을 빨리 받기": 앉고 이 초 안에. 12-22에 목표를 모두 조임 (tools/goal_balance.gd: 알아채는 데 2.5초 걸려도 사흘에 이틀은 별 셋이었다)

## 화면 위 칩에 쓰는 짧은 이름 (진행은 옆에 숫자로)
const SHORT := {
	"hearts": "하트",
	"combo": "하트 잇기",
	"no_angry": "화난 손님 0",
	"perfect": "딱 맞게 요리",
	"fast_order": "주문 8초 안",
	"gourmet": "미식가 하트",
	"regular": "단골 하트",
}
## 장부에 쓰는 온전한 글. %d는 goal 값
const TEXTS := {
	"hearts": "하트 %d개",
	"combo": "하트 %d번 잇기",
	"no_angry": "화난 손님 없이",
	"perfect": "딱 맞게 %d접시",
	"fast_order": "주문은 8초 안에",
	"gourmet": "미식가 모두 하트",
	"regular": "단골 모두 하트",
}


## 오늘 목표 셋 [{"id", "text", "goal"}]. schedule은 DiningLogic.schedule (손님 종류가 정해진 뒤)
static func pick(day: int, schedule: Array) -> Array:
	var n := schedule.size()
	if n == 0:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("오늘목표-%d" % day)
	var kinds := {}
	for s in schedule:
		kinds[s.get("kind", "normal")] = true
	var week := clampi((day - 1) / 7, 0, 3) # 주마다 조금씩 어렵게
	var out := [_make("hearts", maxi(3, int(roundf(n * (0.65 + 0.03 * week)))))]
	var pool := [
		_make("combo", mini(4 + week, maxi(2, int(n * 0.6)))),
		_make("no_angry", 0),
		_make("perfect", maxi(2, int(roundf(n * 0.75)))),
		_make("fast_order", 0),
	]
	for k in ["gourmet", "regular"]:
		if kinds.has(k):
			pool.append(_make(k, schedule.filter(func(x): return x.get("kind", "normal") == k).size()))
	while out.size() < 3 and not pool.is_empty():
		out.append(pool.pop_at(rng.randi() % pool.size()))
	return out


static func _make(id: String, goal: int) -> Dictionary:
	var t: String = TEXTS[id]
	return {"id": id, "goal": goal, "text": t % goal if "%d" in t else t, "short": SHORT[id]}


## 진행: {"value", "goal", "done", "failed", "label"}. done은 이룸(끝까지 지켜야 하는 목표는 영업이 끝나야 이룸)
static func progress(g: Dictionary, logic) -> Dictionary:
	var served: Array = logic.served
	var over: bool = logic.is_over()
	var goal := int(g.goal)
	match g.id:
		"hearts":
			var v := served.filter(func(x): return x.heart).size()
			return _count(v, goal)
		"combo":
			return _count(int(logic.best_combo), goal)
		"perfect":
			return _count(served.filter(func(x): return x.get("quality", "") == "perfect").size(), goal)
		"no_angry":
			var a := int(logic.angry)
			return _keep(a > 0, over, "화남 %d" % a)
		"fast_order":
			var late := 0
			for gu in logic.guests:
				if float(gu.get("order_wait", 0.0)) > FAST_ORDER or (not gu.get("ordered", true) and gu.state == DiningLogic.GuestState.LEFT):
					late += 1
			return _keep(late > 0, over, "늦은 주문 %d" % late)
		"gourmet", "regular":
			var mine: Array = served.filter(func(x): return x.get("kind", "") == g.id)
			var missed: bool = mine.any(func(x): return not x.heart) or logic.angry_list.any(func(x): return x.get("kind", "") == g.id)
			var got := mine.filter(func(x): return x.heart).size()
			# 그 손님이 오늘 다 왔다 가고 모두 하트면 이룸 (영업이 끝나기 전에도)
			var all_done: bool = got >= goal and goal > 0
			var r := _keep(missed, (over or all_done) and not mine.is_empty(), "%d/%d" % [got, goal])
			r.goal = goal
			r.value = got
			return r
	return {"value": 0, "goal": goal, "done": false, "failed": false, "label": ""}


static func _count(v: int, goal: int) -> Dictionary:
	return {"value": v, "goal": goal, "done": v >= goal, "failed": false, "label": "%d/%d" % [mini(v, goal), goal]}


## 끝까지 지키는 목표: 한 번 어기면 실패, 영업이 끝날 때까지 지키면 이룸
static func _keep(broken: bool, over: bool, label: String) -> Dictionary:
	return {"value": 0, "goal": 0, "done": over and not broken, "failed": broken, "label": "실패" if broken else ("이룸" if over else label)}


## 이룬 별 수
static func stars(goals: Array, logic) -> int:
	var n := 0
	for g in goals:
		if progress(g, logic).done:
			n += 1
	return n


## 영업 결과에 넣을 목표 줄 [{"text", "done"}]
static func summary(goals: Array, logic) -> Array:
	return goals.map(func(g): return {"id": g.id, "text": g.text, "done": progress(g, logic).done})
