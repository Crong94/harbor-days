extends Control
## 갯벌 화면 확인용. 스스로 물총을 보고 긁어 캔다. 뒤에 "-- guide"를 붙이면 첫 안내부터, "-- map 분"이면 그 시각의 지도를 연다.
## 실행: Godot_v4.4.1-stable_win64.exe --path . res://tools/shots/flat_shot.tscn --write-movie <폴더>/x.avi --fixed-fps 30 --quit-after 900 --resolution 720x1280

var _flat: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := OS.get_cmdline_user_args()
	GameState.day = 6
	for f in ["first_guest_done", "met_haesol", "flat_open", "guide_map"]:
		GameState.flags[f] = true
	if "map" in args:
		GameState.time_minutes = int(args[args.find("map") + 1])
		add_child(load("res://scenes/map/map.tscn").instantiate())
		return
	GameState.flags["guide_flat"] = not "guide" in args
	GameState.time_minutes = int(Flat.open_times(6)[0][0]) + 5
	_flat = load("res://scenes/flat/flat.tscn").instantiate()
	add_child(_flat)
	_flat.mouse_filter = Control.MOUSE_FILTER_IGNORE # 녹화 중 진짜 마우스가 끼어들지 않게
	# 낙지가 하나는 있게
	if not _flat._board.any(func(b): return b.item == "nakji"):
		_flat._board[4].merge({"item": "nakji", "phase": 0.6}, true)
		_flat._views[4].icon.queue_free()
		_flat._views[4].tell.queue_free()
		_flat._views[4] = _flat._make_view(_flat._board[4])


var _to := -1
var _step := 0.0
var _wait := 0.0


## 물총을 보고 한 곳씩 살살 긁는다. 세 번째 조개는 일부러 세게
func _process(d: float) -> void:
	if not _flat or _flat._t < 2.0 or _flat._mode == _flat.Mode.DONE:
		return
	_wait -= d
	if _wait > 0.0:
		return
	if _flat._mode == _flat.Mode.PULL:
		_flat._holding = not _flat._pull.tense
		return
	for i in _flat._board.size():
		if not _flat._board[i].gone and (_flat._views[i].ready or _flat._views[i].run > 0.0 and _flat._views[i].run < 1.8):
			_mouse(false, _flat._center(i))
			_mouse(true, _flat._center(i))
			_wait = 0.35
			_to = -1
			return
	if _to >= 0 and (_flat._board[_to].gone or _flat._views[_to].run > 0.0):
		_mouse(false, Vector2.ZERO)
		_to = -1
		return
	if _to < 0:
		for i in _flat._board.size():
			# 드러나다 만 것부터
			var half: bool = not _flat._board[i].gone and _flat._patch.exposed(_flat._board[i].pos) > 0.15
			if _flat._views[i].tell.visible or half:
				_to = i
				_step = 0.0
				_mouse(true, _spot())
				return
		return
	var rough: bool = _flat._got.size() == 2 and _flat._board[_to].scared == 0
	_step += d * (3.6 if rough else 1.0)
	_flat._drag(_spot(), d)


func _spot() -> Vector2:
	return _flat._board[_to].pos + Vector2(sin(_step * 10.0) * 62.0, sin(_step * 2.3) * 30.0)


func _mouse(on: bool, p: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = p
	_flat._gui_input(e)
