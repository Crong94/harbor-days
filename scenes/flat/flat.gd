extends Control
## 물빛 갯벌 해루질 (세로, 11-19. 12-22 펄 긁기로 다시 만듦). 규칙은 Flat.
## 그림: 들어설 때 bg_flat, 펄 윗면 bg_mud_top, 벗겨진 안쪽 bg_mud_under, 캔 것 flat/<id>, 소품 flat/squirt, splash, homi, 돌 flat/stone_a, stone_b
##
## 겹치는 순서: 안쪽 펄 / 묻힌 것 / 윗면(긁은 만큼 셰이더로 지움) / 달아나는 게, 물총 / 차오르는 물 / 판정 표시 / 아래 판
## 손가락으로 끌면 긁고, 다 드러난 것은 그 손 그대로 담긴다 (12-24: 손을 뗐다 다시 누르는 것이 번거로웠다)
## 남은 시간은 막대가 아니라 위에서 내려오는 물로 보여 준다

const FLAT_SCENE := "res://scenes/flat/flat.tscn"
const MAP_SCENE := "res://scenes/map/map.tscn"
const ITEM_W := 96.0
const HUD_H := 124.0
const TOUCH := 66.0
const HOLD_SEC := 0.16 # 드러난 것이 튀어나와 보이고 나서 담기까지
const STONE_W := 136.0
const CRAB_HEAD := 0.45 # 게가 드러나자마자 긁던 손에 잡히지 않게
const HEAL_SEC := 2.5 # 캔 자리가 펄로 메워지는 시간. 구멍이 남아 모이면 징그럽다

enum Mode { PLAY, PULL, BUSY, DONE }

var _header: GameHeader
var _under: Control # 묻힌 것
var _over: Control # 윗면보다 위: 달아나는 게, 물총
var _marks: Control # 낙지 당기기 막대 (판정 표시라 코드로 그린다)
var _homi: TextureRect
var _patch: Flat.Patch
var _mask: ImageTexture
var _dirty := false
var _board: Array = []
var _views: Array = [] # 묻힌 것마다 {"icon", "tell", "ready", "run", "dir"}
var _mode := Mode.PLAY
var _start := 0
var _until := 0
var _limit := Flat.VISIT # 이 자리에 물이 다 차는 게임 분
var _gone_min := 0.0 # 이 자리에서 흐른 게임 분
var _got: Dictionary = {}
var _sunk := 0 # 물에 잠겨 못 캔 것
var _t := 0.0
var _at := -1
var _pull: Flat.Pull
var _push := -1 # 밀고 있는 돌
var _push_from := Vector2.ZERO
var _hint := 0.0 # "돌은 옆으로 밀어요"를 보여 주는 남은 초
var _holding := false
var _scraping := false
var _last := Vector2.ZERO
var _finger := Vector2.ZERO
var _last_ms := 0
var _speed := 0.0
var _since_burst := 0.0
var _rough := 0.0 # "살살!"을 보여 주는 남은 초
var _plop := 0.0 # 물총 소리가 겹치지 않게 쉬는 초
var _info: Label
var _water: ColorRect
var _edge := 0.0 # 화면에 보이는 물 끝 높이
var _basket: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inside := UiKit.cover_art("bg_mud_under")
	add_child(inside)
	_under = _layer()
	var top := UiKit.cover_art("bg_mud_top")
	add_child(top)
	_over = _layer()
	_water = ColorRect.new()
	_water.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water.material = ShaderMaterial.new()
	_water.material.shader = load("res://scripts/ui/tide_edge.gdshader")
	add_child(_water)
	_homi = _sprite("homi", 92.0)
	_homi.hide()
	add_child(_homi)
	_marks = _layer()
	_marks.draw.connect(_draw_marks)
	_header = GameHeader.new()
	add_child(_header)

	_start = GameState.time_minutes
	_until = Flat.open_until(GameState.day, GameState.time_minutes)
	if _until < 0:
		_until = GameState.time_minutes + 60 # 지도에서 막지만 혹시 몰라
	_limit = minf(Flat.VISIT, _until - _start)
	var visit := int(GameState.flags.get("flat_visit_%d" % GameState.day, 0))
	GameState.flags["flat_visit_%d" % GameState.day] = visit + 1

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

	var screen := get_viewport_rect().size
	_patch = Flat.Patch.new(screen)
	_mask = ImageTexture.create_from_image(_mask_image())
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/ui/mud_scratch.gdshader")
	mat.set_shader_parameter("mask", _mask)
	mat.set_shader_parameter("span", Vector2(_patch.w, _patch.h) * Flat.Patch.CELL)
	top.material = mat
	var y0 := GameHeader.BOTTOM + 130.0
	_board = Flat.board(GameState.day, visit, Rect2(64, y0, screen.x - 128, screen.y - HUD_H - 80.0 - y0))
	for b in _board:
		_views.append(_make_view(b))
	_edge = _edge_goal()
	_water.material.set_shader_parameter("edge", _edge)
	_refresh()
	Sound.play_bgm("sea")
	_arrive()
	GuideCard.show_once.call_deferred(self, "flat")


func _layer() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


## 넓은 갯벌이 먼저 보이고 발밑으로 다가간다
func _arrive() -> void:
	var wide := UiKit.cover_art("bg_flat")
	if wide == null:
		return
	add_child(wide)
	move_child(wide, _header.get_index())
	wide.pivot_offset = get_viewport_rect().size * Vector2(0.5, 0.8)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(wide, "scale", Vector2.ONE * 1.7, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(wide, "modulate:a", 0.0, 0.35).set_delay(0.25)
	tw.tween_callback(wide.queue_free)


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
	_info = UiKit.text("", "label", UiKit.FOAM)
	_info.add_theme_font_size_override("font_size", 21)
	v.add_child(_info)
	_basket = UiKit.hbox(UiKit.SPACE_MD)
	_basket.custom_minimum_size = Vector2(0, 50)
	v.add_child(_basket)


## 가운데가 돌고 커지는 기준인 그림
func _sprite(id: String, w: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load(ArtSlot.art_path("flat/" + id))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := r.texture.get_size()
	r.size = Vector2(w, w * s.y / s.x)
	r.pivot_offset = r.size / 2.0
	return r


func _make_view(b: Dictionary) -> Dictionary:
	# 낙지는 다리만 보이면 징그러워서 얼굴 그림을 따로 쓴다
	var icon := _sprite("nakji_baby" if b.item == "nakji" else b.item, 156.0 if b.item == "nakji" else ITEM_W)
	icon.position = b.pos - icon.size / 2.0
	icon.rotation = (b.phase - 0.5) * 0.9 if Flat.kind_of(b.item) == "shell" else 0.0
	_under.add_child(icon)
	var tell := _sprite("squirt", 58.0 * Flat.tell_size(b))
	tell.position = b.pos - Vector2(tell.size.x / 2.0, tell.size.y)
	tell.pivot_offset = Vector2(tell.size.x / 2.0, tell.size.y)
	tell.hide()
	_over.add_child(tell)
	var stone: TextureRect = null
	if not b.stone.is_empty():
		icon.hide()
		stone = _sprite("stone_" + b.stone, STONE_W)
		stone.position = b.pos - stone.size / 2.0
		_over.add_child(stone)
	return {"stone": stone, "icon": icon, "tell": tell, "ready": false, "held": 0.0, "run": 0.0, "dir": 1.0, "heal": HEAL_SEC}


func _mask_image() -> Image:
	return Image.create_from_data(_patch.w, _patch.h, false, Image.FORMAT_L8, _patch.data)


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
	_pass(delta / Flat.REAL_SEC)
	_edge = lerpf(_edge, _edge_goal(), 1.0 - exp(-delta * 5.0))
	_water.material.set_shader_parameter("edge", _edge)
	if _dirty:
		_dirty = false
		_mask.update(_mask_image())
		_check_exposed()
	_plop -= delta
	for i in _views.size():
		_step_view(i, delta)
	_rough = maxf(0.0, _rough - delta)
	_hint = maxf(0.0, _hint - delta)
	if _mode == Mode.PULL:
		_step_pull(delta)
	elif _mode == Mode.PLAY:
		_show_info()
		if _board.all(func(b): return b.gone):
			_finish("남김없이 캤어요!" if _sunk == 0 else "이 자리는 다 봤어요")
		elif _gone_min >= _limit:
			_finish("여기는 물이 찼어요")


## 게임 시간이 흐르고 그만큼 물이 찬다
func _pass(minutes: float) -> void:
	_gone_min = minf(_gone_min + minutes, _limit)
	var now := _start + int(_gone_min)
	if now != GameState.time_minutes:
		GameState.time_minutes = now
		_header.refresh()


func _edge_goal() -> float:
	return Flat.edge(Flat.rise(Flat.VISIT * (1.0 - _gone_min / _limit)), GameHeader.BOTTOM + 46.0, size.y - HUD_H - 16.0)


func _show_info() -> void:
	if _rough > 0.0:
		_info.text = "살살! 조개가 놀라요"
	elif _hint > 0.0:
		_info.text = "돌은 옆으로 밀어 뒤집어요"
	elif _views.any(func(v): return v.run > 0.0):
		_info.text = "게가 달아나요! 톡"
	elif _views.any(func(v): return v.ready):
		_info.text = "드러났어요. 톡 눌러 담아요"
	elif _gone_min > _limit * 0.75:
		_info.text = "물이 곧 다 차요!"
	else:
		_info.text = "물이 차기 전에 물총을 긁어요"


func _step_view(i: int, delta: float) -> void:
	var b: Dictionary = _board[i]
	var v: Dictionary = _views[i]
	var on: bool = Flat.tell_on(b, _t) and _patch.exposed(b.pos) < Flat.SEEN
	var tell: TextureRect = v.tell
	if on and not tell.visible:
		tell.scale = Vector2(1.0, 0.2)
		if _plop <= 0.0:
			_plop = 0.5
			Sound.play_sfx("plop", 0.2, -18.0)
	tell.visible = on
	tell.scale.y = minf(1.0, tell.scale.y + delta * 7.0)
	if b.gone and v.heal > 0.0:
		v.heal -= delta
		_patch.refill(b.pos, 130.0, 900.0 * delta / HEAL_SEC)
		_dirty = true
	if b.gone or i == _at:
		return
	if v.run <= 0.0 and _edge > b.pos.y + 16.0:
		_sink(i)
		return
	var icon: TextureRect = v.icon
	if v.run > 0.0:
		v.run -= delta
		if fposmod(v.run, 0.62) > 0.22: # 쪼르르 달리다 멈칫
			icon.position.x += v.dir * float(Flat.RUN[b.item]) * delta
		var c := _center(i).x
		if c < 60.0 or c > size.x - 60.0:
			v.dir = 1.0 if c < 60.0 else -1.0
		icon.rotation = sin(_t * 22.0) * 0.12
		if v.run <= 0.0:
			_lose(i, "쏙 숨었어요")
		elif _scraping and v.run < Flat.CRAB_SEC - CRAB_HEAD and _finger.distance_to(_center(i)) < TOUCH * 0.8:
			_land(i)
	elif v.ready:
		icon.scale = Vector2.ONE * (1.14 + sin(_t * 9.0) * 0.08)
		v.held += delta
		if _scraping and v.held > HOLD_SEC and _finger.distance_to(_center(i)) < TOUCH:
			_take(i)


## 물에 잠겼다
func _sink(i: int) -> void:
	_board[i].gone = true
	_sunk += 1
	if _push == i:
		_push = -1
	_views[i].tell.hide()
	_views[i].heal = 0.0
	if _views[i].ready:
		_float_text(_board[i].pos, "물에 잠겼어요", UiKit.FOAM)
	_views[i].ready = false
	create_tween().tween_property(_views[i].icon, "modulate:a", 0.0, 0.4)


func _center(i: int) -> Vector2:
	return _views[i].icon.position + _views[i].icon.size / 2.0


## 긁은 뒤: 다 드러난 것은 담을 수 있고, 게는 달아나기 시작한다
func _check_exposed() -> void:
	for i in _board.size():
		var b: Dictionary = _board[i]
		var v: Dictionary = _views[i]
		if b.gone or v.ready or v.run > 0.0 or v.stone:
			continue
		var e := _patch.exposed(b.pos)
		if b.item == "ge":
			if e >= Flat.CRAB_SEEN:
				v.run = Flat.CRAB_SEC
				v.dir = 1.0 if b.pos.x > _finger.x else -1.0 # 손가락 반대쪽으로
				v.icon.reparent(_over)
				Haptics.play("bite")
				Sound.play_sfx("pop")
		elif e >= Flat.READY:
			v.ready = true
			v.icon.reparent(_over)
			v.icon.rotation = 0.0
			Haptics.play("tap")
			Sound.play_sfx("pop", 0.1, -4.0)


# ─── 긁기와 누르기 ──────────────────────────────────

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press(e.position)
		else:
			_holding = false
			_scraping = false
			_drop_stone()
			_homi.hide()
		accept_event()
	elif e is InputEventMouseMotion and (_scraping or _holding or _push >= 0):
		_finger = e.position
		if _push >= 0:
			_push_stone(e.position)
		elif _scraping:
			_drag(e.position)
		accept_event()


func _press(p: Vector2) -> void:
	_finger = p
	if _mode == Mode.PULL:
		_holding = true
		return
	if _mode != Mode.PLAY:
		return
	var i := _pick(p)
	if i >= 0:
		_scraping = true
		_last = p
		_last_ms = Time.get_ticks_msec()
		_take(i)
		return
	_push = _stone_at(p)
	if _push >= 0:
		_push_from = p
		Haptics.play("tap")
		Sound.play_sfx("tap")
		return
	_scraping = true
	_last = p
	_last_ms = Time.get_ticks_msec()
	_speed = 0.0
	if p.y > _edge:
		# 톡 누르기만 해도 조금 파인다
		_patch.scrape(p - Vector2(24, 0), p + Vector2(24, 0))
		_dirty = true
		_pass(48.0 / Flat.PX_PER_MIN)
		_burst(p, 58.0)
		Sound.play_sfx("step", 0.25, -13.0)


# ─── 돌 뒤집기 ──────────────────────────────────────

func _stone_at(p: Vector2) -> int:
	for i in _board.size():
		if _views[i].stone and not _board[i].gone and not _views[i].ready and _views[i].run <= 0.0 and p.distance_to(_board[i].pos) < STONE_W * 0.55:
			return i
	return -1


## 미는 만큼 들썩이다가 STONE_PUSH를 넘으면 뒤집힌다
func _push_stone(p: Vector2) -> void:
	var stone: TextureRect = _views[_push].stone
	var d := p - _push_from
	if _mode != Mode.PLAY or _paused():
		return
	if d.length() < Flat.STONE_PUSH:
		stone.position = _board[_push].pos - stone.size / 2.0 + d * 0.35
		stone.rotation = d.x / Flat.STONE_PUSH * 0.2
		return
	var i := _push
	_push = -1
	_flip(i, d.normalized())


## 다 못 밀고 손을 떼면 제자리로
func _drop_stone() -> void:
	if _push < 0:
		return
	var stone: TextureRect = _views[_push].stone
	var home: Vector2 = _board[_push].pos - stone.size / 2.0
	_push = -1
	_hint = 2.0
	var tw := create_tween().set_parallel()
	tw.tween_property(stone, "position", home, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(stone, "rotation", 0.0, 0.18)


## 돌이 민 쪽으로 굴러가고 밑에 있던 것이 나온다
func _flip(i: int, dir: Vector2) -> void:
	var b: Dictionary = _board[i]
	var v: Dictionary = _views[i]
	var stone: TextureRect = v.stone
	_pass(Flat.STONE_MIN)
	Haptics.play("hook")
	Sound.play_sfx("land")
	_burst(b.pos, 120.0)
	var turn := 1.0 if dir.x >= 0.0 else -1.0
	var tw := create_tween()
	tw.tween_property(stone, "position", stone.position + dir * 112.0, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(stone, "rotation", turn * PI, 0.32).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(stone, "modulate:a", 0.0, 0.35)
	v.heal = 0.0
	var icon: TextureRect = v.icon
	icon.reparent(_over)
	_over.move_child(stone, -1)
	icon.rotation = 0.0
	icon.show()
	match Flat.kind_of(b.item):
		"crab":
			v.run = Flat.CRAB_SEC
			v.dir = -turn # 돌이 간 반대쪽으로
			Sound.play_sfx("pop")
		"dud":
			b.gone = true
			_float_text(b.pos, "불가사리네요", UiKit.FOAM)
			var away := create_tween()
			away.tween_interval(0.9)
			away.tween_property(icon, "modulate:a", 0.0, 0.35)
		_:
			v.ready = true
			Sound.play_sfx("pop", 0.1, -4.0)


## 드러난 것을 담는다. 낙지는 당기기로 넘어간다
func _take(i: int) -> void:
	if _board[i].item != "nakji":
		_land(i)
		return
	_at = i
	_mode = Mode.PULL
	_holding = true
	_scraping = false
	_homi.hide()
	_pull = Flat.Pull.new()
	_pull.rng.randomize()
	_info.text = "낙지다! 꾹 눌러 당겨요"
	Haptics.play("bite")
	Sound.play_sfx("surge")


## 누른 곳에서 가장 가까운, 담을 수 있는 것
func _pick(p: Vector2) -> int:
	var best := -1
	var best_d := TOUCH
	for i in _views.size():
		if _board[i].gone or not (_views[i].ready or _views[i].run > 0.0):
			continue
		var d := p.distance_to(_center(i))
		if d < best_d:
			best_d = d
			best = i
	return best


func _drag(p: Vector2, sec := -1.0) -> void:
	var now := Time.get_ticks_msec()
	if sec < 0.0:
		sec = maxf(0.004, (now - _last_ms) / 1000.0)
	var dist := _last.distance_to(p)
	if dist < 3.0 or _mode != Mode.PLAY or _paused():
		return
	_speed = lerpf(_speed, dist / sec, clampf(sec / 0.06, 0.1, 1.0)) # 한 번 튄 값에 놀라지 않게
	if p.y < _edge: # 잠긴 곳은 안 파인다
		_last = p
		_last_ms = now
		_homi.hide()
		return
	_patch.scrape(_last, p)
	_dirty = true
	for i in _board.size():
		_startle(i, p, dist)
	_last = p
	_last_ms = now
	_pass(dist / Flat.PX_PER_MIN)
	_homi.show()
	_homi.position = p - _homi.size * Vector2(0.25, 0.92)
	_since_burst += dist
	if _since_burst > 95.0:
		_since_burst = 0.0
		_burst(p, 58.0)
		Haptics.play("tick")
		Sound.play_sfx("step", 0.25, -13.0)


func _startle(i: int, p: Vector2, dist: float) -> void:
	var b: Dictionary = _board[i]
	if b.gone or _views[i].ready or Flat.kind_of(b.item) != "shell" or p.distance_to(b.pos) > Flat.Patch.BRUSH + 14.0:
		return
	if _patch.exposed(b.pos) < Flat.SEEN:
		return
	var r := Flat.startle(b, dist, _speed)
	if _speed > Flat.FAST:
		if _rough <= 0.0:
			_float_text(b.pos - Vector2(0, 110), "살살!", UiKit.FOAM)
			Haptics.play("danger")
		_rough = 0.7
		_views[i].icon.rotation += randf_range(-0.08, 0.08)
	if r.is_empty():
		return
	_patch.refill(b.pos, 96.0, 900.0 if r == "gone" else 120.0)
	Haptics.play("lost")
	Sound.play_sfx("slip", 0.1, -4.0)
	_burst(b.pos, 110.0)
	if r == "gone":
		_views[i].icon.hide()
	_float_text(b.pos, "다 숨어 버렸어요" if r == "gone" else "하나 숨었어요", UiKit.FOAM)


func _step_pull(delta: float) -> void:
	var was := _pull.tense
	var r := _pull.step(delta, _holding)
	var icon: TextureRect = _views[_at].icon
	icon.rotation = sin(_t * (12.0 if _pull.tense else 4.0)) * 0.05
	icon.scale = Vector2.ONE * (1.1 + _pull.progress * 0.35)
	if _pull.tense != was:
		_info.text = "버텨요! 손을 놓아요" if _pull.tense else "지금! 꾹 당겨요"
		Haptics.play("danger" if _pull.tense else "pull")
		Sound.play_sfx("surge" if _pull.tense else "tick", 0.05, -8.0)
	_marks.queue_redraw()
	if r.is_empty():
		return
	var i := _at
	_at = -1
	_mode = Mode.PLAY
	_scraping = _holding # 누르고 있던 손으로 이어서 긁는다
	_holding = false
	_last = _finger
	_last_ms = Time.get_ticks_msec()
	if r == "catch":
		_land(i)
	else:
		_lose(i, "힘이 빠져서 놓쳤어요")


# ─── 결과 ───────────────────────────────────────────

func _land(i: int) -> void:
	var id: String = _board[i].item
	_board[i].gone = true
	_views[i].ready = false
	_views[i].run = 0.0
	var n: int = _board[i].n
	Flat.keep(GameState, id, n)
	_got[id] = int(_got.get(id, 0)) + n
	Sound.play_sfx("newfish" if id == "nakji" else "catch")
	Haptics.play("catch")
	var icon: TextureRect = _views[i].icon
	icon.reparent(_marks)
	if id == "nakji": # 펄에서 쏙 뽑혀 나온 모습으로
		icon.texture = load(ArtSlot.art_path("flat/nakji"))
	icon.rotation = 0.0
	_float_text(_center(i), "%s +%d" % [Flat.name_of(id), n] if n > 1 else Flat.name_of(id) + "!", UiKit.SUN)
	var tw := create_tween()
	tw.tween_property(icon, "position:y", icon.position.y - 60.0, 0.18).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(icon, "scale", Vector2.ONE * 1.25, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(icon, "position", Vector2(20 + 92.0 * _got.keys().find(id), size.y - 110.0), 0.3).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(icon, "scale", Vector2.ONE * 0.5, 0.3)
	tw.tween_callback(icon.hide)
	_refresh()


func _lose(i: int, msg: String) -> void:
	_board[i].gone = true
	_views[i].ready = false
	_views[i].run = 0.0
	Sound.play_sfx("bad", 0.0, -10.0)
	Haptics.play("lost")
	var c := _center(i)
	_burst(c, 90.0)
	_float_text(c, msg, UiKit.FOAM)
	var icon: TextureRect = _views[i].icon
	var tw := create_tween()
	tw.tween_property(icon, "scale", Vector2.ZERO, 0.2).set_ease(Tween.EASE_IN)
	tw.tween_callback(icon.hide)


## 튀는 펄
func _burst(at: Vector2, w: float) -> void:
	var s := _sprite("splash", w)
	_over.add_child(s)
	s.position = at - s.size / 2.0
	s.scale = Vector2.ONE * 0.4
	var tw := create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2.ONE * 1.15, 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.2).set_delay(0.14)
	tw.chain().tween_callback(s.queue_free)


func _float_text(at: Vector2, msg: String, color: Color) -> void:
	var l := UiKit.text(msg, "h2", color, HORIZONTAL_ALIGNMENT_CENTER)
	UiKit.outlined(l, 10)
	_marks.add_child(l)
	var w := l.get_minimum_size().x
	l.position = Vector2(clampf(at.x - w / 2.0, 16.0, size.x - w - 16.0), at.y + 26.0)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)


## 낙지 당기기: 끌려 나온 만큼과 손힘
func _draw_marks() -> void:
	if _mode != Mode.PULL or _at < 0:
		return
	var c := _center(_at)
	var w := 220.0
	var x := clampf(c.x - w / 2.0, 20.0, size.x - w - 20.0)
	UiKit.draw_bar(_marks, Rect2(x, c.y - 128.0, w, 24.0), _pull.progress, UiKit.LEAF)
	UiKit.draw_bar(_marks, Rect2(x, c.y - 96.0, w, 14.0), _pull.grip, UiKit.DANGER if _pull.tense else UiKit.SUN)


# ─── 아래 판과 마무리 ───────────────────────────────

func _refresh() -> void:
	for c in _basket.get_children():
		c.queue_free()
	if _got.is_empty():
		_basket.add_child(UiKit.text("바구니가 비었어요", "body", UiKit.FOAM_SOFT))
	else:
		_basket.add_theme_constant_override("separation", UiKit.SPACE_MD if _got.size() <= 6 else 6)
		_fill_basket(_basket, 48 if _got.size() <= 6 else 42, UiKit.FOAM)
	_marks.queue_redraw()


func _fill_basket(box: Container, px: int, color: Color) -> void:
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
	_scraping = false
	_homi.hide()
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
	var total := 0
	for id in _got:
		total += int(_got[id])
	var best := int(GameState.flags.get("flat_best", 0))
	if total > best:
		GameState.flags["flat_best"] = total
		if best > 0:
			var tag := UiKit.status_tag("한 자리 최고 기록 %d개" % total, UiKit.GOLD_SOFT, UiKit.GOLD_DARK, Vector2(280, 44))
			tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(tag)
	if _got.is_empty():
		v.add_child(UiKit.text("위쪽 물총부터 살살 긁어 봐요", "body", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		var row := HFlowContainer.new() # 종류가 많으면 두 줄
		row.alignment = FlowContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("h_separation", UiKit.SPACE_MD)
		row.add_theme_constant_override("v_separation", UiKit.SPACE_SM)
		_fill_basket(row, 72, UiKit.INK)
		v.add_child(row)
	# 물 빠진 때가 남았으면 옆 자리에서 더
	var until := Flat.open_until(GameState.day, GameState.time_minutes)
	if until > 0:
		var when := UiKit.text("갯벌은 %s까지 열려 있어요" % Bus.clock(until), "body", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		v.add_child(when)
		var more := UiKit.action("옆 자리로 옮기기", "primary")
		more.pressed.connect(func():
			more.disabled = true
			_note()
			UiKit.go_to(self, FLAT_SCENE))
		v.add_child(more)
	var go := UiKit.action("마을로 돌아가기", "secondary" if until > 0 else "primary")
	go.pressed.connect(_leave)
	v.add_child(go)
	UiKit.pop_in(panel)
	Sound.play_sfx("good" if not _got.is_empty() else "page")


func _leave() -> void:
	_note()
	GameState.current_location = "flat"
	UiKit.go_to(self, MAP_SCENE)


func _note() -> void:
	_mode = Mode.DONE
	if not _got.is_empty():
		var parts := PackedStringArray()
		for id in _got:
			parts.append("%s %d" % [Flat.name_of(id), _got[id]])
		GameState.note("갯벌에서 %s 캤다." % ", ".join(parts), 2)
