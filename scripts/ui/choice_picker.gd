class_name ChoicePicker
extends Control
## 고르기 창 (11-26: 요리, 특별 손님 생선). 아래에서 올라오는 종이 시트.
## 제목 / 갈래 탭(구이, 회, 국물, 조림, 튀김. 고를 게 있는 갈래만) / 두 칸 카드 격자 / 닫기
## 카드: 그림, 이름, 작은 설명. 지금 고른 것은 산호 테두리와 ✓, 못 고르는 것은 흐리게 까닭을 적는다
##   ChoicePicker.open(self, "볼락 요리", items, tabs, "grill", func(id): ...)
## items: [{"id", "tab", "art", "title", "sub", "ok": true, "why": ""}], tabs: [[id, 이름]...] (비면 탭 없음)

var _title := ""
var _items: Array = []
var _tabs: Array = []
var _current := ""
var _on_pick: Callable
var _tab := ""
var _grid: GridContainer
var _tab_buttons := {}


static func open(parent: Node, title: String, items: Array, tabs: Array, current: String, on_pick: Callable) -> ChoicePicker:
	var p := ChoicePicker.new()
	p._title = title
	p._items = items
	p._tabs = tabs.filter(func(t): return items.any(func(it): return it.tab == t[0]))
	p._current = current
	p._on_pick = on_pick
	parent.add_child(p)
	return p


## 요리 갈래 탭 (SpecialGuest.STYLES 순서를 메뉴판 쓰기 좋게)
const DISH_TABS := [["grill", "구이"], ["raw", "회"], ["soup", "국물"], ["braise", "조림"], ["fry", "튀김"]]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	var dim := UiKit.scrim(0.5)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)
	var panel := UiKit.paper_panel(UiKit.SPACE_LG, UiKit.RADIUS_LG)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 14
	panel.offset_right = -14
	panel.offset_bottom = -16
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	var head := UiKit.hbox(UiKit.SPACE_MD)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiKit.text(_title, "h2", UiKit.INK))
	head.add_child(UiKit.spacer())
	var x := UiKit.game_button("닫기", UiKit.GRAY_DARK, Vector2(96, 48), 19)
	x.pressed.connect(close)
	head.add_child(x)
	v.add_child(head)
	if _tabs.size() > 1:
		var track := UiKit.tab_track()
		var th := UiKit.hbox(UiKit.SPACE_XS)
		track.add_child(th)
		var all := UiKit.tab_button("전체")
		all.custom_minimum_size.y = 48
		all.add_theme_font_size_override("font_size", 20)
		all.pressed.connect(_set_tab.bind(""))
		_tab_buttons[""] = all
		th.add_child(all)
		for t in _tabs:
			var b := UiKit.tab_button(t[1])
			b.custom_minimum_size.y = 48
			b.add_theme_font_size_override("font_size", 20)
			b.pressed.connect(_set_tab.bind(t[0]))
			_tab_buttons[t[0]] = b
			th.add_child(b)
		v.add_child(track)
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := ceili(_items.size() / 2.0)
	scroll.custom_minimum_size = Vector2(0, clampf(rows * 196.0, 196.0, 640.0))
	v.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", UiKit.SPACE_SM)
	_grid.add_theme_constant_override("v_separation", UiKit.SPACE_SM)
	scroll.add_child(_grid)
	_set_tab("")
	UiKit.rise_in(panel, 0.0, 40.0)
	Sound.play_sfx("page", 0.05, -6.0)


func _set_tab(id: String) -> void:
	_tab = id
	for k in _tab_buttons:
		_tab_buttons[k].set_pressed_no_signal(k == _tab)
	for c in _grid.get_children():
		c.queue_free()
	for it in _items:
		if _tab.is_empty() or it.tab == _tab:
			_grid.add_child(_card(it))


func _card(it: Dictionary) -> Button:
	var ok: bool = it.get("ok", true)
	var on: bool = it.id == _current
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 186)
	b.disabled = not ok
	var n := UiKit.box(UiKit.PAPER if ok else Color(UiKit.PAPER_DEEP, 0.7), UiKit.RADIUS_MD, UiKit.CORAL if on else Color(UiKit.OUTLINE, 0.25), 4 if on else 2, 0)
	var hv := n.duplicate()
	hv.bg_color = UiKit.PAPER_DEEP
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := UiKit.vbox(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 10
	v.offset_bottom = -10
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ic := UiKit.icon_rect(it.get("art", ""), 84)
	if ic:
		ic.custom_minimum_size = Vector2(0, 84)
		if not ok:
			ic.modulate = Color(1, 1, 1, 0.45)
		v.add_child(ic)
	var t := UiKit.text(("✓ " if on else "") + str(it.title), "title", UiKit.CORAL_DEEP if on else UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_font_size_override("font_size", 21)
	v.add_child(t)
	var sub := str(it.get("why", "")) if not ok else str(it.get("sub", ""))
	if not sub.is_empty():
		var sl := UiKit.paragraph(sub, "caption", UiKit.CORAL_DEEP if not ok else UiKit.INK_SOFT, 0.0, HORIZONTAL_ALIGNMENT_CENTER)
		sl.add_theme_font_size_override("font_size", 15)
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sl)
	var id: String = it.id
	b.pressed.connect(func():
		Sound.play_sfx("tap")
		if _on_pick.is_valid():
			_on_pick.call(id)
		close())
	return b


func close() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)
