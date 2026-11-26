class_name DashedSlot
extends Button
## 고르기 칸 (11-26 사용자: 눌러서 바꾸는 방식 말고, 네 모서리가 둥근 점선 네모 가운데에 ? 가 있고 누르면 고르게).
## 비었을 때: 둥근 점선 네모 + 가운데 ?. 골랐을 때: 실선 네모 안에 그림 (+ 아래 작은 이름은 바깥에서 붙인다)
##   var s := DashedSlot.make(Vector2(96, 96)); s.set_art("dish/bollak-gui"); s.pressed.connect(...)

const DASH := 11.0
const GAP := 7.0
const RADIUS := 22.0

var art_tex: Texture2D
var accent := UiKit.CORAL
var _t := 0.0


static func make(px := Vector2(96, 96)) -> DashedSlot:
	var s := DashedSlot.new()
	s.custom_minimum_size = px
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	s.flat = true
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		s.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	return s


## 그림 id (assets/art). 빈 문자열이면 다시 ? 칸
func set_art(id: String) -> void:
	art_tex = null
	if not id.is_empty() and ArtSlot.has_art(id):
		art_tex = load(ArtSlot.art_path(id))
	queue_redraw()


func _process(delta: float) -> void:
	if art_tex == null:
		_t += delta
		queue_redraw() # 빈 칸은 점선이 천천히 돈다 (눌러 보라는 신호)


func _draw() -> void:
	var r := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	var pressed_k := 0.96 if is_pressed() else 1.0
	if pressed_k < 1.0:
		r = r.grow(-r.size.x * (1.0 - pressed_k) / 2.0)
	if art_tex == null:
		draw_style_box(UiKit.box(Color(accent, 0.1 if not is_hovered() else 0.18), int(RADIUS)), r)
		_dashed(r, RADIUS, accent, 3.0, fmod(_t * 14.0, DASH + GAP))
		var f := UiKit.font("cute")
		var px := int(minf(size.x, size.y) * 0.42)
		var tw := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		draw_string(f, r.get_center() + Vector2(-tw.x / 2.0, f.get_ascent(px) * 0.38), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, px, accent)
		return
	draw_style_box(UiKit.box(UiKit.PAPER, int(RADIUS), UiKit.OUTLINE, 3, 0), r)
	var inner := r.grow(-8)
	var ts := art_tex.get_size()
	var k := minf(inner.size.x / ts.x, inner.size.y / ts.y)
	var ds := ts * k
	draw_texture_rect(art_tex, Rect2(inner.get_center() - ds / 2.0, ds), false)
	# 바꿀 수 있다는 작은 표시
	var c := r.end - Vector2(14, 14)
	draw_circle(c, 12, UiKit.TEAL_BTN)
	var f2 := UiKit.font("bold")
	draw_string(f2, c + Vector2(-5, 6), "↻", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


## 둥근 네모 테두리를 점선으로
func _dashed(r: Rect2, rad: float, col: Color, w: float, phase: float) -> void:
	var pts := PackedVector2Array()
	var corners := [
		[Vector2(r.end.x - rad, r.position.y + rad), -PI / 2.0], # 오른쪽 위
		[Vector2(r.end.x - rad, r.end.y - rad), 0.0], # 오른쪽 아래
		[Vector2(r.position.x + rad, r.end.y - rad), PI / 2.0], # 왼쪽 아래
		[Vector2(r.position.x + rad, r.position.y + rad), PI], # 왼쪽 위
	]
	pts.append(Vector2(r.position.x + rad, r.position.y))
	for c in corners:
		for i in 9:
			var a: float = c[1] + PI / 2.0 * i / 8.0
			pts.append(c[0] + Vector2(cos(a), sin(a)) * rad)
	pts.append(pts[0])
	var on := true
	var left := DASH - phase if phase < DASH else DASH + GAP - phase
	on = phase < DASH
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg := a.distance_to(b)
		var pos := 0.0
		while pos < seg:
			var step := minf(left, seg - pos)
			var p0 := a.lerp(b, pos / seg)
			var p1 := a.lerp(b, (pos + step) / seg)
			if on:
				draw_line(p0, p1, col, w, true)
			pos += step
			left -= step
			if left <= 0.0:
				on = not on
				left = DASH if on else GAP
