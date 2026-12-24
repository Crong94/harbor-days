extends Control
## 식당 저녁 영업을 처음부터 장부까지 화면을 눌러서 논다 (12-22). 누른 자리가 뜻대로 먹었는지 세고 몇 초마다 찍는다.
## 저장 기록을 덮지 않게 APPDATA를 임시 폴더로 바꿔 실행한다.
## 실행: APPDATA=<임시 폴더> Godot --path . res://tools/shots/service_play.tscn --fixed-fps 30 --resolution 720x1280 -- <early|mid> <저장할 폴더> [알아채는 초=0.4] [찍는 간격 초=3]
## 다섯째 값이 collect면 접시를 둘씩 모아서 나른다 (쟁반 확인)
## 알아채는 초를 99로 주면 아무것도 누르지 않는다 (화난 손님 화면 확인)

var _s: Control
var _dir := ""
var _react := 0.4
var _gap := 3.0
var _collect := false
var _seen := {}
var _count := {}
var _shots := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var a := OS.get_cmdline_user_args()
	_dir = a[1]
	mouse_filter = Control.MOUSE_FILTER_IGNORE # 바탕이 누르기를 삼키지 않게
	_react = float(a[2]) if a.size() > 2 else 0.4
	_gap = float(a[3]) if a.size() > 3 else 3.0
	_collect = a.size() > 4 and a[4] == "collect"
	var gs := GameState
	for g in Guides.LIST:
		gs.flags["guide_" + g] = true
	for f in ["first_guest_done", "met_sundeok"]:
		gs.flags[f] = true
	gs.day = 2
	gs.time_minutes = 17 * 60 + 40
	var fish := [["bolak", 17], ["mangsang", 19], ["noraemi", 21], ["bolak", 20], ["mangsang", 16], ["bolak", 18], ["noraemi", 24]]
	if a[0] == "mid":
		gs.day = 24
		gs.reputation = 95
		gs.shop_grade = 4
		gs.money = 1_234_500
		for f in ["sera_joined", "sera_first_shift", "met_haesol", "recipe_fish_fry"]:
			gs.flags[f] = true
		gs.staff = {"serve": "yeoul", "clean": "bonghui"}
		gs.staff_days = {"yeoul": 6, "bonghui": 6}
		gs.friendship = {"최순덕": 40, "박만수": 30, "김복자": 30}
		gs.produce = {"daepa": 6, "mu": 6, "gochu": 4}
		gs.seafood = {"bajirak": 6}
		gs.tank_level = 1
		gs.tank = [{"id": "gamseongdom", "size": 38.0, "day": 24, "alive": true}]
		gs.flags["vip_plan"] = {"day": 24, "name": "박만수", "fish": "gamseongdom", "style": "raw", "trait": "fresh", "told": true}
		fish = [["bolak", 17], ["mangsang", 19], ["noraemi", 21], ["bolak", 20], ["nongeo", 48], ["bolak", 18], ["noraemi", 24], ["ureok", 30],
			["mangsang", 22], ["bolak", 22], ["noraemi", 26], ["mangsang", 17], ["bolak", 19], ["noraemi", 20]]
	for f in fish:
		gs.inventory.append({"id": f[0], "size": float(f[1]), "day": gs.day})
	_s = load("res://scenes/restaurant/service.tscn").instantiate()
	add_child(_s)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _add(k: String, n := 1) -> void:
	_count[k] = int(_count.get(k, 0)) + n


func _tap(p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)


func _find(t: String) -> Button:
	for b in get_tree().root.find_children("*", "Button", true, false):
		if b.text == t and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null


func _shot(name: String) -> void:
	_shots += 1
	get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [_dir, _shots, name], 0.85)


## 대사를 넘기며 그 단추가 나올 때까지
func _until(t: String, tries := 90) -> Button:
	for i in tries:
		var b := _find(t)
		if b:
			await _wait(15)
			return b
		_tap(Vector2(300, size.y - 90))
		await _wait(8)
	print("못 찾은 단추: ", t)
	return null


func _noticed(key: String) -> bool:
	if not _seen.has(key):
		_seen[key] = _s._floor.logic.time
	return _s._floor.logic.time - float(_seen[key]) >= _react


## 사람처럼 하나 누른다: 접시 → 급한 주문 → 빈 그릇
func _play_once() -> void:
	var f: DiningFloor = _s._floor
	var l: DiningLogic = f.logic
	if l._task_count() >= DiningLogic.MAX_TASKS:
		return
	# 모으는 사람: 다른 접시가 곧 나오면(화구에 있으면) 기다렸다 이어 누른다
	var hold: bool = _collect and l._task_count() == 0 and l.pass_dishes.size() == 1 and l.sera_dish < 0 and not l.cooking.is_empty()
	for i in 0 if hold else l.pass_dishes.size():
		var gd: int = l.pass_dishes[i]
		if not l._dish_reserved(gd) and _noticed("d%d" % gd):
			_tap(f._card_rect(gd).get_center())
			_add("접시 맞음" if l._dish_reserved(gd) else "접시 빗나감")
			return
	if _collect and l._task_count() == 1 and l.sera_dish >= 0 and not l._dish_reserved(l.sera_dish):
		_tap(f._card_rect(l.sera_dish).get_center())
		_add("들고 오는 접시")
		return
	var best := -1
	for gi in l.guests.size():
		if l.wants_order(gi) and not l.order_reserved(gi) and _noticed("o%d" % gi):
			if best < 0 or l.guests[gi].patience - l.guests[gi].wait < l.guests[best].patience - l.guests[best].wait:
				best = gi
	if best >= 0:
		_tap(f._bubble_pos(best))
		var ok := l.order_reserved(best)
		_add("주문 맞음" if ok else "주문 빗나감")
		if not ok:
			print("주문 빗나감: 자리 ", l.guests[best].seat)
		return
	for gi in l.guests.size():
		if l.wants_water(gi) and not l.water_reserved(gi) and _noticed("w%d" % gi):
			_tap(f._bubble_pos(gi))
			_add("물 맞음" if l.water_reserved(gi) else "물 빗나감")
			return
	if l.queue.size() >= 2 and _noticed("r%d" % l.queue.back()):
		var last: int = l.queue.back()
		_tap(f._card_rect(last).get_center())
		_add("먼저 하기 맞음" if l.queue[0] == last else "먼저 하기 빗나감")
		return
	for seat in l.dirty:
		if not l._seat_reserved(seat) and _noticed("c%d-%d" % [seat, int(l.dirty[seat] * 10)]):
			_tap(f._plate_pos(seat))
			_add("치우기 맞음" if l._seat_reserved(seat) else "치우기 빗나감")
			if not l._seat_reserved(seat):
				print("치우기 빗나감: 자리 ", seat)
			return


func _run() -> void:
	await _wait(20)
	_shot("문열기")
	var go: Button = await _until("문 열기")
	if go == null:
		get_tree().quit(1)
		return
	_shot("메뉴판")
	var au := _find("알아서 고르기")
	if au:
		au.pressed.emit()
		await _wait(10)
		_shot("메뉴판_알아서")
		go = _find("문 열기")
	_s._open_staff()
	await _wait(12)
	_shot("메뉴판_알바")
	_find("닫기").pressed.emit()
	await _wait(12)
	_shot("메뉴판_돌아옴")
	go = _find("문 열기")
	print("메뉴판 높이 ", _s._plan_body.get_parent().size.y, " 문 열기 아래끝 ", go.get_global_rect().end.y)
	go.pressed.emit()
	await _wait(5)
	if not _s.special.is_empty() and _s.step == _s.Step.SPECIAL_TALK:
		await _until("요리를 골라요")
		_shot("특별손님_고르기")
		_s._pick_dish = _s._dish_choices().back()
		_s._fill_serve()
		await _wait(5)
		_shot("특별손님_골랐음")
		_find("세라에게 주문").pressed.emit()
		await _wait(60)
		_shot("특별손님_굽기")
		await _wait(70)
		_shot("특별손님_완성")
	while _s.step != _s.Step.REGULARS or not _s._floor._started:
		_tap(Vector2(300, size.y - 90))
		await _wait(8)
	var f: DiningFloor = _s._floor
	var l: DiningLogic = f.logic
	var next := 0.0
	var n := 0
	var idle := 0
	var tray_n := 0
	var frames := 0
	while not f._done:
		await get_tree().process_frame
		n += 1
		frames += 1
		idle += int(l.idle())
		if n >= 11:
			n = 0
			_play_once()
		if not l.tray.is_empty() and l.holding >= 0:
			tray_n += 1
			if tray_n in [10, 22, 34]:
				_shot("두접시")
		if l.time >= next:
			next += _gap
			_shot("%03d초" % int(l.time))
	print("영업 %.0f초 · 할 일 없음 %d%% · 접대 %d · 하트 %d · 화남 %d · 잇기 %d · 매출 %d · 누르기 %s" % [l.time, 100 * idle / maxi(frames, 1),
		l.served.size(), l.served.filter(func(x): return x.heart).size(), l.angry, l.best_combo, l.sales, _count])
	print("목표 ", ServiceGoals.summary(l.goals, l).map(func(g): return [g.text, g.done]))
	await _wait(70)
	_shot("장부")
	print("장부 아래끝 ", _s._night_btn.get_global_rect().end.y, " / ", size.y)
	_s._open_staff()
	await _wait(12)
	_shot("알바")
	_s._staff_panel.hide()
	_s._open_decor()
	await _wait(12)
	_shot("꾸미기")
	_s._decor_panel.hide()
	_s._ledger.show()
	_find("내역 보기").pressed.emit()
	await _wait(12)
	_shot("내역")
	get_tree().quit()
