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
const PAUSE_KEYS := ["reel", "incoming", "run", "counter", "danger", "jump", "exhausted"]


## 줄다리기 코치. 급한 것부터: 줄 끊김 직전 > 바늘털이 > 차고 나감 > 예고 > 지침 > 느슨함 > 보통
static func _coach_fight(l: FishingLogic) -> Dictionary:
	var side := func(d: int) -> String: return "왼쪽" if d < 0 else "오른쪽"
	var arrow := func(d: int) -> String: return "←" if d < 0 else "→"
	if l.exhausted:
		return {"key": "exhausted", "title": "지쳤어요! 쭉 감아요", "sub": "꾹 누르고 있으면 끌려와요", "icon": "✓", "kind": "good"}
	if FishingLogic.tension_level(l.tension) == 2:
		return {"key": "danger", "title": "손을 떼요!", "sub": "줄이 끊어지기 직전이에요", "icon": "!", "kind": "hot"}
	if l.jump_t > 0.0:
		return {"key": "jump", "title": "뛰어올라요! 계속 감아요", "sub": "손을 떼면 바늘이 빠져요", "icon": "!", "kind": "hot"}
	if l.run_dir != 0:
		if l.countering:
			return {"key": "counter", "title": "좋아요! 그대로 버텨요", "sub": "고기 힘이 쭉쭉 빠져요", "icon": "✓", "kind": "good"}
		var to: int = -l.run_dir
		return {"key": "run", "title": "%s으로 끌어요!" % side.call(to), "sub": "고기가 %s으로 차고 나가요. 누른 채 반대로" % side.call(l.run_dir), "icon": arrow.call(to), "kind": "hot", "dir": to}
	if l.jump_incoming():
		return {"key": "jump_soon", "title": "곧 뛰어올라요", "sub": "손을 떼지 말고 감을 준비", "icon": "!", "kind": "warn"}
	var inc := l.incoming()
	if inc != 0:
		return {"key": "incoming", "title": "곧 %s으로 차고 나가요" % side.call(inc), "sub": "미리 %s으로 끌 준비" % side.call(-inc), "icon": arrow.call(-inc), "kind": "warn", "dir": -inc}
	if l.tension < FishingLogic.TENSION_SLACK:
		return {"key": "slack", "title": "꾹 눌러 감아요", "sub": "줄이 느슨하면 바늘이 빠져요", "icon": "↻", "kind": "calm"}
	if FishingLogic.tension_level(l.tension) == 1:
		return {"key": "slow", "title": "살살 감아요", "sub": "장력이 노랑이면 잠깐 쉬어도 돼요", "icon": "↻", "kind": "calm"}
	return {"key": "reel", "title": "꾹 눌러 감아요", "sub": "장력은 초록에 맞춰요", "icon": "↻", "kind": "calm"}
