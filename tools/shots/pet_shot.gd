extends Control
## 펫 화면 확인용. 수첩 펫 탭을 연다. 뒤에 "-- name"을 붙이면 지도 위 고양이 이름 짓기 창을 연다.
## 실행: Godot_v4.4.1-stable_win64.exe --path . res://tools/shots/pet_shot.tscn --write-movie <폴더>/x.png --fixed-fps 30 --quit-after 40 --resolution 720x1280


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.day = 12
	GameState.flags["first_guest_done"] = true
	if "name" in OS.get_cmdline_user_args():
		var map: Node = load("res://scenes/map/map.tscn").instantiate()
		add_child(map)
		await get_tree().process_frame
		map._ask_pet_name(PetDB.EVENTS[0], "shop", true)
		return
	GameState.pet_name = "멸치"
	GameState.flags["pet_cat"] = true
	GameState.flags["pet_gull"] = true
	GameState.pets = {"cat": 6, "gull": 1}
	GameState.pet_day = {"cat": 12}
	var base := ColorRect.new()
	base.color = Color("1e1826")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	var menu := GameMenu.new()
	add_child(menu)
	menu.open("pet")
