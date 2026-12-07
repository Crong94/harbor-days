class_name DayDrawer
extends Control
## 하루 서랍 (여울 "N일차 오늘" 서랍 모양). 지도 오른쪽 끝 작은 탭을 누르면 오른쪽에서 종이가 밀려 나온다.
## 내용은 DayBrief.build(GameState). 장소가 있는 줄을 누르면 서랍이 닫히고 picked(장소 id)를 보낸다.
##
## 쓰는 법: var d := DayDrawer.new(); add_child(d); d.picked.connect(...)
##   탭은 이 노드가 만든다. 오늘 아직 안 열었으면 탭에 빨간 점 (GameState.drawer_seen_day)

signal picked(target: String)

const WIDTH := 600.0
const TAB_Y := 300.0
const TONE := {
	"gold": Color("e0a31f"),
	"good": Color("5aa65a"),
	"bad": Color("d9534f"),
	"info": Color("b8ab92"),
}

var _tab: PanelContainer
var _dot: Panel
var _root: Control
var _dim: ColorRect
var _panel: PanelContainer
var _body: VBoxContainer
var _open := false
## false면 오른쪽 끝 탭을 만들지 않는다 (12-01 지도: 아래 "오늘 할 일" 단추가 open()을 부른다)
var show_tab := true
## 탭 (11-26 사용자: 할 일 서랍을 탭으로 나눠 달라). 할 일 / 이야기 / 바다·소식
const TABS := [["todo", "할 일"], ["story", "이야기"], ["sea", "바다·소식"]]
const TAB_SECTIONS := DayBrief.TAB_SECTIONS
var _page := "todo" # 고른 탭
var _tab_buttons := {}
var _brief := {}
var _scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_tab()
	_tab.visible = show_tab
	_build_drawer()
	refresh_dot()


func is_open() -> bool:
	return _open


func refresh_dot() -> void:
	_dot.visible = show_tab and GameState.drawer_seen_day != GameState.day


## 오른쪽 끝에 붙은 작은 탭 (‹)
func _build_tab() -> void:
	_tab = PanelContainer.new()
	var s := UiKit.box(Color(UiKit.NOTE, 0.97), 0, Color.TRANSPARENT, 0, 0)
	s.corner_radius_top_left = 22
	s.corner_radius_bottom_left = 22
	s.shadow_color = Color(0, 0, 0, 0.28)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 3)
	_tab.add_theme_stylebox_override("panel", s)
	_tab.anchor_left = 1.0
	_tab.anchor_right = 1.0
	_tab.offset_left = -46
	_tab.offset_right = 0
	_tab.offset_top = TAB_Y
	_tab.offset_bottom = TAB_Y + 86
	_tab.mouse_filter = Control.MOUSE_FILTER_STOP
	_tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var arrow := UiKit.text("‹", "h1", UiKit.PURPLE, HORIZONTAL_ALIGNMENT_CENTER)
	arrow.add_theme_font_override("font", UiKit.font("bold"))
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tab.add_child(arrow)
	_tab.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			open())
	add_child(_tab)
	_dot = Panel.new()
	_dot.add_theme_stylebox_override("panel", UiKit.box(UiKit.RED_BTN, 9, UiKit.NOTE, 3, 0))
	_dot.anchor_left = 1.0
	_dot.anchor_right = 1.0
	_dot.offset_left = -54
	_dot.offset_right = -36
	_dot.offset_top = TAB_Y - 8
	_dot.offset_bottom = TAB_Y + 10
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dot)


func _build_drawer() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.hide()
	add_child(_root)
	_dim = ColorRect.new()
	_dim.color = Color(UiKit.NIGHT_DEEP, 0.5)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			close())
	_root.add_child(_dim)
	_panel = PanelContainer.new()
	var s := UiKit.box(UiKit.NOTE, 0, Color.TRANSPARENT, 0, 30)
	s.corner_radius_top_left = 30
	s.corner_radius_bottom_left = 30
	s.content_margin_top = GameHeader.TOP_PAD + 18
	s.content_margin_bottom = 30
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 20
	_panel.add_theme_stylebox_override("panel", s)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 0
	_panel.offset_right = WIDTH
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_panel)
	var col := UiKit.vbox(0)
	_panel.add_child(col)
	var head := UiKit.hbox(0)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(head)
	var title := UiKit.text("", "h2", UiKit.NOTE_INK)
	title.add_theme_font_size_override("font_size", 34)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.name = "Title"
	head.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "›"
	close_btn.flat = true
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(60, 60)
	close_btn.add_theme_font_override("font", UiKit.font("bold"))
	close_btn.add_theme_font_size_override("font_size", 44)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		close_btn.add_theme_color_override(c, UiKit.PURPLE)
	close_btn.pressed.connect(close)
	head.add_child(close_btn)
	col.add_child(UiKit.gap(10))
	# 맨 위 숫자 칸은 탭 위에 늘 보인다
	# 숫자 세 칸은 한 띠에 나란히, 칸 사이는 세로 줄 (12-08)
	var strip := PanelContainer.new()
	var ss := UiKit.box(Color(UiKit.NOTE_DARK, 0.3), 20, Color.TRANSPARENT, 0, 0)
	ss.content_margin_top = 10
	ss.content_margin_bottom = 12
	strip.add_theme_stylebox_override("panel", ss)
	col.add_child(strip)
	var stats := UiKit.hbox(0)
	stats.name = "Stats"
	strip.add_child(stats)
	col.add_child(UiKit.gap(14))
	# 12-08: 종이 위라 짙은 남색 탭 판 대신 종이 빛 판 (고른 탭만 금색)
	var track := PanelContainer.new()
	track.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NOTE_DARK, 0.45), 28, Color.TRANSPARENT, 0, 5))
	var th := UiKit.hbox(UiKit.SPACE_XS)
	track.add_child(th)
	for t in TABS:
		var b := UiKit.tab_button(t[1])
		b.custom_minimum_size.y = 50
		b.add_theme_font_size_override("font_size", 21)
		b.add_theme_color_override("font_color", UiKit.NOTE_INK_SOFT)
		b.add_theme_color_override("font_hover_color", UiKit.NOTE_INK)
		var id: String = t[0]
		b.pressed.connect(func():
			_page = id
			Sound.play_sfx("tap", 0.05, -8.0)
			_fill_tab())
		_tab_buttons[id] = b
		th.add_child(b)
	col.add_child(track)
	col.add_child(UiKit.gap(14))
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_scroll = scroll
	_body = UiKit.vbox(0)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)


## page: 열 때 고를 탭 ("todo", "story", "sea"). 비우면 지난번 탭
func open(page := "") -> void:
	if _open:
		return
	if not page.is_empty():
		_page = page
	_open = true
	GameState.drawer_seen_day = GameState.day
	refresh_dot()
	Sound.play_sfx("page", 0.05, -6.0)
	Haptics.play("tap")
	_fill(DayBrief.build(GameState))
	_root.show()
	_dim.modulate.a = 0.0
	_panel.offset_left = 0
	_panel.offset_right = WIDTH
	var tw := create_tween().set_parallel()
	tw.tween_property(_dim, "modulate:a", 1.0, 0.2)
	tw.tween_property(_panel, "offset_left", -WIDTH, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_panel, "offset_right", 0.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close(then := "") -> void:
	if not _open:
		return
	_open = false
	var tw := create_tween().set_parallel()
	tw.tween_property(_dim, "modulate:a", 0.0, 0.2)
	tw.tween_property(_panel, "offset_left", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_panel, "offset_right", WIDTH, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		_root.hide()
		if not then.is_empty():
			picked.emit(then))


func _fill(brief: Dictionary) -> void:
	_brief = brief
	(_panel.find_child("Title", true, false) as Label).text = brief.title
	var stats: HBoxContainer = _panel.find_child("Stats", true, false)
	for c in stats.get_children():
		c.queue_free()
	for i in brief.stats.size():
		if i > 0:
			var line := ColorRect.new()
			line.color = Color(UiKit.NOTE_DARK, 0.9)
			line.custom_minimum_size = Vector2(2, 0)
			stats.add_child(line)
		stats.add_child(_stat_cell(brief.stats[i]))
	# 탭 이름 옆에 챙길 것(금색) 수
	for t in TABS:
		var n := 0
		for sec in brief.sections:
			if sec.name in TAB_SECTIONS[t[0]]:
				n += sec.rows.filter(func(r): return r.tone == "gold").size()
		_tab_buttons[t[0]].text = t[1] + (" %d" % n if n > 0 else "")
	_fill_tab()


func _fill_tab() -> void:
	for k in _tab_buttons:
		_tab_buttons[k].set_pressed_no_signal(k == _page)
	for c in _body.get_children():
		c.queue_free()
	_scroll.scroll_vertical = 0
	var any := false
	for sec in _brief.get("sections", []):
		if not sec.name in TAB_SECTIONS[_page]:
			continue
		any = true
		_body.add_child(_section(sec.name, sec.rows.size(), str(sec.get("note", "")), sec.rows))
		for r in sec.rows:
			_body.add_child(_row(r))
		_body.add_child(UiKit.gap(26))
	if not any:
		var e := UiKit.paragraph({"todo": "지금 할 일이 없어요. 지도를 둘러봐요", "story": "아직 받은 이야기가 없어요. 마을 사람에게 말을 걸어 봐요", "sea": "오늘 소식이 없어요"}.get(_page, ""), "body", UiKit.NOTE_INK_SOFT, 0.0, HORIZONTAL_ALIGNMENT_CENTER)
		e.custom_minimum_size.y = 160
		e.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_body.add_child(e)


## 숫자 한 칸: 작은 이름 위, 큰 값 아래 (띠 안에서 가운데 맞춤)
func _stat_cell(st: Dictionary) -> Control:
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var n := UiKit.text(st.name, "body", UiKit.NOTE_INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	n.add_theme_font_size_override("font_size", 14)
	v.add_child(n)
	var val := UiKit.text(st.value, "number", _ink(st.tone), HORIZONTAL_ALIGNMENT_CENTER)
	val.add_theme_font_size_override("font_size", 22)
	v.add_child(val)
	return v


## 종이 위 글자 색 (금색은 종이에서 흐려서 짙은 금색)
func _ink(tone: String) -> Color:
	match tone:
		"gold": return UiKit.GOLD_DARK
		"good": return Color("3f8f4a")
		"bad": return UiKit.RED_BTN
	return UiKit.NOTE_INK


## 구역 머리: 색 네모 · 이름 · 줄 수, 그 아래 (있으면) 한 줄 안내
## 오늘 부탁은 다 모은 것 수와 짧은 막대도 (동물의 숲 마일+, 원신 의뢰처럼 하루 할 일을 몇 개 중 몇 개로)
func _section(t: String, count: int, note := "", rows: Array = []) -> Control:
	var v := UiKit.vbox(2)
	var h := UiKit.hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_child(h)
	var col: Color = SECTION_COLOR.get(t, Color.TRANSPARENT)
	if col.a > 0.0:
		var sq := Panel.new()
		sq.custom_minimum_size = Vector2(12, 12)
		sq.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sq.add_theme_stylebox_override("panel", UiKit.box(col, 4, Color.TRANSPARENT, 0, 0))
		h.add_child(sq)
	var l := UiKit.text(t, "label", UiKit.NOTE_INK)
	l.add_theme_font_size_override("font_size", 20)
	h.add_child(l)
	var c := UiKit.text("%d" % count, "label", UiKit.NOTE_INK_SOFT)
	c.add_theme_font_size_override("font_size", 17)
	c.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(c)
	if t == "오늘 부탁" and count > 0:
		var ready := rows.filter(func(r): return Quests.is_full(str(r.state))).size()
		h.add_child(UiKit.spacer())
		var meter := UiKit.hbox(8)
		meter.alignment = BoxContainer.ALIGNMENT_END
		var ml := UiKit.text("다 모음 %d/%d" % [ready, count], "label", Color("3f8f4a") if ready > 0 else UiKit.NOTE_INK_SOFT)
		ml.add_theme_font_size_override("font_size", 15)
		meter.add_child(ml)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.min_value = 0
		bar.max_value = count
		bar.value = ready
		bar.custom_minimum_size = Vector2(90, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", UiKit.box(Color(UiKit.NOTE_DARK, 0.7), 5, Color.TRANSPARENT, 0, 0))
		bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.LEAF, 5, Color.TRANSPARENT, 0, 0))
		meter.add_child(bar)
		h.add_child(meter)
	if not note.is_empty():
		var nl := UiKit.paragraph(note, "body", UiKit.NOTE_INK_SOFT)
		nl.add_theme_font_size_override("font_size", 14)
		v.add_child(nl)
	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_bottom", 6)
	wrap.add_child(v)
	return wrap


## 이야기 갈래 색 (QuestTracker와 같다). 이야기가 아닌 구역은 색 네모 없이
const SECTION_COLOR := {"메인 이야기": UiKit.SUN, "마을 사람 이야기": UiKit.SEA, "오늘 부탁": UiKit.CORAL}
const KIND_COLOR := {"main": UiKit.SUN, "sub": UiKit.SEA, "daily": UiKit.CORAL}


## 한 줄: 왼쪽 색 막대 · (큰 글) 할 일 / (작은 글) 누가, 어떤 이야기 · 오른쪽 상태 알약 · (갈 곳이 있으면) ›
## 이야기 줄은 goal/sub/kind를 쓰고, 다른 줄은 text와 tone으로 그린다. 부탁한 말(따옴표)은 서랍에 싣지 않는다 (12-08 사용자: 조잡)
func _row(r: Dictionary) -> Control:
	var row := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = Color(UiKit.NOTE_DARK, 0.5)
	s.border_width_bottom = 1
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	row.add_theme_stylebox_override("panel", s)
	var h := UiKit.hbox(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)
	var done: bool = r.tone == "good" and r.has("kind")
	var bar_col: Color = KIND_COLOR.get(r.get("kind", ""), TONE.get(r.tone, TONE.info))
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(5, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", UiKit.box(Color(bar_col, 0.35) if done else bar_col, 3, Color.TRANSPARENT, 0, 0))
	h.add_child(bar)
	var col := UiKit.vbox(2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(col)
	var main_text: String = r.get("goal", r.text)
	var t := UiKit.paragraph(main_text, "body", UiKit.NOTE_INK_SOFT if done else UiKit.NOTE_INK)
	t.add_theme_font_override("font", UiKit.font("bold"))
	t.add_theme_font_size_override("font_size", 18)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)
	var sub: String = r.get("sub", r.get("why", ""))
	if not sub.is_empty():
		var w := UiKit.text(sub, "body", UiKit.NOTE_INK_SOFT)
		w.add_theme_font_size_override("font_size", 14)
		w.clip_text = true
		w.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		w.custom_minimum_size.x = 10
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(w)
	if not r.state.is_empty():
		h.add_child(_state_pill(r.state, r.tone))
	if not r.target.is_empty():
		var a := UiKit.text("›", "h2", UiKit.PURPLE)
		a.add_theme_font_override("font", UiKit.font("bold"))
		a.add_theme_font_size_override("font_size", 28)
		a.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(a)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var target: String = r.target
		row.gui_input.connect(func(e):
			# 끌어서 넘길 때 손을 뗀 곳이 이 줄 밖이면 누른 걸로 치지 않는다 (DragScroll)
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, row.size).has_point(e.position) and not DragScroll.just_dragged():
				Sound.play_sfx("tap", 0.05, -6.0)
				close(target))
	else:
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


## 오른쪽 상태 알약 (진행 1/4, 마감 D-3, 시각 ~17:00)
func _state_pill(t: String, tone: String) -> PanelContainer:
	# 다 모은 것은 초록 "다 모음", 마감이 코앞이면 빨강 (QuestTracker와 같다)
	if Quests.is_full(t):
		t = "다 모음"
		tone = "good"
	elif Quests.is_urgent(t):
		tone = "bad"
	var p := PanelContainer.new()
	var bg: Color = {"gold": Color(UiKit.GOLD, 0.28), "good": Color(UiKit.LEAF, 0.3), "bad": Color(UiKit.RED_BTN, 0.14)}.get(tone, Color(UiKit.NOTE_DARK, 0.45))
	var s := UiKit.box(bg, 12, Color.TRANSPARENT, 0, 0)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 2
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.text(t, "number", _ink(tone) if tone != "info" else UiKit.NOTE_INK_SOFT)
	l.add_theme_font_size_override("font_size", 17)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p
