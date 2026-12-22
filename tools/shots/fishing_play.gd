extends Control
## 낚시를 화면을 눌러서 논다 (12-22). 던지기, 챔질, 다섯 동작 버티기, 카드 닫기까지 사람처럼 늦게 알아채며 하고 몇 초마다 찍는다.
## 저장 기록을 덮지 않게 APPDATA를 임시 폴더로 바꿔 실행한다.
## 실행: APPDATA=<임시 폴더> Godot --path . res://tools/shots/fishing_play.tscn --fixed-fps 30 --disable-vsync --resolution 720x1280 -- <day|night|late(밤 끝 18분)|rocks> <저장할 폴더> [알아채는 초=0.35] [찍는 간격 초=4] [걸 어종, 없으면 ""] [끝낼 초=400] [날씨 sunny|rain|windy]

const S := FishingLogic.State
var _f: Control
var _dir := ""
var _react := 0.35
var _gap := 4.0
var _only := ""
var _t := 0.0
var _next := 0.0
var _shots := 0
var _down := false
var _at := Vector2(360, 900)
var _key := ""
var _key_t := 0.0
var _count := {}
var _state := -1
var _hp := 1.0
var _state_t := {}
var _tap_t := 0.0
var _reel_from := 0.0
var _limit := 400.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := OS.get_cmdline_user_args()
	_dir = a[1]
	_react = float(a[2]) if a.size() > 2 else 0.35
	_gap = float(a[3]) if a.size() > 3 else 4.0
	_only = a[4] if a.size() > 4 else ""
	_limit = float(a[5]) if a.size() > 5 else 400.0
	var gs := GameState
	for g in Guides.LIST:
		gs.flags["guide_" + g] = true
	for f in ["first_fishing_done", "first_guest_done", "met_mansu", "fight_coach_done"]:
		gs.flags[f] = true
	gs.day = 9
	if a.size() > 6: # 그 날씨인 첫날로 (windy는 바람 부는 날)
		while not (SeaDay.of(gs.day).get("windy", false) if a[6] == "windy" else SeaDay.of(gs.day).weather == a[6]):
			gs.day += 1
	gs.time_minutes = {"night": 21 * 60 + 30, "late": 23 * 60 + 12}.get(a[0], 9 * 60)
	gs.current_location = "rocks" if a[0] == "rocks" else "breakwater"
	gs.equipped_rod = "rod_3"
	gs.equipped_reel = "reel_3"
	gs.tank_level = 1 if a[0] in ["night", "late"] else 0
	gs.opened_today = a[0] in ["night", "late"]
	gs.baits["krill"] = 60
	_f = load("res://scenes/fishing/fishing.tscn").instantiate()
	add_child(_f)


func _add(k: String) -> void:
	_count[k] = int(_count.get(k, 0)) + 1


func _mouse(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	e.global_position = p
	get_viewport().push_input(e, true)
	_down = down
	_at = p


func _hold(want: bool) -> void:
	if want != _down:
		_mouse(Vector2(360, 900), want)


func _drag(to: Vector2) -> void:
	if not _down:
		_mouse(Vector2(360, 900), true)
	if _at.distance_to(to) < 2.0:
		return
	var e := InputEventMouseMotion.new()
	e.position = to
	e.global_position = to
	e.relative = to - _at
	get_viewport().push_input(e, true)
	_at = to


func _shot(n: String) -> void:
	_shots += 1
	get_viewport().get_texture().get_image().save_jpg("%s/%03d_%s.jpg" % [_dir, _shots, n], 0.8)


## 같은 상황이 알아채는 시간만큼 이어졌는지
func _saw(k: String) -> bool:
	return k == _key and _t - _key_t >= _react


func _process(dt: float) -> void:
	_t += dt
	if _f == null or not is_instance_valid(_f) or not _f.is_inside_tree():
		_end("장면이 끝남")
		return
	var l: FishingLogic = _f.logic
	if _t >= _next:
		_next = _t + _gap
		_shot("%03d초_%s%s" % [int(_t), S.keys()[l.state], "_" + l.move if l.move != "" else ""])
	if _t > _limit or (l.state == S.REELING and _t - _reel_from > 60.0):
		_end("시간 지남 (한 마리에 60초 넘게 걸리면 멈춘 것)")
		return
	var k := "%d%s%d" % [l.state, l.move, l.run_dir]
	if k != _key:
		_key = k
		_key_t = _t
	var pk := S.keys()[l.state] as String
	_state_t[pk] = float(_state_t.get(pk, 0.0)) + dt
	if l.state != _state:
		if l.state == S.REELING:
			_hp = l.fish_hp
			_reel_from = _t
			print("%.1f 걸림 %s %.1fcm" % [_t, l.fish_id, l.fish_size])
		elif l.state == S.FAILED:
			_add("실패 " + l.fail_reason)
			print("%.1f 실패 %s" % [_t, l.fail_reason])
		elif l.state == S.CAUGHT:
			_add("잡음")
			print("%.1f 잡음 %s %.1fcm" % [_t, l.fish_id, l.fish_size])
		_state = l.state
	if _f._summary.visible:
		if _f._summary.modulate.a < 1.0:
			return
		_shot("요약")
		print("조과 단추: ", _f._summary_btn.text)
		_end("요약까지")
		return
	if _f._tip.visible or _f._coach_pause:
		_add("멈춤 안내")
		_f._coach_ok.pressed.emit() if _f._coach_pause else _f._close_tip()
		_mouse(Vector2(360, 900), false)
		return
	if _f._in_story:
		_mouse(Vector2(300, 1190), not _down)
		return
	if _f._box_sheet.visible:
		_shot("아이스박스")
		for b in _f._box_sheet.find_children("*", "Button", true, false):
			if b.text == "놓아주기" and not b.is_queued_for_deletion():
				b.pressed.emit()
				break
		return
	match l.state:
		S.READY:
			_hold(_t - _key_t > 0.4)
		S.CHARGING:
			_hold(absf(l.power * l.cast_mult - l.point_depth) > 0.04)
		S.CASTING:
			_hold(false)
		S.WAITING:
			_hold(false)
			if not _only.is_empty():
				l.fish_id = _only
		S.BITE:
			if _saw(_key) and not _down:
				_mouse(Vector2(360, 900), true)
		S.REELING:
			_fight(l)
		S.CAUGHT:
			_hold(false)
			if _f._card_root.visible and _f._card_lock <= 0.0:
				_shot("카드")
				if _f._card_keep.disabled:
					_f._free_catch()
				else:
					_f._keep_catch()
	if l.state == S.REELING and _state == S.REELING:
		if l.fish_hp > _hp + 0.02 and _t - _reel_from > 0.1:
			_add("체력이 되살아남")
			print("%.1f 체력 %.2f → %.2f (%s)" % [_t, _hp, l.fish_hp, l.move])
			_shot("체력되살아남")
		_hp = l.fish_hp


func _fight(l: FishingLogic) -> void:
	if l.move != "" and _saw(_key):
		match l.move:
			"side":
				_drag(Vector2(360 - 120 * l.run_dir, 900))
			"dive":
				_drag(Vector2(360, 1020))
			"run":
				_hold(false)
			"shake":
				_tap_t += get_process_delta_time()
				if _tap_t > 0.16:
					_tap_t = 0.0
					_hold(not _down)
			"jump":
				_hold(true)
		return
	if l.move == "" and _down and _at != Vector2(360, 900):
		_drag(Vector2(360, 900))
	if l.exhausted or l.tension < 0.45:
		_hold(true)
	elif l.tension > 0.7:
		_hold(false)


func _end(why: String) -> void:
	set_process(false)
	print("── %s, %.0f초" % [why, _t])
	for k in _count:
		print("  ", k, " ", _count[k])
	for k in _state_t:
		print("  시간 %s %.0f초" % [k, _state_t[k]])
	get_tree().quit()
