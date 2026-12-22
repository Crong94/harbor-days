extends Control
## 갯벌 화면 확인용. 스스로 낌새를 보고 캔다. 뒤에 "-- guide"를 붙이면 첫 안내부터, "-- map 분"이면 그 시각의 지도를 연다.
## 실행: Godot_v4.4.1-stable_win64.exe --path . res://tools/shots/flat_shot.tscn --write-movie <폴더>/x.avi --fixed-fps 30 --quit-after 900 --resolution 720x1280

var _flat: Control
var _seen := {}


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
	# 낙지 구멍이 하나는 있게
	if not _flat._board.any(func(s): return s.item == "nakji"):
		_flat._board[9].merge({"item": "nakji", "small": false}, true)
		_flat._views[9].root.queue_free()
		_flat._views[9] = _flat._make_view(9)
		_flat._layout()


func _process(_d: float) -> void:
	if not _flat or _flat._t < 2.5:
		return
	match _flat._mode:
		0: # 낌새가 막 보인 구멍. 낙지, 게, 조개를 번갈아
			var want: Array = ["nakji", "shell", "crab"]
			for k in 3:
				var kind: String = want[(_flat._digs + k) % 3]
				for i in _flat._board.size():
					if Flat.kind_of(_flat._board[i].item) == kind and Flat.tell_on(_flat._board[i], _flat._t):
						_press(_flat._center(i), true)
						return
		1:
			# 세 번째는 가끔 빗나간다
			var w: float = Flat.ZONES[_flat._stroke]
			if Flat.in_zone(_flat._needle, _flat._zone + w * 0.2, w * 0.6):
				_press(_flat._center(_flat._at), true)
		2:
			_flat._holding = not _flat._pull.tense


func _press(p: Vector2, on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = p
	_flat._gui_input(e)
