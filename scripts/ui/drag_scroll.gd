class_name DragScroll
extends Node
## ScrollContainer를 손가락이나 마우스로 끌어 굴린다 (11-26 사용자: 아이스박스, 장터 스크롤이 안 먹음).
## Godot 기본 스크롤은 터치 화면에서만 끌리고, 단추 위에서 시작하면 휠과 끌기가 단추에 막힌다.
## 이 노드는 _input에서 먼저 보고 목록 위에서 시작한 끌기와 휠을 모두 받는다.
## 끌기가 시작되면 누르던 단추는 눌림을 풀어 놓았을 때 눌리지 않는다. 놓으면 조금 미끄러진다.
##   DragScroll.attach(scroll)

const DEADZONE := 10.0
const WHEEL_STEP := 90.0
const FAR := Vector2(-100000, -100000)

var scroll: ScrollContainer
static var _drag_msec := -100000 # 마지막으로 끌기가 있었던 때 (줄을 누른 걸로 치지 않으려고)
var _down := false
var _dragging := false
var _start := Vector2.ZERO
var _start_v := 0.0
var _last_y := 0.0
var _vel := 0.0
var _pos := 0.0 # 미끄러질 때 소수점까지


## 방금(또는 지금) 끌어서 넘기는 중이었는지. gui_input으로 손 뗌을 받는 줄은 이걸 보고 누름을 무시한다
static func just_dragged() -> bool:
	return Time.get_ticks_msec() - _drag_msec < 150


## 스크롤 상자에 붙인다. 같은 상자를 돌려준다
static func attach(s: ScrollContainer) -> ScrollContainer:
	var d := DragScroll.new()
	d.scroll = s
	s.add_child(d, false, Node.INTERNAL_MODE_BACK)
	return s


func _ready() -> void:
	set_process(false)


## 지금 마우스가 이 스크롤 상자 위(가장 위에 그려진 것)에 있는지
func _over(pos: Vector2) -> bool:
	if not scroll.is_visible_in_tree():
		return false
	if not scroll.get_global_rect().has_point(pos):
		return false
	var hov := scroll.get_viewport().gui_get_hovered_control()
	if hov == null:
		return false
	# 이 상자 안의 것이 맨 위에 있어야 한다 (위에 덮인 창이 있으면 그쪽이 받는다)
	if hov != scroll and not scroll.is_ancestor_of(hov):
		return false
	# 안쪽에 또 다른 세로 스크롤이 있으면 그쪽이 받는다
	var n: Node = hov
	while n != null and n != scroll:
		if n is ScrollContainer:
			return false
		n = n.get_parent()
	return true


func _max_v() -> float:
	var bar := scroll.get_v_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)


func _set_v(v: float) -> void:
	_pos = clampf(v, 0.0, _max_v())
	scroll.scroll_vertical = int(round(_pos))


func _input(event: InputEvent) -> void:
	if scroll == null or event.has_meta("drag_scroll"):
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if mb.pressed and _over(mb.position) and _max_v() > 0.0:
				var dir := -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				_vel = 0.0
				set_process(false)
				_set_v(scroll.scroll_vertical + dir * WHEEL_STEP * maxf(mb.factor, 1.0))
				get_viewport().set_input_as_handled()
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			# 손가락은 누르기 전에 움직임이 없어서 그 순간에는 맨 위 컨트롤을 모를 수 있다. 끌기 시작할 때 한 번 더 본다
			if scroll.is_visible_in_tree() and scroll.get_global_rect().has_point(mb.position):
				_down = true
				_dragging = false
				_start = mb.position
				_start_v = scroll.scroll_vertical
				_last_y = mb.position.y
				_vel = 0.0
				set_process(false)
		elif _down:
			_down = false
			if _dragging:
				_drag_msec = Time.get_ticks_msec()
				_dragging = false
				set_process(absf(_vel) > 60.0)
		return
	if event is InputEventMouseMotion and _down:
		var mm := event as InputEventMouseMotion
		var dy := mm.position.y - _start.y
		if not _dragging:
			if absf(dy) < DEADZONE or _max_v() <= 0.0:
				return
			if not _over(mm.position): # 위에 덮인 창이나 안쪽 다른 스크롤에서 시작한 끌기
				_down = false
				return
			_dragging = true
			_drag_msec = Time.get_ticks_msec()
			_cancel_press()
		# 손가락 속도 (부드럽게)
		var step := mm.position.y - _last_y
		_last_y = mm.position.y
		var dt := maxf(get_process_delta_time(), 1.0 / 120.0)
		_vel = lerpf(_vel, -step / dt, 0.4)
		_set_v(_start_v - dy)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag and _dragging:
		get_viewport().set_input_as_handled()


## 누르던 단추가 놓을 때 눌리지 않게 마우스를 멀리 보낸 것처럼 알린다
func _cancel_press() -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = FAR
	ev.global_position = FAR
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.set_meta("drag_scroll", true)
	get_viewport().push_input(ev)


func _process(delta: float) -> void:
	if _down or not is_instance_valid(scroll):
		set_process(false)
		return
	_vel *= pow(0.004, delta)
	if absf(_vel) < 30.0:
		set_process(false)
		return
	var before := _pos
	_set_v(_pos + _vel * delta)
	if is_equal_approx(before, _pos):
		set_process(false)
