class_name QuestTracker
extends PanelContainer
## 이야기 요약 카드 (12-07 사용자: 낚시할 때 퀘스트가 무엇이었는지 모르겠다, 하나하나 열어 보기 번거롭다).
## 12-08 다시 짬 (사용자: 조잡해 보인다). 글 줄을 줄이고 갈래는 색 막대 하나로만 보여 준다.
##   접힘: [이야기 N] 지금 가장 챙길 할 일 한 줄 ▾
##   펼침: 머리 [이야기 N] … 모두 보기 ▴ / 줄마다 색 막대 · 할 일 · (여기 칩) 이야기 제목 · 진행
## 줄 순서는 Quests.summary (지금 있는 곳에서 할 수 있는 것 먼저). 지도와 낚시 화면이 함께 쓴다.
##
## 쓰는 법: var t := QuestTracker.new(); t.place = "breakwater"; add_child(t)
##   more_pressed: 펼친 머리의 "모두 보기"를 누름 (show_more가 true일 때만 보인다)
##   row_pressed(target): 펼친 줄을 누름 (row_tap이 true일 때만. 지도는 그 장소를 고른다. 스타레일 일일 훈련의 "가기"처럼)
##
## 12-08 다른 게임에서 가져온 것: 화면엔 지금 목표 하나(스타레일, 드림라이트 밸리), 다 모은 부탁은 초록,
## 마감이 코앞이면 빨강(스타듀 도움 요청 이틀), 진행이 바뀌면 카드가 한 번 반짝인다

signal more_pressed
signal row_pressed(target: String)

const WIDTH := 440.0
const MAX_ROWS := 4
## 갈래 색: 메인 해, 마을 사람 민트, 오늘 부탁 산호 (하루 서랍과 같다)
const KIND_COLOR := {"main": UiKit.SUN, "sub": UiKit.SEA, "daily": UiKit.CORAL}

## 펼침 상태 (장면을 옮겨도 기억한다)
static var expanded := false

## 지금 있는 곳 (그 장소 이야기를 먼저 보여 준다)
var place := ""
var show_more := false
var row_tap := false
var _col: VBoxContainer
## 지난번 줄 모양 (바뀌면 반짝인다). 장면을 옮겨도 기억해서 돌아왔을 때 바뀐 것도 알린다
static var _last_key := ""


func _ready() -> void:
	var s := UiKit.glass_box(UiKit.SPACE_MD, UiKit.RADIUS_MD, true)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	add_theme_stylebox_override("panel", s)
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
			expanded = not expanded
			Sound.play_sfx("tap", 0.05, -8.0)
			refresh())
	_col = UiKit.vbox(14)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)
	refresh()


func refresh() -> void:
	if not _col:
		return
	for c in _col.get_children():
		c.queue_free()
	var all := Quests.summary(GameState, place)
	visible = not all.is_empty()
	if all.is_empty():
		return
	var head := UiKit.hbox(10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_badge(all.size()))
	if expanded:
		head.add_child(UiKit.spacer())
		if show_more:
			head.add_child(_more_button())
	else:
		# 접힘: 머리 줄 하나에 가장 챙길 할 일
		var first: Dictionary = all[0]
		var g := _clip(_lbl(first.goal, "body", UiKit.FOAM, 17))
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(g)
	head.add_child(_lbl("▴" if expanded else "▾", "label", UiKit.FOAM_SOFT, 16))
	_col.add_child(head)
	if expanded:
		for i in mini(all.size(), MAX_ROWS):
			_col.add_child(_row(all[i]))
	reset_size()
	var key := "|".join(all.map(func(r): return "%s:%s" % [r.id, r.progress]))
	if not _last_key.is_empty() and key != _last_key:
		_flash()
	_last_key = key


## 진행이 바뀌면 한 번 반짝 (다 했거나 새 이야기가 생김)
func _flash() -> void:
	modulate = Color(1.35, 1.25, 0.9)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_SINE)


## "이야기 N" 해색 알약
func _badge(n: int) -> PanelContainer:
	var p := PanelContainer.new()
	var s := UiKit.box(UiKit.SUN, 14, Color.TRANSPARENT, 0, 0)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 1
	s.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(_lbl("이야기 %d" % n, "label", UiKit.INK, 16))
	return p


func _more_button() -> Button:
	var b := Button.new()
	b.text = "모두 보기 ›"
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", UiKit.font("cute"))
	b.add_theme_font_size_override("font_size", 16)
	for c in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(c, UiKit.FOAM_SOFT)
	for c in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, UiKit.SUN)
	b.pressed.connect(func(): more_pressed.emit())
	return b


## 한 줄: 색 막대 · (큰 글) 할 일 / (작은 글) 여기 칩, 이야기 제목 · 오른쪽 진행
func _row(r: Dictionary) -> Control:
	var h := UiKit.hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = KIND_COLOR.get(r.kind, UiKit.FOAM)
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(4, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", UiKit.box(col if not r.done else Color(col, 0.35), 2, Color.TRANSPARENT, 0, 0))
	h.add_child(bar)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(_clip(_lbl(r.goal, "body", UiKit.FOAM if not r.done else UiKit.FOAM_SOFT, 16)))
	var sub := UiKit.hbox(6)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if r.here:
		sub.add_child(_here_chip())
	var t := _clip(_lbl(r.title, "body", UiKit.FOAM_SOFT, 13))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.add_child(t)
	v.add_child(sub)
	if not str(r.progress).is_empty():
		var pc: Color = UiKit.LEAF if r.ready else (UiKit.CORAL if Quests.is_urgent(r.progress) else UiKit.SUN)
		var p := _lbl("다 모음" if r.ready else r.progress, "number", pc, 18)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(p)
	if not row_tap or str(r.get("target", "")).is_empty():
		return h
	# 누르면 그 장소로 (카드 접기/펼치기 대신)
	var tap := PanelContainer.new()
	tap.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	tap.mouse_filter = Control.MOUSE_FILTER_STOP
	tap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tap.add_child(h)
	var target: String = r.target
	tap.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, tap.size).has_point(e.position):
			Sound.play_sfx("tap", 0.05, -6.0)
			row_pressed.emit(target))
	h.add_child(_lbl("›", "label", UiKit.FOAM_SOFT, 22))
	return tap


## "여기" 작은 칩: 지금 있는 곳에서 할 수 있는 이야기
func _here_chip() -> PanelContainer:
	var p := PanelContainer.new()
	var s := UiKit.box(Color(UiKit.SUN, 0.22), 8, Color.TRANSPARENT, 0, 0)
	s.content_margin_left = 6
	s.content_margin_right = 6
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(_lbl("여기", "label", UiKit.SUN, 12))
	return p


func _lbl(t: String, style: String, color: Color, px := 0) -> Label:
	var l := UiKit.text(t, style, color)
	if px > 0:
		l.add_theme_font_size_override("font_size", px)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 길면 말줄임 (카드 폭을 넘지 않게)
func _clip(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = 10
	return l
