class_name QuestTracker
extends PanelContainer
## 이야기 요약 카드 (12-07 사용자: 낚시할 때 퀘스트가 무엇이었는지 모르겠다, 하나하나 열어 보기 번거롭다).
## 접힌 모양: "이야기 N" 머리 + 지금 가장 챙길 한 줄. 누르면 펼쳐서 MAX_ROWS줄까지.
## 줄 순서는 Quests.summary (지금 있는 곳에서 할 수 있는 것 먼저). 지도와 낚시 화면이 함께 쓴다.
##
## 쓰는 법: var t := QuestTracker.new(); t.place = "breakwater"; add_child(t)
##   more_pressed: 펼친 아래 "모두 보기"를 누름 (show_more가 true일 때만 보인다)

signal more_pressed

const WIDTH := 440.0
const MAX_ROWS := 4
const KIND_COLOR := {"main": UiKit.SUN, "sub": UiKit.SEA, "daily": UiKit.CORAL}
const KIND_NAME := {"main": "메인", "sub": "마을", "daily": "오늘"}

## 펼침 상태 (장면을 옮겨도 기억한다)
static var expanded := false

## 지금 있는 곳 (그 장소 이야기를 먼저 보여 준다)
var place := ""
var show_more := false
var _col: VBoxContainer


func _ready() -> void:
	var s := UiKit.glass_box(UiKit.SPACE_MD, UiKit.RADIUS_MD, true)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 12
	add_theme_stylebox_override("panel", s)
	custom_minimum_size = Vector2(WIDTH, 64)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position):
			expanded = not expanded
			Sound.play_sfx("tap", 0.05, -8.0)
			refresh())
	_col = UiKit.vbox(6)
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
	var head := UiKit.hbox(UiKit.SPACE_SM)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_lbl("이야기", "label", UiKit.FOAM))
	head.add_child(_lbl("%d" % all.size(), "number", UiKit.SUN))
	head.add_child(UiKit.spacer())
	head.add_child(_lbl("접기 ▴" if expanded else "펼치기 ▾", "caption", UiKit.FOAM_SOFT))
	_col.add_child(head)
	var n := mini(all.size(), MAX_ROWS if expanded else 1)
	for i in n:
		_col.add_child(_row(all[i]))
	if expanded and all.size() > n:
		_col.add_child(_lbl("그 밖에 %d개" % (all.size() - n), "caption", UiKit.FOAM_SOFT))
	if expanded and show_more:
		var more := UiKit.action("모두 보기 ›", "glass", true)
		more.custom_minimum_size = Vector2(0, 48)
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		more.pressed.connect(func(): more_pressed.emit())
		_col.add_child(more)
	reset_size()


## 한 줄: 색 점 · (작은 글) 갈래와 제목 / (큰 글) 할 일 · 오른쪽 진행
func _row(r: Dictionary) -> Control:
	var h := UiKit.hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col: Color = KIND_COLOR.get(r.kind, UiKit.FOAM)
	dot.add_theme_stylebox_override("panel", UiKit.box(col if not r.done else Color(col, 0.4), 5, Color.TRANSPARENT, 0, 0))
	h.add_child(dot)
	var v := UiKit.vbox(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var top := "%s · %s" % [KIND_NAME.get(r.kind, ""), r.title]
	if r.here:
		top += " · 여기서"
	v.add_child(_clip(_lbl(top, "caption", Color(col, 0.95))))
	v.add_child(_clip(_lbl(r.goal, "body", UiKit.FOAM if not r.done else UiKit.FOAM_SOFT, 17)))
	if not str(r.progress).is_empty():
		h.add_child(_lbl(r.progress, "number", UiKit.SUN, 19))
	return h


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
