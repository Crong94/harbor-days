class_name FishCoach
extends RefCounted
## 낚시 화면 코치 글 (11-26). 화면(fishing.gd)과 떼어 헤드리스로 시험한다

## 코치 글 고르기: {"title", "sub", "icon", "kind"(calm, hot, warn, good), "dir"(기호가 흔들릴 쪽)}.
## 화면 상태와 떼어 두어 헤드리스로 시험한다
static func coach_for(l: FishingLogic, in_nice := false, first_day := false) -> Dictionary:
	match l.state:
		FishingLogic.State.READY:
			return {"title": "꾹 눌러 힘 모으기", "sub": "반짝이는 포인트에 맞춰 던져요" if first_day else "", "icon": "●", "kind": "calm"}
		FishingLogic.State.CHARGING:
			if in_nice:
				return {"title": "지금 떼요!", "sub": "포인트에 딱 맞았어요", "icon": "!", "kind": "hot"}
			return {"title": "포인트에서 손 떼기", "sub": "오른쪽 게이지가 반짝일 때", "icon": "↑", "kind": "calm"}
		FishingLogic.State.WAITING:
			if l.nibble > 0.0:
				return {"title": "톡톡은 참아요", "sub": "고기가 미끼를 건드려 보는 중", "icon": "…", "kind": "warn"}
			if l.over_mend:
				return {"title": "견제를 잠깐 떼요", "sub": "너무 당겨서 찌가 끌려와요", "icon": "!", "kind": "hot"}
			if l.slipped() and not l.mending:
				return {"title": "찌가 흘러가요", "sub": "견제를 짧게 눌러 붙잡아요", "icon": "≋", "kind": "warn"}
			return {"title": "찌가 쭉 잠기면 탭", "sub": "조용할 때 누르면 줄을 거둬요", "icon": "◎", "kind": "calm"}
		FishingLogic.State.BITE:
			return {"title": "지금 채요!", "sub": "고리가 찌에 맞을 때 탭", "icon": "!", "kind": "hot"}
		FishingLogic.State.FAILED:
			if l.can_skip_fail():
				return {"title": "탭해서 다시 던지기", "sub": "", "icon": "↻", "kind": "calm"}
			return {}
		FishingLogic.State.REELING:
			return _coach_fight(l)
	return {}


## 첫 힘겨루기에서 처음 뜰 때 멈추고 "확인"을 받는 코치 (11-26 사용자). 나머지 key는 멈추지 않고 보여만 준다
## 동작 다섯 가지는 처음 볼 때 그림 안내(fishing.gd _maybe_tip)가 멈추고 알려 주니 여기서는 또 멈추지 않는다
const PAUSE_KEYS := ["reel", "counter", "danger", "exhausted"]


## 줄다리기 코치. 급한 것부터: 지침 > 줄 끊김 직전 > 지금 동작 > 예고 > 느슨함 > 보통
static func _coach_fight(l: FishingLogic) -> Dictionary:
	if l.exhausted:
		return {"key": "exhausted", "title": "지쳤어요! 쭉 감아요", "sub": "꾹 누르고 있으면 끌려와요", "icon": "✓", "kind": "good"}
	if FishingLogic.tension_level(l.tension) == 2:
		return {"key": "danger", "title": "손을 떼요!", "sub": "줄이 끊어지기 직전이에요", "icon": "!", "kind": "hot"}
	if l.surging():
		if l.countering:
			return {"key": "counter", "title": "좋아요! 그대로 버텨요", "sub": "고기 힘이 쭉쭉 빠져요", "icon": "✓", "kind": "good"}
		return move_coach(l.move, l.run_dir)
	var soon := l.move_incoming()
	if not soon.is_empty():
		return soon_coach(soon, l.incoming())
	if l.tension < FishingLogic.TENSION_SLACK:
		return {"key": "slack", "title": "꾹 눌러 감아요", "sub": "줄이 느슨하면 바늘이 빠져요", "icon": "↻", "kind": "calm"}
	if FishingLogic.tension_level(l.tension) == 1:
		return {"key": "slow", "title": "살살 감아요", "sub": "장력이 노랑이면 잠깐 쉬어도 돼요", "icon": "↻", "kind": "calm"}
	return {"key": "reel", "title": "꾹 눌러 감아요", "sub": "장력은 초록에 맞춰요", "icon": "↻", "kind": "calm"}


static func _side(d: int) -> String:
	return "왼쪽" if d < 0 else "오른쪽"


static func _arrow(d: int) -> String:
	return "←" if d < 0 else "→"


## 지금 하는 동작마다 할 일 (FishingLogic._counter_ok와 맞춘다)
static func move_coach(mv: String, run_dir := 0) -> Dictionary:
	match mv:
		"side":
			var to := -run_dir if run_dir != 0 else -1
			return {"key": "side", "title": "%s으로 끌어요!" % _side(to), "sub": "고기가 %s으로 달려요. 누른 채 반대로" % _side(-to), "icon": _arrow(to), "kind": "hot", "dir": to}
		"run":
			return {"key": "run", "title": "손을 떼요! 줄을 내줘요", "sub": "먼바다로 내달려요. 멈추면 다시 감아요", "icon": "↗", "kind": "hot"}
		"dive":
			return {"key": "dive", "title": "아래로 끌어 대를 세워요!", "sub": "바닥 바위로 처박아요", "icon": "↓", "kind": "hot"}
		"shake":
			return {"key": "shake", "title": "톡톡 끊어 눌러요!", "sub": "머리를 흔들어요. 꾹 누르면 바늘이 빠져요", "icon": "≈", "kind": "hot"}
		"jump":
			return {"key": "jump", "title": "뛰어올라요! 누른 채 버텨요", "sub": "손을 떼면 바늘이 빠져요", "icon": "!", "kind": "hot"}
	return {}


## 곧 할 동작 예고
static func soon_coach(mv: String, dir := 0) -> Dictionary:
	match mv:
		"side":
			return {"key": "incoming", "title": "곧 %s으로 달려요" % _side(dir), "sub": "미리 %s으로 끌 준비" % _side(-dir), "icon": _arrow(-dir), "kind": "warn", "dir": -dir}
		"run":
			return {"key": "run_soon", "title": "곧 먼바다로 내달려요", "sub": "손 뗄 준비", "icon": "↗", "kind": "warn"}
		"dive":
			return {"key": "dive_soon", "title": "곧 바닥으로 처박아요", "sub": "아래로 끌 준비", "icon": "↓", "kind": "warn"}
		"shake":
			return {"key": "shake_soon", "title": "곧 머리를 흔들어요", "sub": "톡톡 끊어 누를 준비", "icon": "≈", "kind": "warn"}
		"jump":
			return {"key": "jump_soon", "title": "곧 뛰어올라요", "sub": "손을 떼지 말고 버틸 준비", "icon": "!", "kind": "warn"}
	return {}


## 동작이 시작될 때 고기 위에 잠깐 뜨는 짧은 글 (11-29 사용자: "힘겨루기" 한마디 대신 동작마다 맞는 글)
static func move_pop(mv: String, run_dir := 0) -> String:
	match mv:
		"side":
			return "%s으로 달려요!" % _side(run_dir) if run_dir != 0 else "옆으로 달려요!"
		"run":
			return "먼바다로 내달려요!"
		"dive":
			return "바닥으로 처박아요!"
		"shake":
			return "머리를 흔들어요!"
		"jump":
			return "바늘털이!"
	return ""
