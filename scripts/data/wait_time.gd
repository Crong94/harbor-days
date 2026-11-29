class_name WaitTime
extends RefCounted
## 낮에 시간 보내기 (2026-11-25 사용자: 아침 낚시 뒤 할 게 없어 시간이 뜬다). 지금 있는 곳이나 집에서 다음 할 일 시각까지 쉰다.
## 보여 줄 시각: 물이 좋아지는 때, 갯벌 물 빠지는 때, 낮에 열리는 이야기와 장소. 가게 문 여는 시각(18시)을 넘기지 않는다
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

const MAX := 4
const HOUR := 60
const REST := "한 시간 쉬기"


static func allowed(gs: Object, minutes: int) -> bool:
	return gs.flags.get("first_guest_done", false) and not gs.opened_today and minutes + HOUR < DayFlow.SHOP_OPEN


## 고를 수 있는 시각 [{"at": 분, "text"}] 이른 순서. 같은 시각은 한 줄로 묶는다
static func options(gs: Object, minutes: int) -> Array:
	if not allowed(gs, minutes):
		return []
	var day: int = gs.day
	var found := {} # 분 → [글...]
	if not gs.day_fished:
		_put(found, Tide.best_start(day), "낚시 물이 좋은 때")
	if gs.flags.get("flat_open", false):
		for t in Flat.open_times(day):
			_put(found, int(t[0]), "갯벌 물 빠짐")
	for ev in Story.all():
		if not ev.has("time") or not Locations.is_unlocked(ev.place, gs.flags):
			continue
		if Story.pending(ev.place, day, int(ev.time[0]), gs.flags).get("id", "") == ev.id:
			_put(found, int(ev.time[0]), str(Locations.get_loc(ev.place).name) + " 이야기")
	for id in Places.MINUTES:
		if Locations.is_unlocked(id, gs.flags) and not Places.done_today(gs, id) and not Places.is_open(gs, id, minutes):
			for at in [9 * 60, 14 * 60]:
				if at > minutes and Places.is_open(gs, id, at):
					_put(found, at, str(Locations.get_loc(id).name))
					break
	var out := []
	var keys := found.keys()
	keys.sort()
	for k in keys:
		if k > minutes and k < DayFlow.SHOP_OPEN and out.size() < MAX:
			out.append({"at": k, "text": ", ".join(PackedStringArray(found[k]))})
	out.append({"at": minutes + HOUR, "text": REST})
	return out


static func _put(found: Dictionary, at: int, text: String) -> void:
	if not found.has(at):
		found[at] = []
	if not text in found[at] and found[at].size() < 2:
		found[at].append(text)
