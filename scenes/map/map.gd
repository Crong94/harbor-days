extends Control
## 물빛울포 마을 지도. 화면보다 큰 가로 지도를 손가락(마우스)으로 끌어 둘러보고, 장소 핀을 골라 이동한다.
## 지도 그림: assets/art/map_village.png (세로 2:3 지도, 12-02). 핀 위치는 scripts/data/locations.gd
##
## 구성: 맨 위 공통 헤더(고정) / 끌어서 움직이는 지도와 핀 / 아래 종이 시트(장소 정보와 이동)
## 지도는 화면 너비의 MAP_SCREENS배 너비로 보여 준다 (위아래로 주로 끌고 옆으로는 조금). 처음에는 지금 있는 곳을 가운데에 둔다.

const SERVICE_SCENE := "res://scenes/restaurant/service.tscn"
const TOWN_SCENE := "res://scenes/town/town_market.tscn"
## 지도 높이를 화면 높이의 몇 배로 보여 줄지
const MAP_SCREENS := 1.5
## 이만큼 움직여야 끌기로 본다 (그보다 적으면 탭)
const DRAG_START := 12.0
const TOP_SLACK := 70.0
## 손을 뗀 뒤 미끄러짐이 줄어드는 정도 (1초에 남는 비율)
const FLING_KEEP := 0.02

var _view: Control # 지도를 잘라 보여 주는 창
var _world: Control # 지도 그림과 핀을 담고 통째로 움직인다
var _map: TextureRect
var _pins := {} # id → Control
var _garden_layer: Control
var _walker_layer: Control # 걷는 주민 (텃밭 위, 핀 아래)
var _walkers := {} # id → MapWalker
var _walk_t := 0.0
var _talk_i := {} # 주민마다 다음에 할 말 번호
var _header: GameHeader
var _sheet: PanelContainer
var _sheet_title: Label
var _sheet_icon: TextureRect
var _sheet_desc: Label
var _sheet_time: PanelContainer
var _sheet_thumb: HBoxContainer # 지도에서 잘라 낸 건물 썸네일 자리
var _sheet_chips: HFlowContainer # 이동, 도착, 이야기, 부탁 칩
var _sheet_note: VBoxContainer # 안내 상자 (낚시 시간, 물때, 문 닫음 같은 것)
var _go_btn: Button
var _toast: PanelContainer
var _toast_label: Label
var _selected := ""
var _action := "" # 시트의 큰 버튼이 할 일: go(이동), open(가게 열기), sleep(자기), "" (못 함)

var _press := false
var _press_at := Vector2.ZERO
var _dragging := false
var _moved := false # 이번 누름이 끌기였으면 핀 탭을 무시한다
var _velocity := Vector2.ZERO
var _focus_tween: Tween
var _drawer: DayDrawer
var _zone_btns := {} # 구역 id → 칩 단추 (위쪽 구역 줄)
var _zone := "" # 지금 보고 있는 구역
var _dock: PanelContainer # 아래 엄지 줄: 지금 여기 / 오늘 할 일 / 다음 할 일
var _todo_btn: Button
var _tracker: QuestTracker # 이야기 요약 (12-07)
var _step_btn: Button
var _step_target := ""
var _player: MapWalker # 지금 있는 곳에 서 있는 주인공. 이동할 때 길을 따라 걷는다 (12-03)
var _walking := false
var _walk_skip := false
var _goal_mark: Control # 다음 갈 곳 위에서 통통 튀는 "여기!" 표시 (12-03)
var _goal_tween: Tween
## 처음 며칠은 지도에 올 때 다음 갈 곳으로 지도를 옮겨 보여 준다 (12-03 사용자: 처음엔 뭘 해야 할지 모르겠다)
const GUIDE_DAYS := 7
## "여기!" 표시가 지도 위쪽 이 높이(지도 안 px)보다 위로 올라가면 핀 아래로 뒤집는다
const GOAL_FLIP_Y := 150.0
var _dialogue: DialogueBox # 이야기 사건과 잡담 (처음 쓸 때 만든다)
## 시트의 덧붙은 버튼들 (11-19): 선물하기(Friends), 앱 만들어 주기(AppWork), 세라와 요리 연구(Menu)
var _extras: VBoxContainer
var _gift_sheet: Control
var _gift_list: VBoxContainer
var _gift_title: Label
var _gift_who := ""
var _tank_sheet: Control
var _wait_sheet: Control # 시간 보내기 (WaitTime)
var _tank_list: VBoxContainer
var _tank_title: Label
const APP_SCENE := "res://scenes/village/app_work.tscn"
const LAB_SCENE := "res://scenes/restaurant/menu_lab.tscn"


func _ready() -> void:
	# 갯바위 열기 전 저장: 이미 도감에 감성돔이 있으면 잡은 것으로 친다 (Story mansu_rocks)
	if GameState.dex.has("gamseongdom"):
		GameState.flags["caught_gamseongdom"] = true
	var sea := ColorRect.new()
	sea.color = Color("2f86b8")
	sea.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sea)

	_view = Control.new()
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.add_child(_world)
	_map = TextureRect.new()
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.stretch_mode = TextureRect.STRETCH_SCALE
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ArtSlot.has_art("map_village"):
		_map.texture = load(ArtSlot.art_path("map_village"))
	_world.add_child(_map)
	# 텃밭 이랑 조각 (심은 작물이 지도에 보인다). 핀보다 아래
	_garden_layer = Control.new()
	_garden_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_garden_layer)
	_walker_layer = Control.new()
	_walker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_walker_layer)
	_rebuild_walkers()
	_player = MapWalker.new()
	_player.walker_id = "player"
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.visible = MapWalker.has_sheet("player")
	_walker_layer.add_child(_player)
	_rebuild_pins()
	_apply_weather()

	# 헤더 아래 글자가 잘 읽히게 위쪽만 살짝 어둡게
	add_child(UiKit.shade([[0.0, 0.45], [0.14, 0.0], [1.0, 0.0]]))
	_build_top_bar()
	_build_sheet()
	_build_toast()
	# 하루 서랍 (오른쪽 끝 탭). 줄을 누르면 그 장소를 고른다
	_build_dock()
	_drawer = DayDrawer.new()
	_drawer.show_tab = false
	add_child(_drawer)
	_drawer.picked.connect(func(id: String):
		if Locations.is_unlocked(id, GameState.flags):
			_select(id))
	resized.connect(_layout_world)
	_layout_world.call_deferred()
	Sound.play_bgm("town")
	UiKit.fade_in(self)
	_guide_later()
	_show_goal_later()
	_vip_announce_later()
	# 식당 등급 (12-07): 평판은 게시판, 앱, 이야기에서도 오르니 지도에 올 때도 본다
	var up := ShopGrade.update(GameState)
	if up > 0:
		GameState.notices.append("식당 등급이 ★%d %s 올랐어요. 가게에 들러 봐요" % [up, Josa.attach(ShopGrade.name_of(up), "으로/로")])
	_autosave.call_deferred()
	if not GameState.flags.get("map_drag_hint", false):
		GameState.flags["map_drag_hint"] = true
		_show_toast.call_deferred("'여기!' 표시가 지금 갈 곳이에요. 지도는 끌어서 둘러봐요")
	else:
		_show_toast.call_deferred(DayFlow.next_hint(GameState.time_minutes, GameState.opened_today, GameState.day_fished, Tide.best_start(GameState.day) if GameState.has_flag("first_guest_done") else -1))
	_show_notices.call_deferred(2.6)


## 지도에 올 때마다 진행을 저장한다. 화면 찍기용 장면(_shot) 안에 끼워 넣은 지도는 저장하지 않는다
## 처음 지도 안내 (11-26): 이야기 대사가 없을 때 한 번만
func _guide_later() -> void:
	if not GameState.has_flag("first_guest_done"):
		return
	GuideCard.attach_help(self, "map")
	if GameState.flags.get("guide_map", false):
		return
	# 다음 갈 곳으로 지도가 옮겨 간 뒤에 띄운다 (_show_goal_later)
	await get_tree().create_timer(2.2 if GameState.day <= GUIDE_DAYS else 1.2).timeout
	if is_inside_tree() and not (_dialogue and _dialogue.visible):
		GuideCard.show_once(self, "map")


## 특별 손님 예고 (Vip, 12-03): 예고할 날이면 아침에 그 사람이 찾아오거나 전화가 온다. 한 번만
func _vip_announce_later() -> void:
	Vip.sync(GameState)
	var p := Vip.plan(GameState)
	if p.is_empty():
		return
	if p.get("told", false):
		_vip_remind_later()
		return
	await get_tree().create_timer(1.4).timeout
	while is_inside_tree() and ((_dialogue and _dialogue.visible) or _walking or _has_guide_card()):
		await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return
	Sound.play_sfx("door")
	_play_story(Vip.announce_lines(p), func():
		Vip.mark_told(GameState)
		_drawer.refresh_dot()
		_refresh_hud()
		_show_toast("특별 손님 예약 · D-%d · 하루 서랍에 적어 뒀어요" % Vip.days_left(GameState)))


## 특별 손님 리마인드 (12-08): 방문 전날과 당일 아침에 세라가 한 번 짚어 준다 (Vip.remind_lines)
func _vip_remind_later() -> void:
	if Vip.remind_lines(GameState).is_empty():
		return
	await get_tree().create_timer(1.6).timeout
	while is_inside_tree() and ((_dialogue and _dialogue.visible) or _walking or _has_guide_card()):
		await get_tree().create_timer(0.5).timeout
	if not is_inside_tree():
		return
	var lines := Vip.remind_lines(GameState)
	if lines.is_empty():
		return
	Vip.mark_reminded(GameState)
	_play_story(lines, func():
		_show_toast("특별 손님 · %s · %s" % ["오늘 저녁" if Vip.days_left(GameState) <= 0 else "내일 저녁", Vip.need_text(Vip.plan(GameState))]))


func _has_guide_card() -> bool:
	for c in get_children():
		if c is GuideCard:
			return true
	return false


## 처음 며칠: 지금 있는 곳을 먼저 보여 준 뒤 다음 갈 곳으로 지도를 천천히 옮긴다
func _show_goal_later() -> void:
	if GameState.day > GUIDE_DAYS:
		return
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree() or _step_target.is_empty() or _step_target == GameState.current_location:
		return
	if _sheet.visible or (_dialogue and _dialogue.visible) or _press:
		return
	_set_zone(Locations.zone_of(_step_target))
	_center_on(_step_target)


func _autosave() -> void:
	if get_tree().current_scene == self:
		GameState.save_game()


# ─── 지도 크기와 위치 ───────────────────────────────

func _map_size() -> Vector2:
	var ts := _map.texture.get_size() if _map.texture else Vector2(1024, 1536)
	var k := maxf(size.x * MAP_SCREENS / ts.x, size.y / ts.y)
	return ts * k


func _layout_world() -> void:
	var ms := _map_size()
	_world.size = ms
	_map.size = ms
	var ts := _map.texture.get_size() if _map.texture else Vector2(1024, 1536)
	_garden_layer.position = CropDB.PLOT_RECT.position / ts * ms
	_garden_layer.size = CropDB.PLOT_RECT.size / ts * ms
	_layout_pins()
	_center_on(GameState.current_location, false)


## 지도를 끌 수 있는 범위로 묶는다 (지도 밖 빈 곳이 보이지 않게)
func _clamp_pos(p: Vector2) -> Vector2:
	var ms := _world.size
	# 위로는 TOP_SLACK만큼 더 내려올 수 있다: 지도 맨 위 장소(전망대)가 구역 칩 줄에 가리지 않게
	return Vector2(clampf(p.x, minf(size.x - ms.x, 0.0), 0.0), clampf(p.y, minf(size.y - ms.y, 0.0), TOP_SLACK))


## 장소를 보이는 영역(헤더 아래, 시트 위) 가운데로 옮긴다
func _center_on(id: String, animate := true) -> void:
	var loc := Locations.get_loc(id)
	if loc.is_empty():
		return
	_center_on_point(loc.pos, animate)


## 지도 위 한 점(0~1 비율)을 보이는 영역(구역 줄 아래, 시트나 엄지 줄 위) 가운데로
func _center_on_point(pos: Vector2, animate := true) -> void:
	var top := GameHeader.BOTTOM + 70.0
	var cover := 0.0
	if _sheet and _sheet.visible:
		cover = _sheet.size.y + 32.0
	elif _dock and _dock.visible:
		cover = _dock.size.y + 32.0
	var bottom := size.y - cover
	var target_screen := Vector2(size.x / 2.0, (top + bottom) / 2.0 + 30.0)
	var target := _clamp_pos(target_screen - pos * _world.size)
	_velocity = Vector2.ZERO
	if _focus_tween:
		_focus_tween.kill()
	if not animate:
		_world.position = target
		return
	_focus_tween = create_tween()
	_focus_tween.tween_property(_world, "position", target, UiKit.MOTION_SLOW).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ─── 끌기 ───────────────────────────────────────────
# 핀(버튼)이 누름을 먼저 받아도 끌 수 있게 _input에서 직접 본다. 헤더와 시트, 메뉴 위에서 시작한 누름은 무시한다

func _input(event: InputEvent) -> void:
	if _walking:
		if event is InputEventMouseButton and event.pressed:
			_walk_skip = true
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _can_drag_from(mb.position):
					_press = true
					_press_at = mb.position
					_dragging = false
					_moved = false
					_velocity = Vector2.ZERO
					if _focus_tween:
						_focus_tween.kill()
			else:
				_press = false
				if _dragging:
					_dragging = false
					get_viewport().set_input_as_handled() # 끌기가 끝난 곳의 핀이 눌리지 않게
		elif mb.pressed and _can_drag_from(mb.position):
			# 휠: 위아래, Shift+휠이나 가로 휠: 좌우
			var step := 60.0
			var d := Vector2.ZERO
			match mb.button_index:
				MOUSE_BUTTON_WHEEL_UP: d = Vector2(step, 0) if mb.shift_pressed else Vector2(0, step)
				MOUSE_BUTTON_WHEEL_DOWN: d = Vector2(-step, 0) if mb.shift_pressed else Vector2(0, -step)
				MOUSE_BUTTON_WHEEL_LEFT: d = Vector2(step, 0)
				MOUSE_BUTTON_WHEEL_RIGHT: d = Vector2(-step, 0)
			if d != Vector2.ZERO:
				_world.position = _clamp_pos(_world.position + d)
	elif event is InputEventMouseMotion and _press:
		var mm := event as InputEventMouseMotion
		if not _dragging and mm.position.distance_to(_press_at) > DRAG_START:
			_dragging = true
			_moved = true
		if _dragging:
			_world.position = _clamp_pos(_world.position + mm.relative)
			_track_zone()
			_velocity = _velocity.lerp(mm.relative / maxf(get_process_delta_time(), 0.001), 0.5)
			get_viewport().set_input_as_handled()


func _can_drag_from(p: Vector2) -> bool:
	if _header.is_menu_open() or (_drawer and _drawer.is_open()) or (_dialogue and _dialogue.visible):
		return false
	if p.y < GameHeader.BOTTOM:
		return false
	if _sheet.visible and _sheet.get_global_rect().has_point(p):
		return false
	if _dock and _dock.visible and _dock.get_global_rect().has_point(p):
		return false
	if p.y < GameHeader.BOTTOM + 70.0:
		return false # 구역 칩 줄
	return true


func _process(delta: float) -> void:
	_update_walkers(delta)
	# 손을 떼면 조금 미끄러지다 멈춘다
	if _press or _velocity.length() < 5.0:
		if not _press:
			_velocity = Vector2.ZERO
		return
	_world.position = _clamp_pos(_world.position + _velocity * delta)
	_velocity *= pow(FLING_KEEP, delta)
	_track_zone()


# ─── 걷는 주민 ──────────────────────────────────────

const WALKER_H := 0.055 # 주민 키 (지도 높이 비율)


## 지금 시각에 나와 있는 주민만 만든다 (걷기 그림이 있는 사람만)
## 마을 지도에 그날 날씨를 입힌다 (11-29 사용자): 흐리면 잿빛, 비 오면 어둡게 하고 빗줄기가 내린다
func _apply_weather() -> void:
	var sea := SeaDay.of(GameState.day)
	_apply_light(GameState.time_minutes)
	if sea.weather == "rain":
		var rain := RainLayer.new()
		rain.wind = float(sea.get("wind", 3))
		rain.amount = 0.95
		_view.add_child(rain)


## 날씨 색과 시각 빛(DayLight)을 곱해 지도에 입힌다. 걷는 동안에도 시각을 따라 바뀐다
func _apply_light(minutes: float) -> void:
	_map.modulate = SeaDay.map_tint(SeaDay.of(GameState.day)) * DayLight.tint(minutes)
	_garden_layer.modulate = _map.modulate
	_walker_layer.modulate = _map.modulate.lerp(Color.WHITE, 0.5)


func _rebuild_walkers() -> void:
	for c in _walker_layer.get_children():
		c.queue_free()
	_walkers.clear()
	for w in Walkers.active(GameState.time_minutes, GameState.flags):
		if not MapWalker.has_sheet(w.id):
			continue
		var m := MapWalker.new()
		m.walker_id = w.id
		m.tapped.connect(_on_walker_tapped)
		var trip := Walkers.trip_at(w, GameState.time_minutes)
		m.set_meta("path", Walkers.trip_path(trip))
		m.set_meta("doors", Walkers.trip_doors(trip))
		_walker_layer.add_child(m)
		_walkers[w.id] = m


func _update_walkers(delta: float) -> void:
	_walk_t += delta
	var ms := _world.size
	var h := ms.y * WALKER_H
	var i := 0
	for id in _walkers:
		var m: MapWalker = _walkers[id]
		var p := Walkers.pose(m.get_meta("path"), _walk_t, i * 0.37, m.get_meta("doors"))
		var f := Walkers.frame(p.dir, _walk_t, Walkers.step_fps(Walkers.SPEED * ms.x, h))
		m.size = Vector2(h * 0.8, h)
		m.position = (p.pos as Vector2) * ms.x - Vector2(m.size.x / 2.0, m.size.y)
		m.modulate.a = p.alpha
		m.visible = p.alpha > 0.0
		if m.cell != f[0] or m.flip != f[1]:
			m.cell = f[0]
			m.flip = f[1]
			m.queue_redraw()
		i += 1


## 주민을 누르면 한마디 (지도 아래 알림)
func _on_walker_tapped(id: String) -> void:
	if _moved or (_dialogue and _dialogue.visible):
		return
	var w := Walkers.get_walker(id)
	# 부탁 (Errands): 전할 게 있으면 전하고, 새 부탁이 있으면 듣는다. 없으면 잡담 한마디
	var who: String = Errands.WALKER_PEOPLE.get(id, "")
	if not who.is_empty():
		if not Errands.finishable_for(GameState, who).is_empty():
			_finish_errand(who)
			return
		if not Errands.offer_for(GameState, who).is_empty():
			_start_errand(who)
			return
	var n: int = _talk_i.get(id, 0)
	_talk_i[id] = n + 1
	var lines: Array = Walkers.lines_at(w, GameState.time_minutes)
	Sound.play_sfx("tap", 0.05, -6.0)
	var closer := Walkers.night_greet(GameState, id, who)
	_show_toast("%s: %s%s" % [w.name, GameState.line(lines[n % lines.size()]), "  ♥ +1" if closer else ""])


# ─── 핀 ─────────────────────────────────────────────

func _rebuild_pins() -> void:
	_rebuild_garden()
	for id in _pins:
		_pins[id].queue_free()
	_pins.clear()
	for id in Locations.LIST:
		var teased := Locations.is_teased(id, GameState.flags)
		if not teased and not Locations.is_visible(id, GameState.flags):
			continue # 아직 못 가는 곳은 아무것도 띄우지 않는다 (11-19 사용자 요청. 예전엔 검은 점). 그림에 건물이 있는 곳만 흐린 핀 (12-02)
		var p := _make_lock_pin(id) if teased else _make_pin(id)
		_pins[id] = p
		_world.add_child(p)
	_layout_pins.call_deferred()
	_refresh_dock()


func _make_pin(id: String) -> Control:
	var loc := Locations.get_loc(id)
	var here := id == GameState.current_location
	var b := Button.new()
	b.text = ("● " if here else "") + GameState.line(loc.name)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", UiKit.font("cute"))
	b.add_theme_font_size_override("font_size", 19)
	var bg := UiKit.CORAL if here else UiKit.GLASS_STRONG
	var normal := UiKit.chunky(bg, UiKit.RADIUS_PILL, 0, 3)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 6
	normal.content_margin_bottom = 9
	UiKit.elevate(normal, 1)
	var hover := normal.duplicate()
	hover.bg_color = bg.lightened(0.1)
	var sel := normal.duplicate()
	sel.bg_color = UiKit.SUN
	var focus := UiKit.box(Color.TRANSPARENT, UiKit.RADIUS_PILL, UiKit.SUN, 3, 0)
	focus.set_expand_margin_all(4)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", sel)
	b.add_theme_stylebox_override("focus", focus)
	for st in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	b.add_theme_color_override("font_pressed_color", UiKit.INK)
	b.add_theme_color_override("font_hover_pressed_color", UiKit.INK)
	b.tooltip_text = GameState.line(loc.desc)
	# 장소 아이콘(pin_<id>)은 지도 위 핀에 넣지 않는다 (12-08 사용자: 핀이 커져 화면이 꽉 차 보인다). 장소 창 제목 옆에 쓴다
	b.pressed.connect(_on_pin_pressed.bind(id))
	UiKit._add_press_motion(b)
	var mark := Errands.mark_at(GameState, id, GameState.time_minutes)
	if not mark.is_empty():
		_dress_quest_pin(b, normal, hover, Friends.who_at(id, GameState.time_minutes, GameState.flags), mark)
	return b


## 잠긴 곳 핀 (12-02): 흐린 알약에 이름, 오른쪽 위에 회색 ? 배지. 누르면 시트에 해금 조건이 나온다.
## assets/art/icon_lock.png가 들어오면 ? 대신 자물쇠 그림
func _make_lock_pin(id: String) -> Control:
	var loc := Locations.get_loc(id)
	var b := Button.new()
	b.text = GameState.line(loc.name)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", UiKit.font("cute"))
	b.add_theme_font_size_override("font_size", 18)
	var normal := UiKit.chunky(Color(UiKit.GLASS_STRONG, 0.8), UiKit.RADIUS_PILL, 0, 3, Color(UiKit.OUTLINE, 0.6))
	normal.content_margin_left = 14
	normal.content_margin_right = 20
	normal.content_margin_top = 5
	normal.content_margin_bottom = 8
	var hover := normal.duplicate()
	hover.bg_color = Color(UiKit.GLASS_STRONG, 0.92)
	var focus := UiKit.box(Color.TRANSPARENT, UiKit.RADIUS_PILL, UiKit.SUN, 3, 0)
	focus.set_expand_margin_all(4)
	for st in ["normal", "pressed"]:
		b.add_theme_stylebox_override(st, normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", focus)
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color(UiKit.FOAM, 0.82))
	b.tooltip_text = GameState.line(loc.get("hint", "아직 갈 수 없어요"))
	b.pressed.connect(_on_pin_pressed.bind(id))
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UiKit.box(UiKit.GRAY_DARK, 13, UiKit.FOAM_SOFT, 2, 0))
	badge.custom_minimum_size = Vector2(26, 26)
	if ArtSlot.has_art("icon_lock"):
		var ic := TextureRect.new()
		ic.texture = load(ArtSlot.art_path("icon_lock"))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(ic)
	else:
		var q := UiKit.text("?", "label", UiKit.FOAM, HORIZONTAL_ALIGNMENT_CENTER)
		q.add_theme_font_override("font", UiKit.font("cute"))
		q.add_theme_font_size_override("font_size", 16)
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(q)
	b.add_child(badge)
	var place := func(): badge.position = Vector2(b.size.x - 18.0, -10.0)
	b.resized.connect(place)
	place.call_deferred()
	return b


## 부탁이 있는 핀 (11-29 사용자: ? 표시를 요즘 앱처럼 예쁘게).
## 이름 알약 왼쪽에 부탁하는 사람 얼굴을 넣고, 얼굴 어깨에 작은 알림 배지(? 새 부탁 / ✓ 전할 부탁)를 단다.
## 알약은 따뜻한 크림색에 배지 색 테두리, 바깥으로 옅은 빛이 숨 쉬듯 번진다. 누가 무슨 일로 부르는지 한눈에 보인다
const PIN_FACE := 46.0
const PIN_BADGE := 30.0


func _dress_quest_pin(b: Button, normal: StyleBoxFlat, hover: StyleBoxFlat, who: String, mark: String) -> void:
	var tone: Color = UiKit.LEAF if mark == "✓" else UiKit.CORAL
	for st in [normal, hover]:
		st.bg_color = Color.WHITE if st == normal else UiKit.PAPER
		st.border_color = UiKit.OUTLINE
		st.set_border_width_all(3)
		st.border_width_bottom = 6
		st.content_margin_left = 6 + PIN_FACE + 10
		st.content_margin_right = 22
		st.content_margin_top = 8
		st.content_margin_bottom = 12
		st.shadow_color = Color(UiKit.SUN, 0.75)
		st.shadow_offset = Vector2.ZERO
	b.add_theme_font_size_override("font_size", 21)
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(c, UiKit.INK)
	# 바깥 빛: 햇빛색이 숨 쉬듯 번진다
	var glow := func(v: float):
		normal.shadow_size = int(v)
		hover.shadow_size = int(v)
	var tw := b.create_tween().set_loops()
	tw.tween_method(glow, 3.0, 14.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(glow, 14.0, 3.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 부탁하는 사람 얼굴 (초상화에서 얼굴만 동그랗게)
	var face := _pin_face(who, tone)
	b.add_child(face)
	# 알림 배지: 알약 오른쪽 위 모서리에 걸친다
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := UiKit.box(tone, int(PIN_BADGE / 2.0), Color.WHITE, 3, 0)
	bs.shadow_color = Color(UiKit.SHADOW, 0.3)
	bs.shadow_size = 4
	bs.shadow_offset = Vector2(0, 2)
	badge.add_theme_stylebox_override("panel", bs)
	badge.custom_minimum_size = Vector2(PIN_BADGE, PIN_BADGE)
	var bl := UiKit.text(mark, "label", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	bl.add_theme_font_override("font", UiKit.font("cute"))
	bl.add_theme_font_size_override("font_size", 19)
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(bl)
	b.add_child(badge)
	var place := func():
		face.position = Vector2(6, (b.size.y - 3.0 - PIN_FACE) / 2.0)
		badge.position = Vector2(b.size.x - PIN_BADGE + 8.0, -PIN_BADGE / 2.0 + 2.0)
		badge.pivot_offset = Vector2(PIN_BADGE, PIN_BADGE) / 2.0
	b.resized.connect(place)
	place.call_deferred()
	# 배지는 가끔 톡 튄다
	var pop := badge.create_tween().set_loops()
	pop.tween_interval(1.6)
	pop.tween_property(badge, "scale", Vector2(1.22, 1.22), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(badge, "scale", Vector2.ONE, 0.18)
	b.tooltip_text = "%s · %s" % [Friends.person(who).get("call", who), "부탁을 전할 수 있어요" if mark == "✓" else "부탁이 있어요"]


## 초상화에서 얼굴만 동그랗게 자른다 (대화 아바타는 허리 위까지 담아서 핀에선 얼굴이 너무 작다)
func _pin_face(who: String, ring: Color) -> Control:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.custom_minimum_size = Vector2(PIN_FACE, PIN_FACE)
	frame.size = Vector2(PIN_FACE, PIN_FACE)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_theme_stylebox_override("panel", UiKit.box(Color.WHITE, int(PIN_FACE / 2.0), Color.TRANSPARENT, 0, 0)) # 자르는 틀은 불투명해야 얼굴이 흐려지지 않는다
	var path := Portraits.path(who, "normal")
	if path.is_empty():
		var l := UiKit.text(who.substr(0, 1), "title", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(l)
	else:
		var tex: Texture2D = load(path)
		var w := float(tex.get_width())
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(w * 0.27, tex.get_height() * 0.04, w * 0.46, w * 0.46)
		var tr := TextureRect.new()
		tr.texture = at
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(tr)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size = Vector2(PIN_FACE, PIN_FACE)
	holder.add_child(frame)
	var ringc := Panel.new()
	ringc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ringc.size = Vector2(PIN_FACE, PIN_FACE)
	ringc.add_theme_stylebox_override("panel", UiKit.box(Color.TRANSPARENT, int(PIN_FACE / 2.0), ring, 3, 0))
	holder.add_child(ringc)
	return holder


## 텃밭 이랑마다 심은 작물과 자란 정도에 맞는 조각을 뒤 이랑부터 차례로 덮는다
func _rebuild_garden() -> void:
	for c in _garden_layer.get_children():
		c.queue_free()
	for i in GameState.garden.size():
		var path := CropDB.row_art(GameState.garden[i], GameState.day, i)
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		var r := TextureRect.new()
		r.texture = load(path)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_garden_layer.add_child(r)


## 장소 핀을 지도 그림 위 비율 위치에 놓는다. 핀의 가운데 아래가 그 위치를 가리킨다
func _layout_pins() -> void:
	for id in _pins:
		var c: Control = _pins[id]
		c.reset_size()
		var at: Vector2 = Locations.get_loc(id).pos * _world.size
		if c is Button and Locations.get_loc(id).get("pin", "") == "below":
			c.position = at - Vector2(c.size.x / 2.0, 0.0)
		elif c is Button:
			c.position = at - Vector2(c.size.x / 2.0, c.size.y)
		else:
			c.position = at - c.size / 2.0
	_place_goal_mark()
	if not _walking:
		_place_player(_stand_pos(GameState.current_location), Vector2.ZERO)


## 장소에 서 있을 자리: 그 장소 문 앞 길 위 (12-03 사용자: 길로만 다닌다)
func _stand_pos(id: String) -> Vector2:
	return Locations.door_pos(id)


## 주인공을 지도 위 한 점(0~1 비율)에 세운다. 발이 그 점에 온다. dir이 ZERO면 앞을 보고 서 있다
func _place_player(pos: Vector2, dir: Vector2) -> void:
	if not _player or not MapWalker.has_sheet("player"):
		return
	_player.visible = pos.x >= 0.0
	var ms := _world.size
	var h := ms.y * WALKER_H
	_player.size = Vector2(h * 0.8, h)
	_player.position = pos * ms - Vector2(_player.size.x / 2.0, _player.size.y)
	var f := Walkers.frame(dir, _walk_t, Walkers.step_fps(Walkers.SPEED * ms.x * 3.0, h))
	if _player.cell != f[0] or _player.flip != f[1]:
		_player.cell = f[0]
		_player.flip = f[1]
		_player.queue_redraw()


## 이동 연출 (12-03 사용자: 지도에서 시간이 고정인 것 같다). 주인공이 길을 따라 걷고, 머리 위 시계가 도착 시각까지 돌고,
## 지도 빛이 그 시각을 따라 바뀐다. 화면을 누르면 바로 도착한다. 시간은 이 함수가 끝난 뒤 부르는 쪽이 더한다
const WALK_SEC_PER_MIN := 1.0 / 12.0
func _walk_to(id: String) -> void:
	var from := GameState.current_location
	if from == id or not _player or not _player.visible or not is_inside_tree():
		return
	var mins := Locations.travel_minutes(from, id)
	var ms := _world.size
	var pts: Array = Locations.route(from, id).map(func(p): return (p as Vector2) * ms)
	var total := Walkers.path_length(pts)
	var dur := clampf(mins * WALK_SEC_PER_MIN, 1.5, 3.0)
	var t0 := float(GameState.time_minutes)
	_walking = true
	_walk_skip = false
	_velocity = Vector2.ZERO
	if _focus_tween:
		_focus_tween.kill()
	_dock.hide()
	if _goal_mark:
		_goal_mark.hide()
	Sound.play_sfx("step")
	var el := 0.0
	while el < dur and not _walk_skip and is_inside_tree():
		await get_tree().process_frame
		el += get_process_delta_time()
		var k := clampf(el / dur, 0.0, 1.0)
		var pd: Array = Walkers.point_on(pts, total * k)
		_place_player((pd[0] as Vector2) / ms, pd[1])
		_header.set_minutes(t0 + mins * k)
		_apply_light(t0 + mins * k)
		# 지도가 주인공을 부드럽게 따라간다
		var top := GameHeader.BOTTOM + 70.0
		var target := _clamp_pos(Vector2(size.x / 2.0, (top + size.y) / 2.0) - (pd[0] as Vector2))
		_world.position = _world.position.lerp(target, clampf(get_process_delta_time() * 5.0, 0.0, 1.0))
	if not is_inside_tree():
		return
	_place_player(_stand_pos(id), Vector2.ZERO)
	_header.set_minutes(-1.0)
	_apply_light(t0 + mins)
	_walking = false
	_dock.show()
	if _goal_mark:
		_goal_mark.show()


## "여기!" 표시를 다음 갈 곳 핀 바로 위에 둔다
func _place_goal_mark() -> void:
	if not _goal_mark or not _pins.has(_step_target):
		return
	var pin: Control = _pins[_step_target]
	_goal_mark.reset_size()
	var x := pin.position.x + pin.size.x / 2.0 - _goal_mark.size.x / 2.0
	# 지도 맨 위 장소(방파제, 전망대)는 위에 두면 구역 줄에 가린다 → 핀 아래에 ▲로
	var flip := pin.position.y - _goal_mark.size.y < GOAL_FLIP_Y
	_goal_mark.get_meta("arrow").text = "▲" if flip else "▼"
	_goal_mark.get_child(0).move_child(_goal_mark.get_meta("arrow"), 0 if flip else -1)
	_goal_mark.position = Vector2(x, pin.position.y + pin.size.y + 2.0 if flip else pin.position.y - _goal_mark.size.y - 2.0)


## 다음 할 일 장소 위 "여기!" 표시를 만들거나 지운다. 엄지 줄 큰 단추와 같은 곳을 가리킨다
func _update_goal_mark() -> void:
	if _goal_tween:
		_goal_tween.kill()
	if _goal_mark:
		_goal_mark.queue_free()
		_goal_mark = null
	if not _step_btn.visible or not _pins.has(_step_target):
		return
	_goal_mark = Control.new()
	_goal_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UiKit.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_goal_mark.add_child(v)
	var tag := UiKit.badge("여기!", UiKit.SUN, UiKit.INK)
	tag.get_child(0).add_theme_font_override("font", UiKit.font("cute"))
	tag.get_child(0).add_theme_font_size_override("font_size", 20)
	v.add_child(tag)
	var arrow := UiKit.text("▼", "label", UiKit.SUN, HORIZONTAL_ALIGNMENT_CENTER)
	arrow.add_theme_font_size_override("font_size", 22)
	arrow.add_theme_color_override("font_outline_color", UiKit.OUTLINE)
	arrow.add_theme_constant_override("outline_size", 6)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(arrow)
	_goal_mark.set_meta("arrow", arrow)
	_world.add_child(_goal_mark)
	_goal_mark.custom_minimum_size = v.get_combined_minimum_size()
	_place_goal_mark.call_deferred()
	_goal_tween = create_tween().set_loops()
	_goal_tween.tween_property(v, "position:y", -12.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_goal_tween.tween_property(v, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _on_pin_pressed(id: String) -> void:
	if _moved:
		return # 끌다가 손을 뗀 것
	if _dialogue and _dialogue.visible:
		return # 대사 중에는 다른 장소를 고르지 않는다
	_select(id)


# ─── 상단 ───────────────────────────────────────────

func _build_top_bar() -> void:
	_header = GameHeader.new()
	add_child(_header)
	# 헤더 아래 구역 칩 줄 (12-01 지도 개편). 누르면 그 구역으로 지도가 미끄러져 간다
	var track := UiKit.tab_track()
	track.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	track.offset_left = 16
	track.offset_right = -16
	track.offset_top = GameHeader.BOTTOM + 8.0
	add_child(track)
	var row := UiKit.hbox(UiKit.SPACE_XS)
	track.add_child(row)
	for z in Locations.ZONES:
		var b := UiKit.tab_button(z[1])
		b.add_theme_font_size_override("font_size", 21)
		b.custom_minimum_size.y = 50
		b.pressed.connect(_go_zone.bind(z[0]))
		row.add_child(b)
		_zone_btns[z[0]] = b
	_set_zone(Locations.zone_of(GameState.current_location))
	# 구역 칩 아래 왼쪽: 이야기 요약 (12-07). 펼치면 "모두 보기"로 하루 서랍 이야기 탭
	_tracker = QuestTracker.new()
	_tracker.place = GameState.current_location
	_tracker.show_more = true
	_tracker.position = Vector2(16, GameHeader.BOTTOM + 70.0)
	_tracker.more_pressed.connect(func(): _drawer.open("story"))
	_tracker.row_tap = true
	_tracker.row_pressed.connect(func(t: String):
		if Locations.is_unlocked(t, GameState.flags):
			_select(t))
	add_child(_tracker)


func _refresh_hud() -> void:
	_header.refresh()
	_refresh_dock()
	if _tracker:
		_tracker.place = GameState.current_location
		_tracker.refresh()


func _go_zone(z: String) -> void:
	_set_zone(z)
	if _sheet.visible:
		_close_sheet()
	Sound.play_sfx("tap", 0.05, -6.0)
	_center_on_point(Locations.zone_center(z, GameState.flags))


func _set_zone(z: String) -> void:
	_zone = z
	for k in _zone_btns:
		_zone_btns[k].set_pressed_no_signal(k == z)


## 끌어서 본 곳에 맞춰 구역 칩을 바꾼다: 화면 가운데에서 가장 가까운 구역
func _track_zone() -> void:
	if _world.size.x <= 0.0:
		return
	var mid := (size / 2.0 - _world.position) / _world.size
	var best := ""
	var best_d := INF
	for z in Locations.ZONES:
		var c := Locations.zone_center(z[0], GameState.flags)
		var d := Vector2((c.x - mid.x) * Locations.MAP_ASPECT, c.y - mid.y).length()
		if d < best_d:
			best_d = d
			best = z[0]
	if best != _zone:
		_set_zone(best)


# ─── 아래 엄지 줄 (12-01) ───────────────────────────
# 지금 여기 / 오늘 할 일 (챙길 것 수) / 다음 할 일 큰 단추. 시트가 열리면 숨는다

func _build_dock() -> void:
	_dock = PanelContainer.new()
	_dock.add_theme_stylebox_override("panel", UiKit.glass_box(UiKit.SPACE_MD, UiKit.RADIUS_LG, true))
	_dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dock.offset_left = 12
	_dock.offset_right = -12
	_dock.offset_top = -16
	_dock.offset_bottom = -16
	_dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_dock)
	var row := UiKit.hbox(UiKit.SPACE_SM)
	_dock.add_child(row)
	var here := UiKit.action("지금 여기", "secondary", true)
	here.custom_minimum_size = Vector2(0, 64)
	here.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	here.pressed.connect(func():
		_set_zone(Locations.zone_of(GameState.current_location))
		# 지금 있는 곳 창을 연다. 거기서 바로 들어가거나 시간 보내기를 고른다 (12-03)
		if Locations.is_unlocked(GameState.current_location, GameState.flags):
			_select(GameState.current_location)
		else:
			_center_on(GameState.current_location))
	row.add_child(here)
	_todo_btn = UiKit.action("오늘 할 일", "sun", true)
	_todo_btn.custom_minimum_size = Vector2(0, 64)
	_todo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_todo_btn.pressed.connect(func(): _drawer.open())
	row.add_child(_todo_btn)
	_step_btn = UiKit.action("", "primary", true)
	_step_btn.custom_minimum_size = Vector2(0, 64)
	_step_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step_btn.size_flags_stretch_ratio = 1.4
	_step_btn.pressed.connect(func():
		if not _step_target.is_empty():
			_select(_step_target))
	row.add_child(_step_btn)
	_refresh_dock()


func _refresh_dock() -> void:
	if not _dock:
		return
	var n := DayBrief.gold_count(GameState)
	_todo_btn.text = "오늘 할 일 %d" % n if n > 0 else "오늘 할 일"
	var step := DayBrief.next_step(GameState) if GameState.has_flag("first_guest_done") else {}
	_step_target = step.get("target", "")
	var label: String = step.get("label", "")
	if not _step_target.is_empty() and _step_target != GameState.current_location:
		label += " · %d분" % Locations.travel_minutes(GameState.current_location, _step_target)
	_step_btn.text = label
	_step_btn.visible = not _step_target.is_empty() and Locations.is_unlocked(_step_target, GameState.flags)
	_update_goal_mark()


# ─── 아래 시트 ──────────────────────────────────────

func _build_sheet() -> void:
	_sheet = PanelContainer.new()
	var s := UiKit.paper_box(28, UiKit.RADIUS_LG, 3)
	_sheet.add_theme_stylebox_override("panel", s)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sheet.offset_left = 12
	_sheet.offset_right = -12
	_sheet.offset_top = -16 # 내용 높이만큼 위로 자란다
	_sheet.offset_bottom = -16
	_sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_sheet)
	# 11-26 다시 짬 (사용자: 건물을 누르면 뜨는 창이 성의 없어 보인다).
	# 손잡이 / [지도에서 잘라 낸 건물 썸네일] 이름, 한 줄 설명, 정보 칩(이동, 도착, 이야기) / 안내 상자 / 있는 사람 카드 / 할 일 목록 / 단추
	var v := UiKit.vbox(UiKit.SPACE_MD)
	_sheet.add_child(v)
	var handle := Panel.new()
	handle.custom_minimum_size = Vector2(64, 6)
	handle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	handle.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER_LINE, 3, Color.TRANSPARENT, 0, 0))
	v.add_child(handle)
	var head := UiKit.hbox(UiKit.SPACE_LG)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(head)
	_sheet_thumb = UiKit.hbox(0)
	head.add_child(_sheet_thumb)
	var hv := UiKit.vbox(6)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(hv)
	var title_row := UiKit.hbox(UiKit.SPACE_SM)
	title_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	hv.add_child(title_row)
	_sheet_icon = TextureRect.new()
	_sheet_icon.custom_minimum_size = Vector2(44, 44)
	_sheet_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sheet_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sheet_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(_sheet_icon)
	_sheet_title = UiKit.text("", "h2", UiKit.INK)
	title_row.add_child(_sheet_title)
	_sheet_desc = UiKit.paragraph("", "body", UiKit.INK_SOFT)
	_sheet_desc.add_theme_font_size_override("font_size", 18)
	hv.add_child(_sheet_desc)
	_sheet_chips = HFlowContainer.new()
	_sheet_chips.add_theme_constant_override("h_separation", 6)
	_sheet_chips.add_theme_constant_override("v_separation", 6)
	_sheet_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hv.add_child(_sheet_chips)
	_sheet_note = UiKit.vbox(UiKit.SPACE_SM)
	v.add_child(_sheet_note)
	_extras = UiKit.vbox(UiKit.SPACE_SM)
	v.add_child(_extras)
	var row := UiKit.hbox(UiKit.SPACE_MD)
	var cancel := UiKit.action("닫기", "secondary")
	cancel.custom_minimum_size.x = 150
	cancel.pressed.connect(_close_sheet)
	row.add_child(cancel)
	_go_btn = UiKit.action("가기")
	_go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_go_btn.pressed.connect(_travel)
	row.add_child(_go_btn)
	v.add_child(row)
	_sheet.hide()


## 시트 머리: 썸네일, 칩, 안내 상자. _select 끝에 부른다 (desc 둘째 줄부터는 안내 상자로 옮긴다)
func _fill_sheet_head(id: String, here: bool, travel: int, arrive: int) -> void:
	for c in _sheet_thumb.get_children():
		c.queue_free()
	_sheet_thumb.add_child(UiKit.map_thumb(Locations.get_loc(id).pos, 112))
	_set_sheet_icon(id)
	for c in _sheet_chips.get_children():
		c.queue_free()
	if here:
		_sheet_chips.add_child(UiKit.info_chip("●", "지금 여기", "good"))
	else:
		_sheet_chips.add_child(UiKit.info_chip("→", "%d분" % travel))
		_sheet_chips.add_child(UiKit.info_chip("", "도착 %s" % Bus.clock(arrive), "mute"))
	if not Story.pending(id, GameState.day, arrive, GameState.flags).is_empty():
		_sheet_chips.add_child(UiKit.info_chip("!", "이야기", "warn"))
	var who := Friends.who_at(id, arrive, GameState.flags)
	if Errands.has_ready(GameState, who):
		_sheet_chips.add_child(UiKit.info_chip("✓", "부탁 전하기", "good"))
	elif Errands.has_offer(GameState, who):
		_sheet_chips.add_child(UiKit.info_chip("?", "부탁", "warn"))
	for c in _sheet_note.get_children():
		c.queue_free()
	var parts := _sheet_desc.text.split("\n", false, 1)
	if parts.size() > 1:
		_sheet_desc.text = parts[0]
		_sheet_note.add_child(UiKit.callout(parts[1].strip_edges(), "warn" if _go_btn.disabled else "info"))
	elif _go_btn.disabled and not _go_btn.text.is_empty():
		_sheet_note.add_child(UiKit.callout(_go_btn.text, "warn"))
	_sheet_note.visible = _sheet_note.get_child_count() > 0


## 장소 창 제목 옆 아이콘 (pin_<id>.png가 있을 때만)
func _set_sheet_icon(id: String) -> void:
	var has := ArtSlot.has_art("pin_" + id)
	_sheet_icon.texture = load(ArtSlot.art_path("pin_" + id)) if has else null
	_sheet_icon.visible = has


func _select(id: String) -> void:
	if not Locations.is_unlocked(id, GameState.flags):
		_select_locked(id)
		return
	Story.sync(GameState)
	Sound.play_sfx("tap", 0.05, -6.0)
	_selected = id
	var loc := Locations.get_loc(id)
	_sheet_title.text = GameState.line(loc.name)
	_sheet_desc.text = GameState.line(loc.desc)
	var here := id == GameState.current_location
	var travel := 0 if here else Locations.travel_minutes(GameState.current_location, id)
	_action = "go"
	_go_btn.text = "들어가기" if here else "가기"
	var arrive := GameState.time_minutes + travel
	match id:
		"breakwater":
			if not DayFlow.can_fish(arrive, GameState.day_fished) and not Story.pending(id, GameState.day, arrive, GameState.flags).is_empty():
				_action = "talk" # 낚시 시간은 아니지만 기다리는 사람이 있다 (해솔이 낚시 같은 이야기). 이야기만 보고 지도로
				_go_btn.text = "들어가기" if here else "가기"
			elif not DayFlow.can_fish(arrive, GameState.day_fished):
				_action = ""
				_go_btn.text = "오늘 낮 낚시는 했어요" if GameState.day_fished and DayFlow.can_fish(arrive) else "지금은 낚시 시간이 아니에요"
				_sheet_desc.text = GameState.line(loc.desc) + "
낮 낚시는 아침 6시~오후 5시 사이 하루 한 번(세 시간), 밤 낚시는 9시~11시 반이에요."
		"flat":
			var ft := Flat.open_times(GameState.day)
			var fwhen := "오늘 물 빠지는 때: " + Spots.times_text(ft) if not ft.is_empty() else "오늘은 낮에 물이 안 빠져요."
			var funtil := Flat.open_until(GameState.day, arrive)
			if funtil < 0:
				_action = ""
				_go_btn.text = "지금은 물이 차 있어요"
			else:
				_go_btn.text = ("들어가기" if here else "가기") + " (물 들어오는 %s)" % Bus.clock(funtil)
			_sheet_desc.text = GameState.line(loc.desc) + "\n" + fwhen
		"rocks":
			var times := Spots.rocks_fishing_times(GameState.day)
			var when := "오늘 물 빠지는 낚시 시간: " + Spots.times_text(times) if not times.is_empty() else "오늘은 낚시 시간에 물이 안 빠져요."
			if not Spots.can_fish_rocks(GameState.day, arrive, GameState.day_fished):
				_action = ""
				_go_btn.text = "지금은 물이 차 있어요" if DayFlow.can_fish(arrive, GameState.day_fished) else ("오늘 낮 낚시는 했어요" if GameState.day_fished and DayFlow.can_fish(arrive) else "지금은 낚시 시간이 아니에요")
			else:
				_go_btn.text = "들어가기" if here else "가기 (물 들어오는 %s)" % Bus.clock(Spots.rocks_end(GameState.day, arrive))
			_sheet_desc.text = GameState.line(loc.desc) + "
" + when
		"market":
			if not Market.is_open(arrive):
				_action = ""
				_go_btn.text = "지금은 문을 닫았어요"
				_sheet_desc.text = GameState.line(loc.desc) + "\n새벽 5시부터 오후 5시까지 열어요."
		"shop":
			if GameState.has_flag("first_guest_done"):
				if GameState.opened_today:
					_action = "go" if not here else ""
					_go_btn.text = "오늘 장사는 끝났어요" if here else "가기"
				elif DayFlow.can_open_shop(arrive, false):
					_action = "open"
					_go_btn.text = "가게 열기" if arrive >= DayFlow.SHOP_OPEN else "가게 열기 (저녁 6시로)"
		"bus":
			var dep := Bus.next_departure(arrive)
			var come := Bus.visitors(GameState.reputation, GameState.day, GameState.flags)
			var note := "
오늘 저녁 버스로 외지 손님이 %d명쯤 와요." % come if come > 0 and not GameState.opened_today else ""
			if not Story.pending(id, GameState.day, arrive, GameState.flags).is_empty():
				_action = "talk" # 정류장에 기다리는 사람이 있다. 이야기만 보고 지도로
			elif dep < 0:
				_sheet_desc.text = "읍내 가는 버스는 오늘 끝났어요. 아침 8시에 첫차가 와요." + note
			elif GameState.money < Bus.FARE:
				_action = ""
				_go_btn.text = "차비가 모자라요"
				_sheet_desc.text = "읍내 장터까지 %d분, 차비 %s." % [Bus.RIDE, GameState.format_won(Bus.FARE)] + note
			else:
				_action = "bus"
				_go_btn.text = "%s 버스 타기" % Bus.clock(dep)
				_sheet_desc.text = "읍내 장터까지 %d분, 차비 %s. 돌아오는 버스는 오전 10시, 오후 1시, 4시, 7시예요." % [Bus.RIDE, GameState.format_won(Bus.FARE)] + note
		"town_road":
			# 걸어서 읍내 장터로 (12-07). 차비는 없고 버스보다 오래 걸린다
			if not Bus.can_walk_to_town(arrive):
				_action = ""
				_go_btn.text = "오늘은 늦었어요"
				_sheet_desc.text = "걸어서 %d분이라 장이 파하기 전에 못 닿아요. 내일 아침에 가요." % Bus.WALK
			else:
				_action = "walk_town"
				_go_btn.text = "걸어서 읍내 가기"
				_sheet_desc.text = "읍내 장터까지 걸어서 %d분, 차비는 없어요. 장터 도착 %s" % [Bus.WALK, Bus.clock(arrive + Bus.WALK)]
		"home":
			if GameState.opened_today or GameState.time_minutes >= DayFlow.SHOP_CLOSE:
				_action = "sleep"
				_go_btn.text = "집에 가서 자기"
	_go_btn.disabled = _action.is_empty()
	_fill_extras(id, arrive)
	_fill_sheet_head(id, here, travel, arrive)
	var was_open := _sheet.visible
	_sheet.modulate.a = 1.0 if was_open else 0.0
	_sheet.show()
	_dock.hide()
	_go_btn.grab_focus()
	_settle_sheet.call_deferred(id, was_open)


## 잠긴 곳을 누르면: 이름, "잠김" 칩, 어떻게 열리는지 안내. 가기 단추는 막아 둔다
func _select_locked(id: String) -> void:
	Sound.play_sfx("tap", 0.05, -6.0)
	_selected = id
	var loc := Locations.get_loc(id)
	_action = ""
	_sheet_title.text = GameState.line(loc.name)
	_set_sheet_icon(id)
	_sheet_desc.text = GameState.line(loc.desc)
	_go_btn.text = "아직 갈 수 없어요"
	_go_btn.disabled = true
	for c in _extras.get_children():
		c.queue_free()
	for c in _sheet_thumb.get_children():
		c.queue_free()
	_sheet_thumb.add_child(UiKit.map_thumb(loc.pos, 112))
	for c in _sheet_chips.get_children():
		c.queue_free()
	_sheet_chips.add_child(UiKit.info_chip("?", "잠김", "mute"))
	for c in _sheet_note.get_children():
		c.queue_free()
	_sheet_note.add_child(UiKit.callout(GameState.line(loc.get("hint", "이야기가 더 이어지면 열려요")), "info"))
	_sheet_note.visible = true
	var was_open := _sheet.visible
	_sheet.modulate.a = 1.0 if was_open else 0.0
	_sheet.show()
	_dock.hide()
	_settle_sheet.call_deferred(id, was_open)


## 줄바꿈 글이 처음 잴 때 길게 잡혀 시트가 빈 채 늘어나던 것을 내용 높이로 맞춘 뒤 올라오게 하고, 고른 곳을 가운데로
func _settle_sheet(id: String, was_open: bool) -> void:
	await get_tree().process_frame
	if not is_inside_tree() or not _sheet.visible or _selected != id:
		return
	_sheet.offset_bottom = -16
	_sheet.offset_top = -16 - _sheet.get_combined_minimum_size().y
	_sheet.modulate.a = 1.0
	if not was_open:
		UiKit.rise_in(_sheet, 0.0, 40.0)
	_center_on(id)


## 뒤로가기 (BackButton): 열린 것 하나를 닫았으면 true
func on_back() -> bool:
	for s in [_gift_sheet, _tank_sheet, _wait_sheet]:
		if s and s.visible:
			s.hide()
			return true
	if _drawer.is_open():
		_drawer.close()
		return true
	return false


func _close_sheet() -> void:
	_sheet.hide()
	_dock.show()
	_selected = ""


func _travel() -> void:
	var id := _selected
	var loc := Locations.get_loc(id)
	if _action.is_empty() or _walking:
		return
	_close_sheet()
	await _walk_to(id)
	if not is_inside_tree():
		return
	GameState.time_minutes += Locations.travel_minutes(GameState.current_location, id)
	GameState.current_location = id
	if _action == "open":
		UiKit.go_to(self, SERVICE_SCENE)
		return
	if _action == "bus":
		# 정류장에서 버스를 기다렸다가 타고 읍내로 (차비는 탈 때 낸다)
		GameState.spend(Bus.FARE)
		GameState.time_minutes = Bus.next_departure(GameState.time_minutes) + Bus.RIDE
		Sound.play_sfx("step")
		UiKit.go_to(self, TOWN_SCENE)
		return
	if _action == "walk_town":
		GameState.time_minutes += Bus.WALK
		Sound.play_sfx("step")
		UiKit.go_to(self, TOWN_SCENE)
		return
	if _action == "sleep":
		GameState.end_day()
		Sound.play_sfx("step")
		_refresh_hud()
		_rebuild_pins()
		_show_toast("푹 잤다. %s 아침이 밝았어요" % Calendar.text(GameState.day))
		_drawer.refresh_dot()
		_show_notices.call_deferred(2.6)
		return
	# 이야기 사건이 있으면 지도 위 대사창으로 먼저 보여 주고 이어서 들어간다 (Story)
	var talk_only := _action == "talk"
	Story.sync(GameState)
	var ev := Story.pending(id, GameState.day, GameState.time_minutes, GameState.flags)
	if not ev.is_empty():
		_refresh_hud()
		_play_story(ev.lines, func():
			if ev.has("choice"):
				_ask_choice(ev, id)
				return
			if ev.has("offer"):
				_ask_offer(ev, id, talk_only)
				return
			if ev.get("name_pet", false):
				_ask_pet_name(ev, id, talk_only)
				return
			Story.finish(ev, GameState)
			if talk_only:
				_refresh_hud()
				_rebuild_pins()
				_drawer.refresh_dot()
			else:
				_enter(id))
		return
	if talk_only:
		_refresh_hud()
		return
	_enter(id)


## 장소에 들어간다: 화면이 있으면 그 화면으로, 없으면 지도에 머물며 잡담
func _enter(id: String) -> void:
	var loc := Locations.get_loc(id)
	var scene: String = loc.get("scene", "")
	if not scene.is_empty():
		UiKit.go_to(self, scene)
		return
	Sound.play_sfx("step")
	_refresh_hud()
	_rebuild_pins()
	var talk := Story.small_talk(id, GameState.day)
	if not talk.is_empty():
		_play_story(talk, Callable())
	else:
		_show_toast(GameState.line("%s에 왔어요." % loc.name))


## 마을 사람 개인 이야기 (Story offer): 다른 부탁과 같은 창에서 받을지 고른다. 거절하면 오늘은 다시 묻지 않는다
func _ask_offer(ev: Dictionary, id: String, talk_only: bool) -> void:
	var then := func():
		_refresh_hud()
		_rebuild_pins()
		_drawer.refresh_dot()
		if not talk_only:
			_enter(id)
	ErrandPrompt.choose(self, ev.offer,
		func():
			Story.finish(ev, GameState)
			_play_story(ev.yes_lines, then),
		func():
			Story.decline(ev, GameState)
			_play_story(Errands.decline_by(ev.lines.filter(func(l): return Friends.PEOPLE.has(l.speaker)).back().speaker), then))


## 대사 뒤에 고르는 사건 (StoryCh3 choice). 고르면 이어지는 대사를 보여 주고 들어간다
func _ask_choice(ev: Dictionary, id: String) -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	layer.add_child(UiKit.scrim(0.5))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := UiKit.paper_panel(28)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_LG)
	panel.add_child(v)
	v.add_child(UiKit.text("어떻게 할까?", "h2", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	for i in ev.choice.size():
		var c: Dictionary = ev.choice[i]
		var b := UiKit.action(c.text, "primary" if i == 0 else "secondary")
		b.pressed.connect(func():
			layer.queue_free()
			Sound.play_sfx("tap")
			Story.finish(ev, GameState, i)
			_play_story(c.lines, func(): _enter(id)))
		v.add_child(b)
	UiKit.fade_in(layer, UiKit.MOTION_BASE)


## 펫 이름 짓기 (PetDB 고양이). 지으면 사건을 마치고 이어지는 대사(after_lines)를 보여 준 뒤 들어간다
func _ask_pet_name(ev: Dictionary, id: String, talk_only: bool) -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	layer.add_child(UiKit.scrim(0.5))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := UiKit.paper_panel(28)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_LG)
	panel.add_child(v)
	var slot := ArtSlot.make(PetDB.info("cat").art, "새끼 고양이", Vector2(0, 200))
	v.add_child(slot)
	v.add_child(UiKit.text("고양이 이름을 지어 줘요", "h2", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var edit := UiKit.line_edit(GameState.DEFAULT_PET_NAME, 30, UiKit.INK, GameState.PET_NAME_MAX)
	edit.custom_minimum_size = Vector2(0, 66)
	v.add_child(edit)
	var err := UiKit.text("비워 두면 %s예요" % GameState.DEFAULT_PET_NAME, "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(err)
	var ok := UiKit.action("이 이름으로 할게요", "primary")
	ok.custom_minimum_size.y = 68
	v.add_child(ok)
	var done := func():
		var problem := GameState.validate_pet_name(edit.text)
		if not problem.is_empty():
			err.text = problem
			err.add_theme_color_override("font_color", UiKit.RED_BTN)
			Sound.play_sfx("bad", 0.0, -6.0)
			return
		var t := edit.text.strip_edges()
		GameState.pet_name = t if not t.is_empty() else GameState.DEFAULT_PET_NAME
		layer.queue_free()
		Sound.play_sfx("good")
		Story.finish(ev, GameState)
		_play_story(ev.get("after_lines", []), func():
			if talk_only:
				_refresh_hud()
				_rebuild_pins()
				_drawer.refresh_dot()
			else:
				_enter(id))
	ok.pressed.connect(done)
	edit.text_submitted.connect(func(_t): done.call())
	layer.add_child(KeyboardLift.make(layer, edit))
	UiKit.fade_in(layer, UiKit.MOTION_BASE)


## 부탁 듣기 (Errands): 대사를 듣고 받는다. 수첩 이야기 목록에 들어간다
func _start_errand(who: String) -> void:
	var e := Errands.offer_for(GameState, who)
	if e.is_empty():
		return
	Sound.play_sfx("tap")
	if _dialogue == null:
		_dialogue = DialogueBox.new()
		add_child(_dialogue)
	for c in _dialogue.finished.get_connections():
		_dialogue.finished.disconnect(c.callable)
	ErrandPrompt.ask(self, _dialogue, e.id, func(took: bool):
		if took:
			_show_toast("부탁을 받았어요 · %s" % Errands.need_text(e.id))
		_rebuild_pins()
		if _drawer:
			_drawer.refresh_dot())


## 부탁 전하기: 물건을 건네고 돈과 친밀도를 받는다
func _finish_errand(who: String) -> void:
	var id := Errands.finishable_for(GameState, who)
	if id.is_empty():
		return
	var got := Errands.finish(GameState, id)
	if got <= 0:
		return
	Sound.play_sfx("coin")
	_refresh_hud()
	_play_story(Errands.done_lines(id, got), func():
		_rebuild_pins()
		if _drawer:
			_drawer.refresh_dot())


## 지도 위 대사창 (이야기 사건, 잡담). 끝나면 then을 부른다
func _play_story(lines: Array, then: Callable) -> void:
	if _dialogue == null:
		_dialogue = DialogueBox.new()
		add_child(_dialogue)
	for c in _dialogue.finished.get_connections():
		_dialogue.finished.disconnect(c.callable)
	if then.is_valid():
		_dialogue.finished.connect(then, CONNECT_ONE_SHOT)
	_dialogue.play(lines)


# ─── 토스트 ─────────────────────────────────────────

func _build_toast() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	holder.offset_top = GameHeader.BOTTOM + 84.0
	holder.offset_bottom = GameHeader.BOTTOM + 140.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_toast = UiKit.glass_panel(0, UiKit.RADIUS_PILL, true)
	var s: StyleBoxFlat = _toast.get_theme_stylebox("panel")
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 10
	s.content_margin_bottom = 11
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_toast)
	_toast_label = UiKit.text("", "label", UiKit.FOAM, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.custom_minimum_size.x = 560 # 긴 알림(상환, 상한 생선)은 두 줄로
	_toast.add_child(_toast_label)
	_toast.modulate.a = 0.0


## 쌓인 알림(상환, 상한 생선)을 앞 안내가 사라진 뒤 하나씩 띄운다
func _show_notices(delay: float) -> void:
	for t in GameState.pop_notices():
		await get_tree().create_timer(delay).timeout
		if not is_inside_tree():
			return
		_show_toast(t)
		delay = 4.8


func _show_toast(t: String) -> void:
	_toast_label.text = t
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, UiKit.MOTION_BASE)
	tw.tween_interval(3.8) # 2.2초는 읽기 전에 사라졌다
	tw.tween_property(_toast, "modulate:a", 0.0, UiKit.MOTION_SLOW)
	# 알림이 떠 있는 동안 이야기 요약은 뒤로 물러난다 (같은 자리에 겹친다)
	if _tracker:
		var tt := create_tween()
		tt.tween_property(_tracker, "modulate:a", 0.12, UiKit.MOTION_BASE)
		tt.tween_interval(3.8)
		tt.tween_property(_tracker, "modulate:a", 1.0, UiKit.MOTION_SLOW)


# ─── 선물, 앱, 메뉴 개발 (11-19) ────────────────────────

func _fill_extras(id: String, arrive: int) -> void:
	for c in _extras.get_children():
		c.queue_free()
	var who := Friends.who_at(id, arrive, GameState.flags)
	if not who.is_empty():
		_extras.add_child(_person_card(id, who))
	var app := AppWork.available_at(GameState, id)
	if not app.is_empty() and arrive + AppWork.WORK_MINUTES <= DayFlow.SLEEP_AT:
		var ab := UiKit.list_button("★", "앱 만들어 주기", "〈%s〉 %d/%d단계" % [AppWork.app(app).title, AppWork.stage(GameState, app) + 1, AppWork.app(app).stages.size()], UiKit.SUN)
		ab.pressed.connect(_extra_go.bind(id, "app", app))
		_extras.add_child(ab)
	if id == "shop" and GameState.tank_level > 0:
		var vb := UiKit.list_button("≋", "활어 수조", "%d/%d마리 살아 있어요" % [GameState.tank.size(), Tank.slots(GameState.tank_level)], UiKit.SKY)
		vb.pressed.connect(_extra_go.bind(id, "tank", ""))
		_extras.add_child(vb)
	if id == "home" and GameState.debt > 0 and GameState.has_flag("first_guest_done"):
		var eb := UiKit.list_button("₩", "대출 더 갚기 %s" % GameState.format_won(mini(Loan.EXTRA, GameState.debt)), "남은 대출 %s" % GameState.format_won(GameState.debt), UiKit.SEA)
		eb.disabled = Loan.extra_amount(GameState.money, GameState.debt) <= 0
		eb.pressed.connect(func():
			var n := GameState.pay_extra()
			if n > 0:
				Sound.play_sfx("coin")
				_refresh_hud()
				_show_toast("대출을 %s 더 갚았어요. 남은 대출 %s" % [GameState.format_won(n), GameState.format_won(GameState.debt)])
				_select("home"))
		_extras.add_child(eb)
	if id == "shop" and arrive + Menu.LAB_MINUTES <= DayFlow.SHOP_OPEN and GameState.has_flag("sera_joined"):
		var n := Menu.unknown(GameState.flags).filter(func(r): return Menu.can_research(GameState, r)).size()
		var lb := UiKit.list_button("+", "세라와 요리 연구", "지금 되는 요리 %d가지" % n if n > 0 else "새 요리를 같이 만들어 봐요", UiKit.CORAL)
		lb.pressed.connect(_extra_go.bind(id, "lab", ""))
		_extras.add_child(lb)
	if (id == "home" or id == GameState.current_location) and WaitTime.allowed(GameState, arrive):
		var wb := UiKit.action("시간 보내기", "mint", true)
		wb.pressed.connect(_extra_go.bind(id, "wait", ""))
		_extras.add_child(wb)


## 그곳에 있는 사람 카드: 얼굴, 이름, 친밀도(하트 하나와 막대), 부탁, 선물 단추
func _person_card(id: String, who: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.inset_box(UiKit.SPACE_MD, UiKit.RADIUS_MD))
	var h := UiKit.hbox(UiKit.SPACE_MD)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	h.add_child(UiKit.avatar(who, 64))
	var tv := UiKit.vbox(2)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tv)
	tv.add_child(UiKit.text(Friends.person(who).call, "title", UiKit.INK))
	var pts := Friends.points(GameState, who)
	var hearts := Friends.hearts(pts)
	tv.add_child(UiKit.heart_meter(hearts, float(pts % Friends.HEART) / Friends.HEART, Friends.MAX_HEARTS, 90.0))
	var bv := UiKit.vbox(6)
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(bv)
	if Errands.has_ready(GameState, who):
		var fb := UiKit.game_button("부탁 전하기", UiKit.SUN.darkened(0.25), Vector2(150, 50), 19)
		fb.pressed.connect(_extra_go.bind(id, "errand_done", who))
		bv.add_child(fb)
	elif Errands.has_offer(GameState, who):
		var qb := UiKit.game_button("? 말 걸기", UiKit.SUN.darkened(0.25), Vector2(150, 50), 19)
		qb.pressed.connect(_extra_go.bind(id, "errand", who))
		bv.add_child(qb)
	var can := Friends.can_give(GameState, who)
	var gb := UiKit.game_button("선물하기" if can else "오늘 선물함", UiKit.TEAL_BTN if can else UiKit.GRAY_DARK, Vector2(150, 50), 19)
	gb.disabled = not can or Friends.giftables(GameState).is_empty()
	gb.pressed.connect(_extra_go.bind(id, "gift", who))
	bv.add_child(gb)
	return card


func _extra_go(id: String, kind: String, data: String) -> void:
	if _walking:
		return
	_close_sheet()
	await _walk_to(id)
	if not is_inside_tree():
		return
	GameState.time_minutes += Locations.travel_minutes(GameState.current_location, id)
	GameState.current_location = id
	_refresh_hud()
	if kind.begins_with("errand") and data == Coop.WHO and not GameState.has_flag("coop_open"):
		_enter(id) # 닭장 부탁은 할머니 집에서 듣고 전한다
		return
	match kind:
		"gift":
			_open_gift(data)
		"app":
			GameState.flags["app_now"] = data
			UiKit.go_to(self, APP_SCENE)
		"lab":
			UiKit.go_to(self, LAB_SCENE)
		"tank":
			_open_tank()
		"wait":
			_open_wait()
		"errand":
			_start_errand(data)
		"errand_done":
			_finish_errand(data)


# ─── 시간 보내기 (11-25) ────────────────────────────

func _open_wait() -> void:
	if _wait_sheet:
		_wait_sheet.queue_free()
	_wait_sheet = Control.new()
	_wait_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_wait_sheet)
	var dim := UiKit.scrim(0.45)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_wait_sheet.hide())
	_wait_sheet.add_child(dim)
	var panel := UiKit.paper_panel(UiKit.SPACE_LG, UiKit.RADIUS_LG)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 16
	panel.offset_right = -16
	panel.offset_bottom = -20
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_wait_sheet.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	v.add_child(UiKit.text("언제까지 쉴까요?", "h2", UiKit.INK))
	for o in WaitTime.options(GameState, GameState.time_minutes):
		var b := UiKit.action("%s  %s" % [Bus.clock(o.at), GameState.line(o.text)], "secondary" if o.text == WaitTime.REST else "sun", true)
		b.pressed.connect(_wait_until.bind(int(o.at)))
		v.add_child(b)
	var close := UiKit.action("닫기", "secondary", true)
	close.pressed.connect(func(): _wait_sheet.hide())
	v.add_child(close)
	UiKit.fade_in(_wait_sheet, UiKit.MOTION_BASE)


func _wait_until(at: int) -> void:
	_wait_sheet.hide()
	GameState.time_minutes = maxi(GameState.time_minutes, at)
	Sound.play_sfx("page", 0.05, -4.0)
	_refresh_hud()
	_rebuild_walkers()
	_rebuild_pins()
	_drawer.refresh_dot()
	_show_toast("푹 쉬었어요. 지금은 %s" % Bus.clock(GameState.time_minutes))
	_autosave()


# ─── 활어 수조 (11-24) ─────────────────────────────

func _build_tank_sheet() -> void:
	_tank_sheet = Control.new()
	_tank_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_tank_sheet)
	var dim := UiKit.scrim(0.45)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_tank_sheet.hide())
	_tank_sheet.add_child(dim)
	var panel := UiKit.paper_panel(UiKit.SPACE_LG, UiKit.RADIUS_LG)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 16
	panel.offset_right = -16
	panel.offset_bottom = -20
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tank_sheet.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	_tank_title = UiKit.text("", "h2", UiKit.INK)
	v.add_child(_tank_title)
	v.add_child(UiKit.paragraph("수조엔 활어만 들어가요. 오늘 잡은 고기를 넣으면 상하지 않고 늘 활어예요", "caption", UiKit.INK_SOFT))
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.custom_minimum_size = Vector2(0, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 8
	v.add_child(scroll)
	_tank_list = UiKit.vbox(UiKit.SPACE_SM)
	_tank_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_tank_list)
	_tank_sheet.hide()


func _open_tank() -> void:
	if _tank_sheet == null:
		_build_tank_sheet()
	_fill_tank()
	_tank_sheet.show()
	UiKit.fade_in(_tank_sheet, UiKit.MOTION_BASE)


func _fill_tank() -> void:
	for c in _tank_list.get_children():
		c.queue_free()
	var info := Tank.level_info(GameState.tank_level)
	_tank_title.text = "%s  %d/%d" % [info.get("name", "수조"), GameState.tank.size(), Tank.slots(GameState.tank_level)]
	_tank_list.add_child(UiKit.text("수조 (활어)", "label", UiKit.SEA))
	if GameState.tank.is_empty():
		_tank_list.add_child(UiKit.text("비어 있어요", "caption", UiKit.INK_SOFT))
	for e in GameState.tank:
		var b := UiKit.game_button("꺼내기", UiKit.TEAL_BTN, Vector2(120, 50))
		b.disabled = GameState.icebox_free() <= 0
		b.pressed.connect(func():
			GameState.tank_take(e)
			Sound.play_sfx("tap")
			_fill_tank())
		var row := FishLine.make(e, GameState.day, "값 " + GameState.format_won(FishDB.value_of(e.id, e.size)), "", b)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		_tank_list.add_child(row)
	_tank_list.add_child(UiKit.text("아이스박스  %d/%d" % [GameState.inventory.size(), GameState.icebox_size], "label", UiKit.INK_SOFT))
	if GameState.inventory.is_empty():
		_tank_list.add_child(UiKit.text("비어 있어요", "caption", UiKit.INK_SOFT))
	for e in GameState.inventory:
		var live := Freshness.can_tank(e, GameState.day)
		var b := UiKit.game_button("수조에" if live else "활어만", UiKit.CORAL, Vector2(120, 50))
		b.disabled = GameState.tank_free() <= 0 or not live
		b.pressed.connect(func():
			GameState.tank_put(e)
			Sound.play_sfx("slip", 0.05, -6.0)
			_fill_tank())
		var row := FishLine.make(e, GameState.day, "값 " + GameState.format_won(FishDB.value_of(e.id, e.size)), "", b)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		_tank_list.add_child(row)


func _build_gift_sheet() -> void:
	_gift_sheet = Control.new()
	_gift_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_gift_sheet)
	var dim := UiKit.scrim(0.45)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_gift_sheet.hide())
	_gift_sheet.add_child(dim)
	var panel := UiKit.paper_panel(UiKit.SPACE_LG, UiKit.RADIUS_LG)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 16
	panel.offset_right = -16
	panel.offset_bottom = -20
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_gift_sheet.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	_gift_title = UiKit.text("", "h2", UiKit.INK)
	v.add_child(_gift_title)
	v.add_child(UiKit.paragraph("하루에 한 번 줄 수 있어요. 좋아하는 걸 주면 더 친해져요", "caption", UiKit.INK_SOFT))
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.custom_minimum_size = Vector2(0, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_gift_list = UiKit.vbox(UiKit.SPACE_SM)
	_gift_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_gift_list)
	_gift_sheet.hide()


func _open_gift(who: String) -> void:
	if _gift_sheet == null:
		_build_gift_sheet()
	_gift_who = who
	_gift_title.text = "%s 선물  %s" % [Friends.to(who), Friends.heart_text(Friends.hearts(Friends.points(GameState, who)))]
	for c in _gift_list.get_children():
		c.queue_free()
	for g in Friends.giftables(GameState):
		var b := UiKit.action("%s  ·  %d" % [g.name, g.count], "secondary")
		b.custom_minimum_size = Vector2(0, 68)
		b.pressed.connect(_give.bind(g))
		_gift_list.add_child(b)
	_gift_sheet.show()
	UiKit.fade_in(_gift_sheet, UiKit.MOTION_BASE)


func _give(g: Dictionary) -> void:
	var who := _gift_who
	var r := Friends.give(GameState, who, g)
	_gift_sheet.hide()
	if r.is_empty():
		return
	Sound.play_sfx("coin" if r.taste != "base" else "tap")
	var lines := [{"speaker": "", "text": "%s에게 %s 건넸다." % [Friends.person(who).call, Josa.attach(g.name, "을/를")]}]
	lines.append({"speaker": who, "face": "smile" if r.taste != "base" else "", "text": Friends.react(r.taste)})
	if int(r.hearts) > int(r.hearts_before):
		lines.append({"speaker": who, "face": "smile", "text": r.line})
		lines.append({"speaker": "", "text": "%s 더 친해졌어요. %s" % [Josa.attach(Friends.person(who).call, "과/와"), Friends.heart_text(int(r.hearts))]})
	if not str(r.learned).is_empty():
		var rc := Menu.recipe(r.learned)
		lines.append({"speaker": who, "text": rc.tip})
		lines.append({"speaker": "", "text": "%s 요리법을 배웠어요. 오늘 저녁부터 메뉴판에서 고를 수 있어요." % rc.name})
		GameState.note("%s %s 요리법을 알려 줬다." % [Josa.attach(Friends.person(who).call, "이/가"), rc.name], 3)
	_play_story(lines, func():
		_refresh_hud()
		_drawer.refresh_dot())
