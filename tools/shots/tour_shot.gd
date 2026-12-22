extends Control
## 전체 점검용. 장면 하나를 초반(early)이나 중반(mid) 상태로 띄워 한 장 찍고 끝낸다.
## 저장 기록을 덮지 않게 APPDATA를 임시 폴더로 바꿔 실행한다.
## 실행: APPDATA=<임시 폴더> Godot_v4.4.1-stable_win64.exe --path . res://tools/shots/tour_shot.tscn --fixed-fps 30 --resolution 720x1280 -- <장면 경로> <early|mid|night(영업 끝난 21시)> <저장할 png> [tap]
## tap: 대사를 넘기며 부탁 창이 뜰 때까지 가서 찍는다

var _n := 0
var _out := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var a := OS.get_cmdline_user_args()
	_out = a[2]
	var gs := GameState
	gs.day = 3
	gs.time_minutes = 10 * 60
	gs.flags["first_guest_done"] = true
	gs.flags["met_sundeok"] = true
	if a[1] != "early":
		gs.day = 24
		gs.time_minutes = 16 * 60 + 30
		gs.money = 12_345_678
		gs.reputation = 95
		gs.shop_grade = 4
		gs.hens = 3
		gs.chicken_feed = 5
		gs.coop_eggs = 2
		gs.sundeok_quest = 3
		for f in ["met_haesol", "flat_open", "sera_joined", "sera_first_shift", "pet_cat", "pet_gull", "pet_dog", "pet_otter"]:
			gs.flags[f] = true
		for g in Guides.LIST:
			gs.flags["guide_" + g] = true
		gs.pets = {"cat": 6, "gull": 1, "dog": 3, "otter": 2}
		gs.seafood = {"bajirak": 12, "dongjuk": 4, "gul": 3, "ge": 5, "nakji": 2}
		gs.staff = {"serve": "yeoul"}
		for k in 10:
			gs.inventory.append({"id": ["bolak", "mangsang", "noraemi"][k % 3], "size": 18.0 + k, "day": 24 - k % 3})
	if a[1] == "night":
		gs.time_minutes = 21 * 60
		gs.opened_today = true
		gs.current_location = "shop"
	get_tree().root.child_entered_tree.connect(func(n): print("장면 바뀜: ", n.name))
	add_child(load(a[0]).instantiate())


func _process(_d: float) -> void:
	_n += 1
	var tap := OS.get_cmdline_user_args().size() > 3
	if tap and _n % 12 == 0 and _n < 160:
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = Vector2(300, get_viewport_rect().size.y - 90)
			e.global_position = e.position
			get_viewport().push_input(e, true)
	if _n == (210 if tap else 100):
		get_viewport().get_texture().get_image().save_png(_out)
		get_tree().quit()
