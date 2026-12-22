extends Control
## 물빛 갯벌 (세로, 11-19, 12-10 다시 만듦). 규칙은 Flat.
## 그림: 배경 bg_flat, 캔 것 flat/<id>, 소품 flat/hole_shell, hole_nakji, ge_peek, nakji_arms, pit, squirt, splash, homi
##
## 구성: 맨 위 공통 헤더 / 이름과 나가기 / 갯벌 그림 위 구멍들 / 아래 물때 막대, 남은 호미질, 바구니
## 구멍을 누르면 숨은 것에 따라: 조개 = 호미 박자 고리, 칠게 = 바로 낚아채기, 낙지 = 꾹 눌러 당기기

const MAP_SCENE := "res://scenes/map/map.tscn"
const ART_SIZE := Vector2(941, 1672)
const HOLE_W := 128.0
const RING_R := 84.0
const HUD_H := 164.0

enum Mode { LOOK, SHELL, PULL, BUSY, DONE }

var _header: GameHeader
var _field: Control # 구멍과 소품
var _ring: Control # 박자 고리와 당기기 막대 (판정 표시라 코드로 그린다)
var _homi: TextureRect
var _board: Array = []
var _views: Array = [] # 구멍마다 {"root", "hole", "tell"}
var _mode := Mode.LOOK
var _digs := 0
var _start := 0
var _until := 0
var _got: Dictionary = {}
var _t := 0.0
var _clock := 0.0
var _at := -1
var _needle := 0.0
var _zone := 0.0
var _stroke := 0
var _marks: Array = [] # 호미질마다 맞았는지
var _pull: Flat.Pull
var _holding := false
var _info: Label
var _left: Label
var _tide: ProgressBar
var _basket: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var base := ColorRect.new()
	base.color = UiKit.WOOD_DARK
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var art := UiKit.cover_art("bg_flat")
	if art:
		add_child(art)
	_field = Control.new()
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_field)
	_homi = _sprite("homi", 88.0)
	_homi.hide()
	add_child(_homi)
	_ring = Control.new() # 호미보다 위. 초록 칸을 가리지 않게
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	_header = GameHeader.new()
	add_child(_header)

	_start = GameState.time_minutes
	_until = Flat.open_until(GameState.day, GameState.time_minutes)
	if _until < 0:
		_until = GameState.time_minutes + 60 # 지도에서 막지만 혹시 몰라
	var visit := int(GameState.flags.get("flat_visit_%d" % GameState.day, 0))
	GameState.flags["flat_visit_%d" % GameState.day] = visit + 1
	_board = Flat.board(GameState.day, visit)

	var row := UiKit.hbox(UiKit.SPACE_MD)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 22
	row.offset_right = -20
	row.offset_top = GameHeader.BOTTOM + 12.0
	add_child(row)
	var title := UiKit.text("물빛 갯벌", "h2", UiKit.FOAM)
	UiKit.outlined(title, 10)
	row.add_child(title)
	row.add_child(UiKit.spacer())
	var out := UiKit.game_button("나가기", UiKit.GRAY_DARK)
	out.pressed.connect(_leave)
	row.add_child(out)

	_build_hud()
	for i in _board.size():
		_views.append(_make_view(i))
	resized.connect(_layout)
	_layout()
	_refresh()
	Sound.play_bgm("sea")
	UiKit.fade_in(self)
	GuideCard.show_once.call_deferred(self, "flat")


func _build_hud() -> void:
	var panel := UiKit.glass_panel(18, UiKit.RADIUS_LG, true)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 18
	panel.offset_right = -18
	panel.offset_top = -HUD_H - 16.0
	panel.offset_bottom = -16
	add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_SM)
	panel.add_child(v)
	var top := UiKit.hbox(UiKit.SPACE_MD)
	v.add_child(top)
	_info = UiKit.text("", "label", UiKit.FOAM)
	_info.add_theme_font_size_override("font_size", 21)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_info)
	var icon := UiKit.icon_rect("flat/homi", 34)
	if icon:
		top.add_child(icon)
	_left = UiKit.text("", "h2", UiKit.SUN)
	top.add_child(_left)
	# 물이 들어오는 만큼 차오르는 막대
	_tide = ProgressBar.new()
	_tide.custom_minimum_size = Vector2(0, 12)
	_tide.show_percentage = false
	_tide.max_value = 1.0
	_tide.step = 0.001
	_tide.add_theme_stylebox_override("background", UiKit.box(UiKit.NIGHT_INK, 6, Color.TRANSPARENT, 0, 0))
	_tide.add_theme_stylebox_override("fill", UiKit.box(UiKit.SKY, 6, Color.TRANSPARENT, 0, 0))
	v.add_child(_tide)
	_basket = UiKit.hbox(UiKit.SPACE_MD)
	_basket.custom_minimum_size = Vector2(0, 56)
	v.add_child(_basket)


func _sprite(id: String, w: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(ArtSlot.art_path("flat/" + id))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit(r, w)
	return r


## 너비를 맞추고 아래 가운데를 (0, 0)에 둔다. 구멍 그림마다 높이가 달라도 펄 둔덕이 제자리에 있다
func _fit(r: TextureRect, w: float) -> void:
	var s := r.texture.get_size()
	r.size = Vector2(w, w * s.y / s.x)
	r.position = Vector2(-w / 2.0, -r.size.y)
	r.pivot_offset = Vector2(w / 2.0, r.size.y)


func _make_view(i: int) -> Dictionary:
	var c: Dictionary = _board[i]
	var root := Control.new()
	_field.add_child(root)
	var hole := _sprite("hole_shell" if c.small else "hole_nakji", HOLE_W)
	root.add_child(hole)
	var kind := Flat.kind_of(c.item)
	var tell: TextureRect = null
	if kind == "shell":
		tell = _sprite("squirt", 52.0)
		tell.position.y -= 34.0 # 구멍에서 솟게
	elif kind == "crab":
		tell = _sprite("ge_peek", HOLE_W)
	elif kind == "nakji":
		tell = _sprite("nakji_arms", HOLE_W)
	if tell:
		tell.hide()
		root.add_child(tell)
	return {"root": root, "hole": hole, "tell": tell}


## 배경 그림이 화면을 덮는 자리에 맞춰 구멍을 놓는다. 먼 구멍은 조금 작다
func _layout() -> void:
	var k := maxf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	var off := (size - ART_SIZE * k) / 2.0
	# 세로가 짧은 화면에서는 줄 사이를 좁혀 맨 아래 구멍이 판에 가리지 않게 한다
	var y0: float = off.y + 0.573 * ART_SIZE.y * k
	var y1: float = off.y + 0.868 * ART_SIZE.y * k
	var squeeze := minf(1.0, (size.y - HUD_H - 62.0 - y0) / (y1 - y0))
	for i in _views.size():
		var s: Vector2 = Flat.SPOTS[i]
		var root: Control = _views[i].root
		root.position = off + s * ART_SIZE * k + Vector2(0, 30)
		root.position.y = y0 + 30.0 + (root.position.y - 30.0 - y0) * squeeze
		root.position.x = clampf(root.position.x, 66.0, size.x - 66.0)
		root.scale = Vector2.ONE * lerpf(0.8, 1.0, inverse_lerp(0.57, 0.87, s.y))


func _paused() -> bool:
	if _header.is_menu_open():
		return true
	for c in get_children():
		if c is GuideCard:
			return true
	return false


func _process(delta: float) -> void:
	if _mode == Mode.DONE or _paused():
		return
	_t += delta
	_clock += delta
	while _clock >= Flat.REAL_SEC:
		_clock -= Flat.REAL_SEC
		GameState.time_minutes = mini(GameState.time_minutes + 1, _until)
		_refresh()
	for i in _views.size():
		_show_tell(i, delta)
	if _mode == Mode.SHELL:
		_needle = fposmod(_needle + TAU / Flat.NEEDLE_SEC * delta, TAU)
		_ring.queue_redraw()
	elif _mode == Mode.PULL:
		_step_pull(delta)
	elif _mode == Mode.LOOK and GameState.time_minutes >= _until:
		_finish("물이 들어와요")


func _show_tell(i: int, delta: float) -> void:
	var v: Dictionary = _views[i]
	if v.tell == null or i == _at:
		return
	var tell: TextureRect = v.tell
	var on := Flat.tell_on(_board[i], _t)
	if on and not tell.visible:
		tell.scale = Vector2(1.0, 0.2)
		if Flat.kind_of(_board[i].item) == "shell":
			Sound.play_sfx("plop", 0.2, -16.0)
	tell.visible = on
	if on:
		tell.scale.y = minf(1.0, tell.scale.y + delta * 7.0)
		tell.rotation = sin(_t * 9.0) * 0.05 if Flat.kind_of(_board[i].item) == "nakji" else 0.0
	if Flat.kind_of(_board[i].item) != "shell":
		v.hole.visible = not on


# ─── 누르기 ─────────────────────────────────────────

func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_LEFT:
		return
	if not e.pressed:
		_holding = false
		return
	match _mode:
		Mode.LOOK:
			var i := _spot_at(e.position)
			if i >= 0:
				_open(i)
		Mode.SHELL:
			_strike()
		Mode.PULL:
			_holding = true
	accept_event()


## 누른 곳에서 가장 가까운, 아직 안 판 구멍. 없으면 -1
func _spot_at(p: Vector2) -> int:
	var best := -1
	var best_d := 1.0
	for i in _views.size():
		if _board[i].dug:
			continue
		var d: Vector2 = (p - _center(i)) / Vector2(74, 56)
		if d.length() < best_d:
			best_d = d.length()
			best = i
	return best


func _center(i: int) -> Vector2:
	var root: Control = _views[i].root
	return root.position + Vector2(0, -38) * root.scale.y


func _open(i: int) -> void:
	_at = i
	var kind := Flat.kind_of(_board[i].item)
	var up := Flat.tell_on(_board[i], _t)
	_digs += 1
	GameState.time_minutes = mini(GameState.time_minutes + Flat.DIG_MIN, _until)
	_refresh()
	if kind == "crab":
		_mode = Mode.BUSY
		if up:
			await _land("ge", 1, "잡았다!")
		else:
			await _miss("게가 쏙 달아났어요")
	elif kind == "nakji":
		_mode = Mode.PULL
		_holding = true
		_pull = Flat.Pull.new()
		_pull.rng.randomize()
		_views[i].hole.hide()
		_views[i].tell.show()
		_views[i].tell.scale = Vector2.ONE
		_info.text = "낙지다! 꾹 눌러 당겨요"
		Haptics.play("bite")
		Sound.play_sfx("surge")
	else:
		# 빈 구멍도 파 봐야 안다. 다만 첫 호미질에서 끝난다
		_mode = Mode.SHELL
		if _views[i].tell:
			_views[i].tell.hide()
		_stroke = 0
		_marks.clear()
		_needle = randf() * TAU
		_next_zone()
		_info.text = "초록 칸에 올 때 콕!"
		Haptics.play("tap")
		_homi.show()
		_homi.position = Vector2(minf(_center(i).x - 6.0, size.x - 112.0), _center(i).y - 76.0)
	_ring.queue_redraw()


## 초록 칸은 늘 바늘보다 앞에 생겨서 눈으로 따라갈 틈이 있다
func _next_zone() -> void:
	_zone = fposmod(_needle + randf_range(1.6, 3.6), TAU)


func _strike() -> void:
	var hit := Flat.in_zone(_needle, _zone, Flat.ZONES[_stroke])
	_marks.append(hit)
	_stroke += 1
	_swing()
	_burst(_at, 96.0 if hit else 60.0)
	Haptics.play("hook" if hit else "tick")
	Sound.play_sfx("strike" if hit else "slip", 0.08, -4.0)
	_ring.queue_redraw()
	if str(_board[_at].item).is_empty():
		_mode = Mode.BUSY
		await _miss("빈 구멍이에요")
		return
	if _stroke < Flat.STROKES:
		_next_zone()
		return
	_mode = Mode.BUSY
	await get_tree().create_timer(0.25).timeout
	var n := Flat.shell_count(_marks.count(true))
	if n > 0:
		await _land(_board[_at].item, n, "완벽해요! 두 개" if n == 2 else "캤다!")
	else:
		await _miss("펄 속으로 숨었어요")


func _step_pull(delta: float) -> void:
	var was := _pull.tense
	var r := _pull.step(delta, _holding)
	var tell: TextureRect = _views[_at].tell
	tell.rotation = sin(_t * (30.0 if _pull.tense else 8.0)) * (0.09 if _pull.tense else 0.04)
	tell.scale = Vector2(1.0, 1.0 + _pull.progress * 0.35)
	tell.modulate = Color(1.0, 0.72, 0.72) if _pull.tense else Color.WHITE
	if _pull.tense != was:
		_info.text = "버텨요! 손을 놓아요" if _pull.tense else "지금! 꾹 당겨요"
		Haptics.play("danger" if _pull.tense else "pull")
		Sound.play_sfx("surge" if _pull.tense else "tick", 0.05, -8.0)
	_ring.queue_redraw()
	if r.is_empty():
		return
	_mode = Mode.BUSY
	tell.modulate = Color.WHITE
	if r == "catch":
		await _land("nakji", 1, "낙지다! 손목을 휘감아요")
	else:
		await _miss("힘이 빠져서 놓쳤어요")


# ─── 결과 ───────────────────────────────────────────

func _land(id: String, n: int, msg: String) -> void:
	Flat.keep(GameState, id, n)
	_got[id] = int(_got.get(id, 0)) + n
	Sound.play_sfx("newfish" if id == "nakji" else "catch")
	Haptics.play("catch")
	_burst(_at, 120.0)
	_make_pit()
	_float_text(msg, UiKit.SUN)
	for k in n:
		_fly(id, k)
	await get_tree().create_timer(0.65).timeout
	_next()


func _miss(msg: String) -> void:
	Sound.play_sfx("bad", 0.0, -10.0)
	Haptics.play("lost")
	_make_pit()
	_float_text(msg, UiKit.FOAM)
	await get_tree().create_timer(0.55).timeout
	_next()


func _next() -> void:
	if not is_inside_tree() or _mode == Mode.DONE:
		return
	_at = -1
	_holding = false
	_mode = Mode.LOOK
	_refresh()
	_ring.queue_redraw()
	if _digs >= Flat.DIGS:
		_finish("바구니가 묵직해요" if not _got.is_empty() else "팔이 아파요")
	elif GameState.time_minutes >= _until:
		_finish("물이 들어와요")


func _make_pit() -> void:
	_board[_at].dug = true
	_homi.hide()
	_ring.queue_redraw()
	var v: Dictionary = _views[_at]
	if v.tell:
		v.tell.hide()
	var hole: TextureRect = v.hole
	hole.texture = load(ArtSlot.art_path("flat/pit"))
	_fit(hole, HOLE_W * 0.9)
	hole.show()


func _swing() -> void:
	_homi.pivot_offset = _homi.size * Vector2(0.85, 0.15)
	_homi.rotation = 0.5
	create_tween().tween_property(_homi, "rotation", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 튀는 펄
func _burst(i: int, w: float) -> void:
	var s := _sprite("splash", w)
	add_child(s)
	s.pivot_offset = s.size / 2.0
	s.position = _center(i) - s.size / 2.0
	s.scale = Vector2.ONE * 0.4
	var tw := create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2.ONE * 1.15, 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.2).set_delay(0.14)
	tw.chain().tween_callback(s.queue_free)


## 캔 것이 솟았다가 바구니로 날아간다
func _fly(id: String, k: int) -> void:
	var s := _sprite(id, 92.0)
	add_child(s)
	s.pivot_offset = s.size / 2.0
	var from := _center(_at) - s.size / 2.0 + Vector2((k * 2 - 1) * 26.0 if int(_got[id]) > 1 and k > 0 else 0.0, 0)
	s.position = from
	s.scale = Vector2.ONE * 0.3
	var tw := create_tween()
	tw.tween_interval(k * 0.1)
	tw.tween_property(s, "position", from - Vector2(0, 80), 0.22).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.tween_property(s, "position", Vector2(60, size.y - 110.0), 0.3).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(s, "scale", Vector2.ONE * 0.5, 0.3)
	tw.tween_callback(s.queue_free)


func _float_text(msg: String, color: Color) -> void:
	var l := UiKit.text(msg, "h2", color, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.outlined(l, 10)
	add_child(l)
	var w := l.get_minimum_size().x
	var c := _center(_at)
	l.position = Vector2(clampf(c.x - w / 2.0, 16.0, size.x - w - 16.0), c.y + 26.0)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)


# ─── 판정 표시 ──────────────────────────────────────

func _draw_ring() -> void:
	if _at < 0:
		return
	var c := _center(_at)
	c.x = clampf(c.x, RING_R + 24.0, size.x - RING_R - 24.0)
	c.y = minf(c.y, size.y - HUD_H - 16.0 - RING_R - 56.0) # 아래 판에 가리지 않게
	if _mode == Mode.SHELL:
		_ring.draw_arc(c, RING_R, 0, TAU, 64, UiKit.OUTLINE, 26.0, true)
		_ring.draw_arc(c, RING_R, 0, TAU, 64, UiKit.PAPER, 16.0, true)
		_ring.draw_arc(c, RING_R, _zone, _zone + float(Flat.ZONES[_stroke]), 32, UiKit.LEAF, 16.0, true)
		var d := Vector2.from_angle(_needle)
		_ring.draw_line(c + d * (RING_R - 20.0), c + d * (RING_R + 20.0), UiKit.OUTLINE, 12.0, true)
		_ring.draw_line(c + d * (RING_R - 17.0), c + d * (RING_R + 17.0), UiKit.CORAL, 6.0, true)
		# 호미질 세 번: 맞으면 초록, 빗나가면 빨강
		for k in Flat.STROKES:
			var p := c + Vector2((k - 1) * 30.0, RING_R + 34.0)
			_ring.draw_circle(p, 12.0, UiKit.OUTLINE)
			_ring.draw_circle(p, 8.0, UiKit.PAPER if k >= _marks.size() else (UiKit.LEAF if _marks[k] else UiKit.DANGER))
	elif _mode == Mode.PULL and _pull:
		var w := 220.0
		var x := clampf(c.x - w / 2.0, 20.0, size.x - w - 20.0)
		UiKit.draw_bar(_ring, Rect2(x, c.y - 170.0, w, 24.0), _pull.progress, UiKit.LEAF)
		UiKit.draw_bar(_ring, Rect2(x, c.y - 138.0, w, 14.0), _pull.grip, UiKit.DANGER if _pull.tense else UiKit.SUN)


# ─── 아래 판과 마무리 ───────────────────────────────

func _refresh() -> void:
	_header.refresh()
	_left.text = "%d" % maxi(0, Flat.DIGS - _digs)
	_tide.value = clampf(float(GameState.time_minutes - _start) / maxf(1.0, _until - _start), 0.0, 1.0)
	if _mode == Mode.LOOK:
		_info.text = "낌새를 살펴봐요 · 물 들어오는 %s" % Bus.clock(_until)
	for c in _basket.get_children():
		c.queue_free()
	if _got.is_empty():
		_basket.add_child(UiKit.text("바구니가 비었어요", "body", UiKit.FOAM_SOFT))
	else:
		_fill_basket(_basket, 48, UiKit.FOAM)


func _fill_basket(box: HBoxContainer, px: int, color: Color) -> void:
	for id in _got:
		var one := UiKit.hbox(4)
		var icon := UiKit.icon_rect("flat/" + id, px)
		if icon:
			one.add_child(icon)
		one.add_child(UiKit.text(str(_got[id]), "h2", color))
		box.add_child(one)


## 다 했거나 물이 들어오면 캔 것을 모아 보여 준다
func _finish(why: String) -> void:
	_mode = Mode.DONE
	add_child(UiKit.scrim(0.5))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.paper_panel(28)
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_LG)
	panel.add_child(v)
	v.add_child(UiKit.text(why, "h1", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	if _got.is_empty():
		v.add_child(UiKit.text("낌새가 보이는 구멍부터 파 봐요", "body", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var row := UiKit.hbox(UiKit.SPACE_MD, BoxContainer.ALIGNMENT_CENTER)
		_fill_basket(row, 72, UiKit.INK)
		v.add_child(row)
	var go := UiKit.action("마을로 돌아가기", "primary")
	go.pressed.connect(_leave)
	v.add_child(go)
	UiKit.pop_in(panel)
	Sound.play_sfx("good" if not _got.is_empty() else "page")


func _leave() -> void:
	_mode = Mode.DONE
	if not _got.is_empty():
		var parts := PackedStringArray()
		for id in _got:
			parts.append("%s %d" % [Flat.name_of(id), _got[id]])
		GameState.note("갯벌에서 %s 캤다." % ", ".join(parts), 2)
	GameState.current_location = "flat"
	UiKit.go_to(self, MAP_SCENE)
