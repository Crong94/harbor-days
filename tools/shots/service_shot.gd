extends Control
## 영업 판 자동 녹화용 (사람 손 없이 autoplay로 논다).
## 실행: Godot_v4.4.1-stable_win64.exe --path . res://tools/shots/service_shot.tscn --write-movie <폴더>/x.avi --fixed-fps 30 --quit-after 1500 --resolution 720x1280

var _floor: DiningFloor


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.day = 5
	GameState.flags["sera_joined"] = true
	GameState.flags["sera_first_shift"] = true
	GameState.staff = {"serve": "yeoul"}
	GameState.inventory = []
	for id in ["bolak", "bolak", "mangsang", "noraemi", "bolak", "mangsang", "noraemi", "bolak", "mangsang", "bolak"]:
		GameState.inventory.append({"id": id, "size": 20.0, "day": 5})
	var base := ColorRect.new()
	base.color = Color("1e1826")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	var bg := UiKit.cover_art(DiningFloor.BG)
	if bg:
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(bg)
	_floor = DiningFloor.new()
	add_child(_floor)
	_floor.prepare()
	_floor.autoplay_react = 0.4
	_floor.start(GameState.day, GameState.inventory)
