extends Control
## 우리 텃밭 (세로). 경자상회에서 산 씨앗을 뿌리고, 날마다 물을 주고, 비료를 주고, 다 자라면 거둔다 (11-29 사용자).
## 규칙은 CropDB, 설계는 docs/텃밭_설계.md
## 그림: 위쪽은 마을 지도(map_village)에서 텃밭 자리만 크게 보여 준다. 텃밭 전용 그림 bg_garden이 오면 그것을 쓴다.
##       작물 그림 crop_<id> (사용자에게 받음). 오기 전에는 ArtSlot 빈 자리로 둔다.
##
## 구성: 맨 위 공통 헤더 / 텃밭 그림과 제목 / 아래 종이 시트(이랑 네 줄, 거둔 채소) / 씨앗 고르기 창

const MAP_SCENE := "res://scenes/map/map.tscn"
## 지도 그림에서 텃밭이 있는 자리 (1536x1024 기준 픽셀)
const MAP_REGION := Rect2(610, 712, 330, 196) # 세로 지도 (12-02)
const ART_H := 330.0

var _header: GameHeader
var _art: Control # 지도에서 자른 텃밭 그림 (전용 그림이 오면 null)
var _art_map: TextureRect
var _art_rows: Control
var _rows: VBoxContainer
var _produce: Label
var _bag: Label # 가진 씨앗과 비료
var _hint: Label
var _picker: Control
var _picker_panel: PanelContainer
var _picker_list: VBoxContainer
var _picker_title: Label
var _pick_index := -1
var _pick_mode := "seed" # 고르기 창: seed 씨앗, fert 비료


func _ready() -> void:
	var base := ColorRect.new()
	base.color = UiKit.INK
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	_build_art()
	_build_top_bar()
	_build_sheet()
	_build_picker()
	_refresh()
	Sound.play_bgm("market")
	UiKit.fade_in(self)
	GuideCard.show_once.call_deferred(self, "garden") # 처음 오면 한 번 안내 (11-26)


## 위쪽 텃밭 그림. 전용 그림이 없으면 지도에서 텃밭 자리를 잘라 보여 주고, 심은 작물 조각을 이랑마다 덮는다
func _build_art() -> void:
	if ArtSlot.has_art("bg_garden"):
		var r := TextureRect.new()
		r.texture = load(ArtSlot.art_path("bg_garden"))
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		r.offset_bottom = GameHeader.BOTTOM + ART_H
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		return
	# 지도에서 텃밭 자리를 잘라 화면 폭에 꽉 채운다. 이랑 조각은 같은 비율로 그 위에 얹는다
	_art = Control.new()
	_art.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_art.offset_bottom = GameHeader.BOTTOM + ART_H
	_art.clip_contents = true
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	if not ArtSlot.has_art("map_village"):
		return
	_art_map = TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = load(ArtSlot.art_path("map_village"))
	at.region = MAP_REGION
	_art_map.texture = at
	_art_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_map.stretch_mode = TextureRect.STRETCH_SCALE
	_art_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(_art_map)
	_art_rows = Control.new()
	_art_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(_art_rows)
	_art.resized.connect(_layout_art)
	_layout_art.call_deferred()


## 잘라 온 지도를 비율을 지켜 꽉 채우고, 이랑 조각 자리를 같은 배율로 맞춘다
func _layout_art() -> void:
	if not _art_map:
		return
	var k := maxf(_art.size.x / MAP_REGION.size.x, _art.size.y / MAP_REGION.size.y)
	var ds := MAP_REGION.size * k
	var off := (_art.size - ds) / 2.0
	_art_map.position = off
	_art_map.size = ds
	_art_rows.position = off + (CropDB.PLOT_RECT.position - MAP_REGION.position) * k
	_art_rows.size = CropDB.PLOT_RECT.size * k


## 이랑마다 심은 작물과 자란 정도에 맞는 조각을 뒤 이랑부터 덮는다
func _refresh_art() -> void:
	if not _art_rows:
		return
	for c in _art_rows.get_children():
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
		_art_rows.add_child(r)


func _build_top_bar() -> void:
	_header = GameHeader.new()
	add_child(_header)
	var row := UiKit.hbox(UiKit.SPACE_MD)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 22
	row.offset_right = -20
	row.offset_top = GameHeader.BOTTOM + 12.0
	add_child(row)
	var title := UiKit.text("우리 텃밭", "h2", UiKit.FOAM)
	UiKit.outlined(title, 10)
	row.add_child(title)
	row.add_child(UiKit.spacer())
	var out := UiKit.game_button("나가기", UiKit.GRAY_DARK)
	out.pressed.connect(func(): UiKit.go_to(self, MAP_SCENE))
	row.add_child(out)


## 아래 종이 시트: 이랑 네 줄과 거둔 채소
func _build_sheet() -> void:
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UiKit.paper_box(22, UiKit.RADIUS_LG, 3))
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 12
	sheet.offset_right = -12
	sheet.offset_top = GameHeader.BOTTOM + ART_H - 40.0
	sheet.offset_bottom = -16
	add_child(sheet)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	sheet.add_child(v)
	_hint = UiKit.paragraph("", "body", UiKit.INK_SOFT)
	v.add_child(_hint)
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_rows = UiKit.vbox(UiKit.SPACE_MD)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	v.add_child(UiKit.divider())
	v.add_child(UiKit.text("거둔 채소", "label", UiKit.INK))
	_produce = UiKit.paragraph("", "body", UiKit.INK_SOFT)
	v.add_child(_produce)
	v.add_child(UiKit.text("가진 씨앗과 비료", "label", UiKit.INK))
	_bag = UiKit.paragraph("", "body", UiKit.INK_SOFT)
	v.add_child(_bag)
	UiKit.rise_in(sheet, 0.1, 30.0)


func _refresh() -> void:
	_header.refresh()
	_refresh_art()
	for c in _rows.get_children():
		c.queue_free()
	var ready := 0
	var empty := 0
	for i in CropDB.SLOTS:
		var st := CropDB.stage(GameState.garden[i], GameState.day)
		ready += int(st == CropDB.READY)
		empty += int(st == CropDB.EMPTY)
		_rows.add_child(_row_card(i))
	var thirsty := CropDB.thirsty(GameState.garden, GameState.day)
	if ready > 0:
		_hint.text = "다 자란 이랑이 %d줄 있어요. 거둬 볼까요?" % ready
	elif thirsty > 0:
		_hint.text = "오늘 물을 줄 이랑이 %d줄 있어요. 물을 준 날만 자라요." % thirsty
	elif empty == CropDB.SLOTS:
		_hint.text = "이랑이 네 줄이라 한 번에 네 가지를 기를 수 있어요."
	elif empty > 0:
		_hint.text = "빈 이랑이 %d줄 남았어요." % empty
	else:
		_hint.text = "네 줄 모두 잘 자라고 있어요."
	var parts: Array = []
	for id in CropDB.CROPS:
		var n := int(GameState.produce.get(id, 0))
		if n > 0:
			parts.append("%s %d" % [CropDB.crop(id).name, n])
	_produce.text = "  ·  ".join(parts) if not parts.is_empty() else "아직 거둔 채소가 없어요."
	var bag: Array = []
	for id in GameState.seeds:
		bag.append("%s 씨앗 %d" % [CropDB.crop(id).name, int(GameState.seeds[id])])
	for id in GameState.ferts:
		bag.append("%s %d" % [CropDB.fert(id).name, int(GameState.ferts[id])])
	_bag.text = "  ·  ".join(bag) if not bag.is_empty() else "씨앗과 비료는 경자상회에서 사요."


## 그림 자리가 든 흰 칸
func _thumb(crop_id: String) -> PanelContainer:
	var thumb := PanelContainer.new()
	thumb.add_theme_stylebox_override("panel", UiKit.box(UiKit.PAPER_LINE if crop_id.is_empty() else Color.WHITE, UiKit.RADIUS_MD, Color.TRANSPARENT, 0, 6))
	thumb.custom_minimum_size = Vector2(84, 84)
	if crop_id.is_empty():
		var plus := UiKit.text("+", "h1", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		thumb.add_child(plus)
	else:
		thumb.add_child(ArtSlot.make("crop_" + crop_id, CropDB.crop(crop_id).name, Vector2(72, 72)))
	return thumb


## 이랑 한 줄: 작물 그림 자리, 이름과 상태, 할 일 버튼
func _row_card(index: int) -> PanelContainer:
	var slot: Dictionary = GameState.garden[index]
	var st := CropDB.stage(slot, GameState.day)
	var card := PanelContainer.new()
	var s := UiKit.inset_box(UiKit.SPACE_LG, UiKit.RADIUS_LG)
	if st == CropDB.READY:
		s.border_color = UiKit.LEAF
		s.set_border_width_all(3)
	card.add_theme_stylebox_override("panel", s)
	var h := UiKit.hbox(UiKit.SPACE_LG)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	h.add_child(_thumb("" if st == CropDB.EMPTY else str(slot.crop)))

	var info := UiKit.vbox(UiKit.SPACE_XS)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	info.add_child(UiKit.text("%d번 이랑" % (index + 1), "caption", UiKit.INK_SOFT))

	if st == CropDB.EMPTY:
		info.add_child(UiKit.text("빈 이랑", "title", UiKit.INK_SOFT))
		var plant := UiKit.action("씨 뿌리기", "mint", true)
		plant.custom_minimum_size.x = 128
		plant.pressed.connect(_open_picker.bind(index, "seed"))
		h.add_child(plant)
		return card

	var c := CropDB.crop(slot.crop)
	var fert_id := str(slot.get("fert", ""))
	info.add_child(UiKit.text(c.name + (" · " + CropDB.fert(fert_id).name if not fert_id.is_empty() else ""), "title", UiKit.INK))
	if st == CropDB.GROWING:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		bar.max_value = 1.0
		bar.value = maxf(CropDB.growth(slot, GameState.day), 0.06)
		bar.add_theme_stylebox_override("background", UiKit.box(UiKit.PAPER_LINE, UiKit.RADIUS_PILL, Color.TRANSPARENT, 0, 0))
		bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.LEAF, UiKit.RADIUS_PILL, Color.TRANSPARENT, 0, 0))
		info.add_child(bar)
		var wet := CropDB.watered(slot, GameState.day)
		info.add_child(UiKit.text("물 줄 날 %d일 남음 · %s" % [CropDB.days_left(slot, GameState.day), "오늘 물 줬어요" if wet else "오늘 물이 필요해요"], "caption", UiKit.INK_SOFT if wet else UiKit.CORAL_DEEP))
		var bv := UiKit.vbox(6)
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(bv)
		var water := UiKit.action("물 줬어요" if wet else "물 주기", "secondary" if wet else "primary", true)
		water.custom_minimum_size.x = 128
		water.disabled = wet
		water.pressed.connect(_water.bind(index))
		bv.add_child(water)
		if fert_id.is_empty():
			var fb := UiKit.action("비료 주기", "mint", true)
			fb.custom_minimum_size.x = 128
			fb.pressed.connect(_open_picker.bind(index, "fert"))
			bv.add_child(fb)
	else:
		var dog := PetDB.harvest_bonus(GameState)
		var more := " (백구 덕분에 +%d)" % dog if dog > 0 else ""
		info.add_child(UiKit.text("다 자랐어요. %d개 거둘 수 있어요%s" % [CropDB.amount(slot) + dog, more], "caption", UiKit.INK_SOFT))
		var pick := UiKit.action("거두기", "primary", true)
		pick.custom_minimum_size.x = 128
		pick.pressed.connect(_harvest.bind(index))
		h.add_child(pick)
	return card


func _water(index: int) -> void:
	var err := GameState.water_crop(index)
	if not err.is_empty():
		Sound.play_sfx("bad", 0.0, -6.0)
		_hint.text = err
		return
	Sound.play_sfx("plop", 0.1, -4.0)
	_refresh()
	_hint.text = "%d번 이랑에 물을 줬어요. 밤새 쑥 자랄 거예요." % (index + 1)


func _harvest(index: int) -> void:
	var id := GameState.harvest_crop(index)
	if id.is_empty():
		return
	Sound.play_sfx("good")
	_refresh()
	_hint.text = "%s를 거뒀어요." % CropDB.crop(id).name


# ─── 씨앗 고르기 ────────────────────────────────────

func _build_picker() -> void:
	_picker = Control.new()
	_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_picker)
	var dim := UiKit.scrim()
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_close_picker())
	_picker.add_child(dim)
	_picker_panel = PanelContainer.new()
	_picker_panel.add_theme_stylebox_override("panel", UiKit.paper_box(22, UiKit.RADIUS_LG, 3))
	_picker_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picker_panel.offset_left = 12
	_picker_panel.offset_right = -12
	_picker_panel.offset_top = GameHeader.BOTTOM + 90.0
	_picker_panel.offset_bottom = -16
	_picker.add_child(_picker_panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	_picker_panel.add_child(v)
	var head := UiKit.hbox(UiKit.SPACE_MD)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	_picker_title = UiKit.text("", "h2", UiKit.INK)
	head.add_child(_picker_title)
	head.add_child(UiKit.spacer())
	var close := UiKit.action("닫기", "secondary", true)
	close.custom_minimum_size.x = 96
	close.pressed.connect(_close_picker)
	head.add_child(close)
	v.add_child(head)
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_picker_list = UiKit.vbox(UiKit.SPACE_MD)
	_picker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_picker_list)
	_picker.hide()


func _open_picker(index: int, mode := "seed") -> void:
	_pick_index = index
	_pick_mode = mode
	Sound.play_sfx("tap", 0.05, -6.0)
	_picker_title.text = ("%d번 이랑 씨앗" if mode == "seed" else "%d번 이랑 비료") % (index + 1)
	for c in _picker_list.get_children():
		c.queue_free()
	var bag: Dictionary = GameState.seeds if mode == "seed" else GameState.ferts
	if bag.is_empty():
		_picker_list.add_child(UiKit.callout("가진 %s 없어요. 경자상회 텃밭 탭에서 사 와요." % ("씨앗이" if mode == "seed" else "비료가"), "info", "?"))
	elif mode == "seed":
		for id in CropDB.CROPS:
			if int(bag.get(id, 0)) > 0:
				_picker_list.add_child(_seed_card(id))
	else:
		_picker_list.add_child(UiKit.callout("비료는 이랑 하나에 한 포만 줄 수 있어요.", "info", "!"))
		for id in CropDB.FERT_ORDER:
			if int(bag.get(id, 0)) > 0:
				_picker_list.add_child(_fert_card(id))
	_picker.show()
	UiKit.rise_in(_picker_panel, 0.0, 40.0)


func _close_picker() -> void:
	_picker.hide()
	_pick_index = -1


func _seed_card(id: String) -> PanelContainer:
	var c := CropDB.crop(id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.inset_box(UiKit.SPACE_LG, UiKit.RADIUS_LG))
	var h := UiKit.hbox(UiKit.SPACE_LG)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	h.add_child(_thumb(id))
	var info := UiKit.vbox(UiKit.SPACE_XS)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiKit.text(c.name, "title", UiKit.INK))
	info.add_child(UiKit.paragraph(c.desc, "caption", UiKit.INK_SOFT))
	var stat_row := UiKit.hbox(UiKit.SPACE_XS)
	stat_row.add_child(UiKit.badge("물 %d일" % c.days, Color(UiKit.SEA, 0.18), UiKit.INK))
	stat_row.add_child(UiKit.badge("%d개 수확" % c.amount, Color(UiKit.SEA, 0.18), UiKit.INK))
	info.add_child(stat_row)
	h.add_child(info)
	var buy := UiKit.action("뿌리기 (%d)" % int(GameState.seeds.get(id, 0)), "primary", true)
	buy.custom_minimum_size.x = 140
	buy.pressed.connect(_plant.bind(id))
	h.add_child(buy)
	return card


func _fert_card(id: String) -> PanelContainer:
	var f := CropDB.fert(id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.inset_box(UiKit.SPACE_LG, UiKit.RADIUS_LG))
	var h := UiKit.hbox(UiKit.SPACE_LG)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	var ic := UiKit.icon_rect("fert_" + id, 72)
	if ic:
		h.add_child(ic)
	var info := UiKit.vbox(UiKit.SPACE_XS)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiKit.text(f.name, "title", UiKit.INK))
	info.add_child(UiKit.paragraph(f.desc, "caption", UiKit.INK_SOFT))
	h.add_child(info)
	var use := UiKit.action("주기 (%d)" % int(GameState.ferts.get(id, 0)), "primary", true)
	use.custom_minimum_size.x = 140
	use.pressed.connect(_fertilize.bind(id))
	h.add_child(use)
	return card


func _fertilize(id: String) -> void:
	var index := _pick_index
	var err := GameState.fertilize(index, id)
	_close_picker()
	if not err.is_empty():
		Sound.play_sfx("bad", 0.0, -6.0)
		_hint.text = err
		return
	Sound.play_sfx("sold")
	_refresh()
	_hint.text = "%d번 이랑에 %s를 줬어요. %s." % [index + 1, CropDB.fert(id).name, CropDB.fert(id).desc]


func _plant(id: String) -> void:
	var index := _pick_index
	var err := GameState.plant_crop(index, id)
	_close_picker()
	if not err.is_empty():
		Sound.play_sfx("bad", 0.0, -6.0)
		_hint.text = err
		return
	Sound.play_sfx("sold")
	_refresh()
	var c := CropDB.crop(id)
	_hint.text = "%d번 이랑에 %s 씨앗을 뿌렸어요. 날마다 물을 주면 %d일 뒤에 거둬요." % [index + 1, c.name, c.days]
