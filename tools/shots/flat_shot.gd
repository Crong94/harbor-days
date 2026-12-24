extends Control
## 갯벌 화면 확인용. 스스로 물총을 보고 긁어 캔다. "-- full"이면 여덟 가지를 다 담은 채로 시작한다. 뒤에 "-- guide"를 붙이면 첫 안내부터, "-- map 분"이면 그 시각의 지도를 연다.
## "-- stat 날 방식": 한 판 해 보고 결과를 한 줄 찍고 끝낸다 (난이도 재기). 방식 top 위쪽부터 살살, slow 위쪽부터 느릿느릿, any 아무 데나 살살, rough 아무 데나 세게, real 진짜 시간에 마우스 신호로(--fixed-fps 없이)
## 실행: Godot_v4.4.1-stable_win64.exe --path . res://tools/shots/flat_shot.tscn --write-movie <폴더>/x.avi --fixed-fps 30 --quit-after 900 --resolution 720x1280

var _flat: Control
var _style := "top"
var _stat := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := OS.get_cmdline_user_args()
	GameState.day = 6
	if "stat" in args:
		_stat = true
		GameState.day = int(args[args.find("stat") + 1])
		_style = args[args.find("stat") + 2]
	for f in ["first_guest_done", "met_haesol", "flat_open", "guide_map"]:
		GameState.flags[f] = true
	if "map" in args:
		GameState.time_minutes = int(args[args.find("map") + 1])
		add_child(load("res://scenes/map/map.tscn").instantiate())
		return
	GameState.flags["guide_flat"] = not "guide" in args
	GameState.time_minutes = int(Flat.open_times(GameState.day)[0][0]) + 5
	_flat = load("res://scenes/flat/flat.tscn").instantiate()
	add_child(_flat)
	_flat.mouse_filter = Control.MOUSE_FILTER_IGNORE # 녹화 중 진짜 마우스가 끼어들지 않게
	if "full" in args:
		for id in Flat.ITEMS:
			_flat._got[id] = 12
		_flat._refresh()
		_flat._finish.call_deferred("이 자리는 다 봤어요")
	# 낙지가 하나는 있게
	if not _stat and not _flat._board.any(func(b): return b.item == "nakji"):
		_flat._board[4].merge({"item": "nakji", "phase": 0.6, "n": 1, "stone": ""}, true)
		_flat._views[4].icon.queue_free()
		_flat._views[4].tell.queue_free()
		_flat._views[4] = _flat._make_view(_flat._board[4])


var _to := -1
var _step := 0.0
var _wait := 0.0


func _process(d: float) -> void:
	if not _flat or _flat._t < 2.0:
		return
	if _flat._mode == _flat.Mode.DONE:
		if _stat:
			var left: int = _flat._board.reduce(func(a, b): return a + (0 if b.gone else 1), 0)
			print("STAT %s day%d %.0f초 담은 것 %s 잠김 %d 남음 %d" % [_style, GameState.day, _flat._t, _flat._got, _flat._sunk, left])
			get_tree().quit()
		else: # 결과를 잠깐 보고 옆 자리로
			_wait += d
			if _wait > 2.5:
				_wait = -99.0
				for b in _flat.find_children("*", "Button", true, false):
					if b.text == "옆 자리로 옮기기":
						b.pressed.emit()
		return
	_wait -= d
	if _wait > 0.0:
		return
	if _flat._mode == _flat.Mode.PULL:
		_flat._holding = not _flat._pull.tense
		_to = -1
		return
	# 달아나는 게와 남은 낙지는 톡. 조개는 긁던 손에 저절로 담긴다
	for i in _flat._board.size():
		var v: Dictionary = _flat._views[i]
		if not _flat._board[i].gone and (v.held > 0.5 or v.run > 0.0 and v.run < 1.9):
			_mouse(false, _flat._center(i))
			_mouse(true, _flat._center(i))
			_wait = 0.35
			_to = -1
			return
	if _to >= 0 and _flat._views[_to].stone: # 돌은 옆으로 민다
		var m := InputEventMouseMotion.new()
		_step += d
		m.position = _flat._board[_to].pos + Vector2(_step * 260.0, 0)
		_flat._gui_input(m)
		if _flat._push < 0:
			_mouse(false, Vector2.ZERO)
			_to = -1
			_wait = 0.4
		return
	if _to >= 0 and (_flat._board[_to].gone or _flat._views[_to].run > 0.0):
		_mouse(false, Vector2.ZERO)
		_to = -1
		_wait = 1.0 if _style == "slow" else 0.5 # 다음 자리를 보는 틈
		return
	if _to < 0:
		for i in _flat._board.size():
			var b: Dictionary = _flat._board[i]
			if b.gone or _flat._views[i].ready or _flat._views[i].run > 0.0 or not (b.stone != "" or _flat._views[i].tell.visible or _flat._patch.exposed(b.pos) > 0.15):
				continue
			if _to < 0 or (_style in ["top", "slow", "real"] and b.pos.y < _flat._board[_to].pos.y):
				_to = i
		if _to >= 0:
			_step = 0.0
			_mouse(true, _flat._board[_to].pos if _flat._views[_to].stone else _spot())
		return
	# 녹화에서는 세 번째쯤 한 번 일부러 세게
	var rough: bool = _style == "rough" or not _stat and _flat._got.size() == 2 and _flat._board[_to].alarm < 0.9
	if _style == "real":
		_step += d * 2.0
		var e := InputEventMouseMotion.new()
		e.position = _spot()
		_flat._gui_input(e)
		return
	for k in 4: # 한 프레임에 손가락 신호가 여러 번 온다
		_step += d / 4.0 * (4.6 if rough else (1.2 if _style == "slow" else 2.0))
		_flat._finger = _spot()
		_flat._drag(_spot(), d / 4.0)


func _spot() -> Vector2:
	return _flat._board[_to].pos + Vector2(sin(_step * 10.0) * 62.0, sin(_step * 2.3) * 30.0)


func _mouse(on: bool, p: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = p
	_flat._gui_input(e)
