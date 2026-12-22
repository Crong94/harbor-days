extends Control
## 부탁 받는 흐름 자동 확인 (12-22). 지도의 개인 이야기와 순덕 할머니 부탁을 받고, 거절하고, 전해 본다.
## 저장 기록을 덮지 않게 APPDATA를 임시 폴더로 바꿔 실행한다. 인자: -- <map_yes|map_no|sundeok> <저장할 png>

var _node: Node
var _mode := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mode = OS.get_cmdline_user_args()[0]
	GameState.day = 4
	GameState.time_minutes = 10 * 60
	for f in ["first_guest_done", "met_sundeok", "met_junho"]:
		GameState.flags[f] = true
	for g in Guides.LIST:
		GameState.flags["guide_" + g] = true
	GameState.flags["vip_next"] = 99
	GameState.inventory = [{"id": "noraemi", "size": 22.0, "day": 4}]
	_node = load("res://scenes/village/sundeok_house.tscn" if _mode == "sundeok" else "res://scenes/map/map.tscn").instantiate()
	add_child(_node)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find(t: String) -> Button:
	for b in get_tree().root.find_children("*", "Button", true, false):
		if b.text == t and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			return b
	return null


## 대사를 넘기며 그 글의 단추가 나올 때까지 기다렸다 누른다
func _press(t: String) -> bool:
	for i in 60:
		var b := _find(t)
		if b:
			b.pressed.emit()
			return true
		_tap()
		await _wait(8)
	print("못 찾은 단추: ", t)
	return false


func _tap() -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = Vector2(300, get_viewport_rect().size.y - 90)
		e.global_position = e.position
		get_viewport().push_input(e, true)


func _shot() -> void:
	await _wait(20)
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1])


func _run() -> void:
	await _wait(20)
	if _mode == "sundeok":
		await _press("다음에요")
		print("거절 뒤 받음 ", Coop.took(GameState))
		await _press("부탁 다시 듣기")
		await _press("도와줄게요")
		print("받음 ", Coop.took(GameState), " 목록 ", Quests.sub_quests(GameState).map(func(q): return q.title + " / " + q.goal + " / " + q.progress))
		for i in 60:
			if _find("부탁 전하기"):
				break
			_tap()
			await _wait(8)
		await _shot()
		await _press("부탁 전하기")
		print("전한 수 ", GameState.sundeok_quest, " 친밀도 ", GameState.friendship.get("최순덕", 0))
	else:
		_node._selected = "tackle"
		_node._action = "talk"
		_node._travel()
		for i in 60:
			if _find("도와줄게요"):
				break
			_tap()
			await _wait(8)
		await _shot()
		await _press("도와줄게요" if _mode == "map_yes" else "다음에요")
		print("앱 시작 ", GameState.flags.get("app_junho", false), " 오늘 또 물음 ", not Story.pending("tackle", 4, 600, GameState.flags).is_empty(), " 내일 ", Story.pending("tackle", 5, 600, GameState.flags).get("id", ""))
		for i in 12:
			_tap()
			await _wait(8)
		print("부탁 창 닫힘 ", _find("도와줄게요") == null)
	get_tree().quit()
