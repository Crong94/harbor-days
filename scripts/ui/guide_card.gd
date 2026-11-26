class_name GuideCard
extends Control
## 처음 온 곳 안내 카드 (11-26 사용자: 텃밭 안내가 하나도 없다. 안내가 글만 많다).
## 처음 들어간 장소나 기능에서 한 번만 뜬다. 제목 + 번호 붙은 단계 셋(한 줄씩) + "알겠어요".
## 다시 보고 싶으면 장소 화면의 "?" 단추로 연다 (show_steps). 본 것은 flags["guide_<id>"]
##   GuideCard.show_once(self, "garden")

## 안내 글은 Guides.LIST (scripts/data/guides.gd)


## 처음이면 띄운다. 띄웠으면 true
static func show_once(parent: Node, id: String) -> bool:
	attach_help(parent, id)
	if GameState.flags.get("guide_" + id, false) or not Guides.LIST.has(id):
		return false
	GameState.flags["guide_" + id] = true
	show_steps(parent, id)
	return true


## 장면 헤더 오른쪽 위에 ? 단추를 달아 언제든 다시 보게 한다 (11-26 사용자: "처음 왔어요" 대신 ? 단추나 튜토리얼로)
static func attach_help(parent: Node, id: String) -> void:
	if not Guides.LIST.has(id):
		return
	for c in parent.get_children():
		if c is GameHeader:
			(c as GameHeader).set_help(func():
				Sound.play_sfx("page", 0.05, -6.0)
				show_steps(parent, id))
			return


## 다시 보기 (? 단추)
static func show_steps(parent: Node, id: String) -> void:
	if not Guides.LIST.has(id):
		return
	var g := GuideCard.new()
	g._id = id
	parent.add_child(g)


var _id := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	add_child(UiKit.scrim(0.55))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.paper_panel(28)
	panel.custom_minimum_size = Vector2(600, 0)
	center.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	var g: Array = Guides.LIST[_id]
	v.add_child(UiKit.text(GameState.line(g[0]), "h1", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiKit.gap(4))
	for step in g[1]:
		var row := UiKit.hbox(UiKit.SPACE_MD)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var num := PanelContainer.new()
		num.custom_minimum_size = Vector2(46, 46)
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		num.add_theme_stylebox_override("panel", UiKit.chunky(UiKit.CORAL, 23, 0, 3))
		var nl := UiKit.text(step[0], "h2", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		nl.add_theme_font_size_override("font_size", 24)
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.add_child(nl)
		row.add_child(num)
		var t := UiKit.paragraph(GameState.line(step[1]), "body", UiKit.INK)
		t.add_theme_font_size_override("font_size", 20)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(t)
		v.add_child(row)
	v.add_child(UiKit.gap(6))
	var again := UiKit.text("오른쪽 위 ? 단추로 언제든 다시 볼 수 있어요", "caption", UiKit.INK_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	again.add_theme_font_size_override("font_size", 16)
	v.add_child(again)
	var ok := UiKit.action("알겠어요", "primary")
	ok.pressed.connect(func():
		Sound.play_sfx("tap")
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.18)
		tw.tween_callback(queue_free))
	v.add_child(ok)
	UiKit.pop_in(panel)
