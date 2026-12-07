extends Control
## 타이틀 화면. 세로 화면 위쪽에 제목, 아래쪽에 시작 버튼.
## 배경: bg_title (사용자에게 받음). 없으면 방파제 밤 그림(bg_fishing_night)을 쓴다.
## 저장 슬롯 세 칸 (SaveGame.SLOTS). 이어하기는 가장 최근 슬롯, 저장 슬롯 창에서 고르거나 지우거나 새로 시작한다.

const NEXT_SCENE := "res://scenes/prologue/resignation.tscn"
const MAP_SCENE := "res://scenes/map/map.tscn"
const VERSION := "v0.5"

var _bg: TextureRect
var _bottom: VBoxContainer
var _sheet: Control


func _ready() -> void:
	var art := "bg_title" if ArtSlot.has_art("bg_title") else "bg_fishing_night"
	_bg = UiKit.cover_art(art)
	if _bg:
		add_child(_bg)
		_slow_zoom()
	add_child(UiKit.shade([[0.0, 0.7], [0.36, 0.0], [0.62, 0.0], [1.0, 0.92]]))

	# 위: 제목
	var top := UiKit.vbox(UiKit.SPACE_SM)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 150
	top.offset_bottom = 420
	add_child(top)
	var kicker := UiKit.text("물빛울포 이야기", "label", UiKit.SUN, HORIZONTAL_ALIGNMENT_CENTER)
	kicker.add_theme_constant_override("outline_size", 0)
	top.add_child(UiKit.shadowed(kicker, Color(0, 0, 0, 0.4), 1))
	var title := UiKit.shadowed(UiKit.text("오늘의 바다", "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER), Color(UiKit.NAVY_DEEP, 0.6), 4)
	top.add_child(title)
	var sub := UiKit.shadowed(UiKit.text("물때 맞춰 삽니다", "h1", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER), Color(0, 0, 0, 0.4), 2)
	sub.add_theme_font_override("font", UiKit.font("serif"))
	sub.add_theme_font_size_override("font_size", 26)
	top.add_child(sub)

	# 아래: 시작
	_bottom = UiKit.vbox(UiKit.SPACE_LG)
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.offset_top = -420
	_bottom.offset_bottom = -56
	_bottom.alignment = BoxContainer.ALIGNMENT_END
	add_child(_bottom)
	_build_bottom()

	Sound.play_bgm("title")
	UiKit.fade_in(self, 1.0)
	UiKit.rise_in(top, 0.3, 24.0)
	UiKit.rise_in(_bottom, 0.8, 24.0)
	# 화면 확인용: --slots를 붙여 실행하면 슬롯 창을 바로 연다
	if "--slots" in OS.get_cmdline_user_args():
		_open_slots()


## 아래쪽 단추들. 저장이 있으면 이어하기(가장 최근 슬롯)와 저장 슬롯, 없으면 새로 시작 하나
func _build_bottom() -> void:
	for c in _bottom.get_children():
		c.queue_free()
	var latest := SaveGame.latest_slot()
	var first: Button
	if latest > 0:
		var saved := SaveGame.read(SaveGame.slot_path(latest))
		var cont := _big_button("이어하기", "primary")
		cont.pressed.connect(func():
			Sound.play_sfx("tap")
			GameState.use_slot(latest)
			GameState.load_game()
			UiKit.go_to(self, MAP_SCENE))
		_bottom.add_child(cont)
		_bottom.add_child(UiKit.text("슬롯 %d · %s" % [latest, _summary(saved)], "caption", UiKit.FOAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
		var pick := _big_button("저장 슬롯", "glass")
		pick.pressed.connect(func():
			Sound.play_sfx("tap")
			_open_slots())
		_bottom.add_child(pick)
		first = cont
	else:
		var start := _big_button("새로 시작", "primary")
		start.pressed.connect(func(): _start_new(1))
		_bottom.add_child(start)
		first = start
	_bottom.add_child(UiKit.gap(8))
	_bottom.add_child(UiKit.text("오늘 잡은 물고기로 내일을 살아간다", "caption", UiKit.FOAM_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	_bottom.add_child(UiKit.text(VERSION, "caption", Color(UiKit.FOAM, 0.4), HORIZONTAL_ALIGNMENT_CENTER))
	first.grab_focus()


func _big_button(t: String, kind: String) -> Button:
	var b := UiKit.action(t, kind)
	b.custom_minimum_size = Vector2(420, 64)
	b.add_theme_font_size_override("font_size", 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b


## 저장 한 줄 요약: 날짜 · 가게 이름
func _summary(saved: Dictionary) -> String:
	return "%s · %s" % [Calendar.text(int(saved.get("day", 1))), str(saved.get("shop_name", ""))]


func _start_new(slot: int) -> void:
	Sound.play_sfx("tap")
	GameState.use_slot(slot)
	GameState.reset_game()
	UiKit.go_to(self, NEXT_SCENE)


func _load_slot(slot: int) -> void:
	Sound.play_sfx("tap")
	GameState.use_slot(slot)
	if GameState.load_game():
		UiKit.go_to(self, MAP_SCENE)


# ─── 저장 슬롯 창 ───────────────────────────────────

## 아래에서 올라오는 창. 슬롯 세 칸: 찬 칸은 불러오기와 지우기, 빈 칸은 새로 시작
func _open_slots() -> void:
	if _sheet:
		_sheet.queue_free()
	_sheet = Control.new()
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)
	var dim := UiKit.scrim(0.55)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_close_slots())
	_sheet.add_child(dim)
	var panel := UiKit.paper_panel(UiKit.SPACE_LG, UiKit.RADIUS_LG)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 16
	panel.offset_right = -16
	panel.offset_bottom = -20
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sheet.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	v.add_child(UiKit.text("저장 슬롯", "h2", UiKit.INK))
	v.add_child(UiKit.text("마을 지도에 갈 때마다 고른 슬롯에 저절로 저장돼요", "caption", UiKit.INK_SOFT))
	v.add_child(UiKit.gap(4))
	var latest := SaveGame.latest_slot()
	var all := SaveGame.slots()
	for i in all.size():
		v.add_child(_slot_card(i + 1, all[i], i + 1 == latest))
	v.add_child(UiKit.gap(4))
	var close := UiKit.action("닫기", "secondary")
	close.custom_minimum_size = Vector2(0, 64)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(func():
		Sound.play_sfx("tap")
		_close_slots())
	v.add_child(close)
	UiKit.rise_in(panel, 0.0, 40.0)


func _close_slots() -> void:
	if _sheet:
		_sheet.queue_free()
		_sheet = null


func _slot_card(n: int, saved: Dictionary, latest: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.chunky(UiKit.PAPER_DEEP if saved.is_empty() else Color.WHITE, UiKit.RADIUS_MD, UiKit.SPACE_LG, 3))
	var row := UiKit.hbox(UiKit.SPACE_MD)
	card.add_child(row)
	var info := UiKit.vbox(UiKit.SPACE_XS)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	var head := UiKit.hbox(UiKit.SPACE_SM)
	head.add_child(UiKit.text("슬롯 %d" % n, "title", UiKit.INK if not saved.is_empty() else UiKit.INK_MUTED))
	if latest:
		head.add_child(UiKit.badge("최근"))
	info.add_child(head)
	if saved.is_empty():
		info.add_child(UiKit.text("비어 있어요", "caption", UiKit.INK_MUTED))
		var start := UiKit.action("새로 시작", "mint", true)
		start.custom_minimum_size = Vector2(150, 64)
		start.pressed.connect(func(): _start_new(n))
		row.add_child(start)
		return card
	info.add_child(UiKit.text(_summary(saved), "body", UiKit.INK))
	info.add_child(UiKit.text("%s · %s" % [str(saved.get("player_name", "")), GameState.format_won(int(saved.get("money", 0)))], "caption", UiKit.INK_SOFT))
	var erase := UiKit.action("지우기", "ghost", true)
	erase.custom_minimum_size = Vector2(96, 64)
	var armed := [false]
	erase.pressed.connect(func():
		Sound.play_sfx("tap")
		if not armed[0]:
			armed[0] = true
			erase.text = "한 번 더"
			erase.add_theme_color_override("font_color", UiKit.DANGER)
			erase.add_theme_color_override("font_hover_color", UiKit.DANGER)
			return
		SaveGame.erase(SaveGame.slot_path(n))
		_build_bottom()
		_open_slots())
	row.add_child(erase)
	var load_btn := UiKit.action("불러오기", "primary", true)
	load_btn.custom_minimum_size = Vector2(150, 64)
	load_btn.pressed.connect(func(): _load_slot(n))
	row.add_child(load_btn)
	return card


## 배경이 아주 천천히 다가왔다 멀어진다
func _slow_zoom() -> void:
	_bg.resized.connect(func(): _bg.pivot_offset = _bg.size / 2.0)
	var tw := create_tween().set_loops()
	tw.tween_property(_bg, "scale", Vector2(1.06, 1.06), 18.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bg, "scale", Vector2.ONE, 18.0).set_trans(Tween.TRANS_SINE)
