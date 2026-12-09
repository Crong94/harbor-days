class_name GameMenu
extends CanvasLayer
## 헤더의 메뉴 버튼으로 여는 아래 시트. 탭 여섯 개: 가방, 도감, 장비, 펫, 일지, 설정.
## CanvasLayer라서 어느 장면에서 열어도 맨 위에 뜬다. GameHeader가 만든다.
##
## 가방: 아이스박스(GameState.inventory)를 어종별로 묶어 마리 수, 최대 크기, 값
## 도감: FishDB 어종. 잡은 건 그림과 최대 기록, 못 잡은 건 어두운 그림자와 "???". 잡은 카드를 누르면 자세히 (사는 곳, 시간, 날씨, 미끼, 버릇)
## 펫: 네 마리 (PetDB). 데려온 펫은 이름, 하는 일, 정 단계, 하루 한 번 쓰다듬기. 못 만난 펫은 그림자와 단서 한 줄
## 일지: 하루가 끝날 때마다 쌓이는 장부 한 장 (Journal). 최근 것부터
## 장비: 가진 낚싯대, 릴, 미끼 중 고르기 (바꾸면 gear_changed)
## 설정: 배경음악, 효과음, 진동, 화면 흔들림 켜고 끄기, 타이틀로

signal closed
signal gear_changed

const TITLE_SCENE := "res://scenes/title/title.tscn"
const TABS := [["bag", "가방"], ["dex", "도감"], ["gear", "장비"], ["pet", "펫"], ["log", "일지"], ["settings", "설정"]]
const SHEET_H := 940.0 # 가장 클 때 높이. 내용이 적으면 줄어든다
const SHEET_MIN := 520.0
const CHROME := 200.0 # 시트 안 목록 말고 나머지(여백, 제목 줄, 탭) 높이

var _root: Control
var _sheet: PanelContainer
var _list: VBoxContainer
var _tab_buttons := {}
var _tab := "bag"
var _title_armed := false
var _scroll: ScrollContainer
var _height := SHEET_H
var _dex_pick := "" # 도감에서 자세히 보는 어종


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := UiKit.scrim(0.45)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			close())
	_root.add_child(dim)

	_sheet = UiKit.note_paper(22, 22)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_sheet.offset_left = 10
	_sheet.offset_right = -10
	_sheet.offset_top = -SHEET_H
	_sheet.offset_bottom = -12
	_root.add_child(_sheet)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	_sheet.add_child(v)
	var head := UiKit.hbox(UiKit.SPACE_SM)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(head)
	head.add_child(UiKit.text(GameState.line("{player}의 수첩"), "h2", UiKit.NOTE_INK))
	head.add_child(UiKit.spacer())
	var close_btn := UiKit.game_button("닫기", UiKit.GRAY_DARK)
	close_btn.pressed.connect(close)
	head.add_child(close_btn)
	v.add_child(_make_tabs())
	_scroll = ScrollContainer.new()
	DragScroll.attach(_scroll)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_list = UiKit.vbox(UiKit.SPACE_SM)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_root.hide()


func open(tab := "") -> void:
	if not tab.is_empty():
		_tab = tab
	_title_armed = false
	_refresh()
	_root.show()
	# 아래에서 쓱 올라온다
	_sheet.offset_top = -_height + 60.0
	_sheet.offset_bottom = 48.0
	_sheet.modulate.a = 0.0
	var tw := _sheet.create_tween().set_parallel()
	tw.tween_property(_sheet, "offset_top", -_height, UiKit.MOTION_BASE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sheet, "offset_bottom", -12.0, UiKit.MOTION_BASE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sheet, "modulate:a", 1.0, UiKit.MOTION_FAST)


func close() -> void:
	if not _root.visible:
		return
	_root.hide()
	closed.emit()


func is_open() -> bool:
	return _root.visible


## 탭 (알약 모양 분할 버튼)
func _make_tabs() -> PanelContainer:
	var track := UiKit.tab_track()
	var h := UiKit.hbox(UiKit.SPACE_XS)
	track.add_child(h)
	for t in TABS:
		var b := UiKit.tab_button(t[1])
		var id: String = t[0]
		b.pressed.connect(func():
			_tab = id
			_title_armed = false
			_dex_pick = ""
			Sound.play_sfx("tap", 0.05, -8.0)
			_refresh())
		_tab_buttons[id] = b
		h.add_child(b)
	return track


func _refresh() -> void:
	for k in _tab_buttons:
		_tab_buttons[k].set_pressed_no_signal(k == _tab)
	for c in _list.get_children():
		c.queue_free()
	match _tab:
		"bag":
			_build_bag()
		"dex":
			_build_dex()
		"gear":
			_build_gear()
		"pet":
			_build_pets()
		"log":
			_build_log()
		_:
			_build_settings()
	_fit_height()


## 시트 높이를 목록 길이에 맞춘다 (빈 칸이 크게 남지 않게). 지운 줄은 아직 남아 있을 수 있어 새로 넣은 줄만 센다
func _fit_height() -> void:
	var h := 0.0
	var n := 0
	for c in _list.get_children():
		if c.is_queued_for_deletion():
			continue
		h += (c as Control).get_combined_minimum_size().y
		n += 1
	h += maxf(n - 1, 0) * UiKit.SPACE_SM
	_height = clampf(h + CHROME, SHEET_MIN, SHEET_H)
	if _root.visible:
		_sheet.create_tween().tween_property(_sheet, "offset_top", -_height, UiKit.MOTION_FAST).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ─── 가방 ───────────────────────────────────────────

func _build_bag() -> void:
	var total := 0
	for e in GameState.inventory:
		total += FishDB.value_of(e.id, e.size)
	# 위: 아이스박스 칸 (여울 쿨러 6/15 판)
	var box := UiKit.status_tag("아이스박스 %d/%d" % [GameState.inventory.size(), GameState.icebox_size], UiKit.TEAL_BTN, Color.WHITE, Vector2(0, 50))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(box)
	var tip := UiKit.text("잡은 다음 날 저녁까지 팔아요. 그 밤을 넘기면 상해요", "body", UiKit.NOTE_INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	tip.add_theme_font_size_override("font_size", 16)
	_list.add_child(tip)
	if GameState.inventory.is_empty():
		_list.add_child(_empty_note("아이스박스가 비어 있어요. 방파제에서 낚아 와요"))
		_build_goods()
		return
	# 오늘 밤 상하는 것 먼저, 그다음 비싼 순서
	var spoiling := GameState.spoiling_tonight()
	var items := GameState.inventory.duplicate()
	items.sort_custom(func(a, b):
		if spoiling.has(a) != spoiling.has(b):
			return spoiling.has(a)
		return FishDB.value_of(a.id, a.size) > FishDB.value_of(b.id, b.size))
	for e in items:
		_list.add_child(FishLine.make(e, GameState.day, GameState.format_won(FishDB.value_of(e.id, e.size))))
	var sum := UiKit.text("모두 %s어치" % GameState.format_won(total), "title", UiKit.NOTE_INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	_list.add_child(sum)
	_build_goods()


## 가방 아래: 요리 재료(채소, 갯벌 것)와 선물
func _build_goods() -> void:
	var rows := []
	for id in GameState.produce:
		if int(GameState.produce[id]) > 0:
			rows.append([Pantry.art_of(id), Pantry.name_of(id), int(GameState.produce[id])])
	for id in GameState.seafood:
		if int(GameState.seafood[id]) > 0:
			rows.append(["flat/" + id, Flat.name_of(id), int(GameState.seafood[id])])
	for id in GameState.goods:
		if int(GameState.goods[id]) > 0 and Store.GOODS.has(id):
			rows.append(["goods/" + id, Store.GOODS[id].name, int(GameState.goods[id])])
	if rows.is_empty():
		return
	_list.add_child(UiKit.text("요리 재료와 선물", "title", UiKit.NOTE_INK_SOFT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	for r in rows:
		var h := UiKit.hbox(UiKit.SPACE_MD)
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		h.custom_minimum_size = Vector2(0, 56)
		var ic := UiKit.icon_rect(r[0], 48)
		if ic:
			h.add_child(ic)
		var l := UiKit.text("%s  %d" % [r[1], r[2]], "label", UiKit.NOTE_INK)
		l.add_theme_font_size_override("font_size", 21)
		h.add_child(l)
		grid.add_child(h)


# ─── 도감 ───────────────────────────────────────────

func _build_dex() -> void:
	if not _dex_pick.is_empty():
		_build_dex_detail(_dex_pick)
		return
	var found := 0
	for id in FishDB.FISH:
		if GameState.dex.get(id, 0.0) > 0.0:
			found += 1
	var head := UiKit.text("물빛 바다  ·  발견 %d / %d  ·  잡은 고기를 누르면 자세히" % [found, FishDB.FISH.size()], "body", UiKit.NOTE_INK_SOFT)
	head.add_theme_font_size_override("font_size", 16)
	_list.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiKit.SPACE_SM)
	grid.add_theme_constant_override("v_separation", UiKit.SPACE_SM)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(grid)
	for id in FishDB.FISH:
		var f := FishDB.get_fish(id)
		var best: float = GameState.dex.get(id, 0.0)
		var caught := best > 0.0
		var card := Button.new()
		card.flat = true
		card.focus_mode = Control.FOCUS_NONE
		card.disabled = not caught
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if caught else Control.CURSOR_ARROW
		var face := UiKit.box(Color(UiKit.NOTE_DARK, 0.3), 16, Color(UiKit.NOTE_DARK, 0.7), 1, 10)
		var down := UiKit.box(Color(UiKit.NOTE_DARK, 0.6), 16, Color(UiKit.NOTE_DARK, 0.7), 1, 10)
		for st in ["normal", "hover", "disabled", "focus"]:
			card.add_theme_stylebox_override(st, face)
		card.add_theme_stylebox_override("pressed", down)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.y = 136
		var v := UiKit.vbox(2)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_top = 8
		v.offset_bottom = -8
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(v)
		var art := UiKit.icon_rect("fish_" + id, 66)
		if art:
			art.custom_minimum_size = Vector2(0, 66)
			if not caught:
				art.modulate = UiKit.SILHOUETTE # 못 잡은 물고기는 그림자만
			v.add_child(art)
		var name_row := UiKit.hbox(6, BoxContainer.ALIGNMENT_CENTER)
		name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_row.add_child(UiKit.text(f.name if caught else "???", "title", UiKit.NOTE_INK if caught else UiKit.NOTE_INK_SOFT))
		if caught and FishDB.rarity(id) != FishDB.RARITY.common:
			name_row.add_child(_rarity_text(id))
		v.add_child(name_row)
		var sub := UiKit.text("최대 %.1fcm" % best if caught else "아직 못 잡았어요", "body", UiKit.NOTE_INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		sub.add_theme_font_size_override("font_size", 15)
		v.add_child(sub)
		var pick: String = id
		card.pressed.connect(func():
			Sound.play_sfx("page", 0.05, -6.0)
			_dex_pick = pick
			_refresh())
		grid.add_child(card)


## 희귀도: 알약 대신 희귀도 색 글자
func _rarity_text(id: String) -> Label:
	var rar := FishDB.rarity(id)
	var c: Color = rar.color
	var l := UiKit.text(rar.name, "label", c.darkened(0.25))
	l.add_theme_font_size_override("font_size", 21)
	return l


## 도감 자세히 (11-26 다시 짬. 사용자: 글만 많다). 글줄 표 대신
## 머리(그림, 이름, 기록 칩) / 한 줄 설명 / 요령 타일 네 칸 / 제철 12달 띠 / 손맛(힘 막대, 입질, 버릇 안내 상자)
func _build_dex_detail(id: String) -> void:
	var f := FishDB.get_fish(id)
	var back := UiKit.game_button("‹ 도감", UiKit.GRAY_DARK)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func():
		_dex_pick = ""
		_refresh())
	_list.add_child(back)
	# 머리
	var hero := PanelContainer.new()
	hero.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NOTE_DARK, 0.3), 20, Color.TRANSPARENT, 0, 16))
	var hv := UiKit.vbox(6)
	hero.add_child(hv)
	var art := UiKit.icon_rect("fish_" + id, 120)
	if art:
		art.custom_minimum_size = Vector2(0, 120)
		hv.add_child(art)
	var nr := UiKit.hbox(10, BoxContainer.ALIGNMENT_CENTER)
	nr.add_child(UiKit.text(f.name, "h1", UiKit.NOTE_INK))
	nr.add_child(_rarity_text(id))
	hv.add_child(nr)
	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	var best: float = GameState.dex.get(id, 0.0)
	chips.add_child(UiKit.info_chip("★", "최대 %.1fcm" % best, "warn"))
	chips.add_child(UiKit.info_chip("", "%d~%dcm" % [int(f.min_cm), int(f.max_cm)], "mute"))
	if f.has("legal_cm"):
		chips.add_child(UiKit.info_chip("!", "%dcm 이하 놓아주기" % int(f.legal_cm), "bad"))
	var mid := lerpf(f.min_cm, f.max_cm, 0.5)
	chips.add_child(UiKit.info_chip("", "시세 %s" % GameState.format_won(Market.price(id, mid, GameState.day)), "good"))
	hv.add_child(chips)
	_list.add_child(hero)
	var desc := UiKit.paragraph(f.desc, "body", UiKit.NOTE_INK_SOFT, 0.0, HORIZONTAL_ALIGNMENT_CENTER)
	desc.add_theme_font_size_override("font_size", 17)
	_list.add_child(desc)
	# 요령 타일
	_list.add_child(UiKit.section("낚는 요령"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiKit.SPACE_SM)
	grid.add_theme_constant_override("v_separation", UiKit.SPACE_SM)
	for t in DexInfo.tiles(id):
		grid.add_child(_dex_tile(t[0], t[1], t[2]))
	_list.add_child(grid)
	# 제철 띠
	_list.add_child(UiKit.section("제철", DexInfo.season_text(FishDB.season_months(id))))
	_list.add_child(_month_strip(id))
	# 손맛
	_list.add_child(UiKit.section("손맛"))
	var pw := UiKit.hbox(8)
	pw.alignment = BoxContainer.ALIGNMENT_BEGIN
	var pl := UiKit.text("힘", "label", UiKit.NOTE_INK_SOFT)
	pl.custom_minimum_size.x = 40
	pw.add_child(pl)
	var power := clampi(int(round(float(f.strength) * 5.0)), 1, 5)
	for i in 5:
		var seg := Panel.new()
		seg.custom_minimum_size = Vector2(46, 16)
		seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seg.add_theme_stylebox_override("panel", UiKit.box(UiKit.CORAL if i < power else Color(UiKit.NOTE_DARK, 0.6), 8, Color.TRANSPARENT, 0, 0))
		pw.add_child(seg)
	_list.add_child(pw)
	var bite := FishDB.bite_text(id)
	if not bite.is_empty():
		_list.add_child(UiKit.callout("입질 · " + bite, "tip", "◎"))
	var habit := FishDB.habit_text(id)
	if not habit.is_empty():
		_list.add_child(UiKit.callout("힘겨루기 · " + habit, "info", "↔"))


## 요령 타일 한 칸: 기호, 작은 이름, 짧은 값
func _dex_tile(icon: String, key: String, value: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NOTE_DARK, 0.28), 16, Color.TRANSPARENT, 0, 12))
	var h := UiKit.hbox(10)
	p.add_child(h)
	var ic := UiKit.text(icon, "label", UiKit.TEAL_BTN)
	ic.add_theme_font_override("font", UiKit.font("bold"))
	ic.add_theme_font_size_override("font_size", 24)
	ic.custom_minimum_size.x = 30
	h.add_child(ic)
	var v := UiKit.vbox(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var k := UiKit.text(key, "caption", UiKit.NOTE_INK_SOFT)
	k.add_theme_font_size_override("font_size", 14)
	v.add_child(k)
	var val := UiKit.paragraph(value, "title", UiKit.NOTE_INK)
	val.add_theme_font_size_override("font_size", 19)
	v.add_child(val)
	return p


## 1~12월 띠: 제철 달은 색칸, 지금 달은 테두리
func _month_strip(id: String) -> HBoxContainer:
	var months := FishDB.season_months(id)
	var now := int(Calendar.date(GameState.day).month)
	var h := UiKit.hbox(4)
	for m in range(1, 13):
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size.y = 40
		var on: bool = m in months
		var st := UiKit.box(UiKit.SEA if on else Color(UiKit.NOTE_DARK, 0.35), 8, UiKit.CORAL_DEEP if m == now else Color.TRANSPARENT, 3 if m == now else 0, 0)
		cell.add_theme_stylebox_override("panel", st)
		var l := UiKit.text(str(m), "label", Color.WHITE if on else UiKit.NOTE_INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		l.add_theme_font_size_override("font_size", 16)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(l)
		h.add_child(cell)
	return h


func _fact_row(key: String, value: String) -> Control:
	var row := UiKit.note_row()
	var h: HBoxContainer = row.get_child(0)
	var k := UiKit.text(key, "title", UiKit.TEAL_BTN)
	k.add_theme_font_size_override("font_size", 19)
	k.custom_minimum_size.x = 132
	h.add_child(k)
	var v := UiKit.paragraph(value, "body", UiKit.NOTE_INK)
	v.add_theme_font_size_override("font_size", 18)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	return row


# ─── 일지 ───────────────────────────────────────────

## 장부 한 장씩 (최근 것부터): 날짜 · 날씨 · 물때 / 잡은 고기 / 매출과 지출 / 오늘의 한 줄
func _build_log() -> void:
	if GameState.journal.is_empty():
		_list.add_child(_empty_note("하루를 마치면 여기에 장부가 한 장씩 쌓여요"))
		return
	var pages: Array = GameState.journal.duplicate()
	pages.reverse()
	# 11-26 다시 짬 (사용자: 일지가 글만 많다). 한 장: 날짜와 날씨 칩 / 잡은 고기 그림과 마리 수 / 남은 돈 칩 / 한 줄 일기
	for pg in pages.slice(0, 30):
		var v := UiKit.vbox(8)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head := UiKit.hbox(8)
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		var ht := UiKit.text(Calendar.text(int(pg.day)), "title", UiKit.NOTE_INK)
		ht.add_theme_font_size_override("font_size", 22)
		head.add_child(ht)
		head.add_child(UiKit.spacer())
		head.add_child(UiKit.info_chip("", str(pg.weather), "mute"))
		head.add_child(UiKit.info_chip("", str(pg.tide), "mute"))
		v.add_child(head)
		var caught: Dictionary = pg.caught
		if caught.is_empty():
			v.add_child(UiKit.text("잡은 고기 없음", "caption", UiKit.NOTE_INK_SOFT))
		else:
			var fishes := HFlowContainer.new()
			fishes.add_theme_constant_override("h_separation", 10)
			fishes.add_theme_constant_override("v_separation", 6)
			for fid in FishDB.FISH:
				if not caught.has(fid):
					continue
				var fh := UiKit.hbox(2)
				var ic := UiKit.icon_rect("fish_" + fid, 30)
				if ic:
					ic.custom_minimum_size = Vector2(52, 30)
					fh.add_child(ic)
				var n := UiKit.text("×%d" % int(caught[fid]), "number", UiKit.NOTE_INK)
				n.add_theme_font_size_override("font_size", 18)
				fh.add_child(n)
				fishes.add_child(fh)
			v.add_child(fishes)
		var net := int(pg.sales) - int(pg.spent)
		var money := UiKit.hbox(6)
		money.add_child(UiKit.info_chip("+", GameState.format_won(int(pg.sales)), "good"))
		money.add_child(UiKit.info_chip("−", GameState.format_won(int(pg.spent)), "bad"))
		money.add_child(UiKit.spacer())
		var nl := UiKit.text(("남음 " if net >= 0 else "모자람 ") + GameState.format_won(absi(net)), "number", UiKit.TEAL_BTN if net >= 0 else UiKit.CORAL_DEEP)
		nl.add_theme_font_size_override("font_size", 19)
		money.add_child(nl)
		v.add_child(money)
		var one := UiKit.paragraph("\"%s\"" % pg.line, "body", UiKit.NOTE_INK)
		one.add_theme_font_override("font", UiKit.font("serif_bold")) # 손으로 쓴 일기 느낌
		one.add_theme_font_size_override("font_size", 18)
		v.add_child(one)
		var row := UiKit.note_row()
		(row.get_child(0) as HBoxContainer).add_child(v)
		_list.add_child(row)
		_list.add_child(UiKit.gap(6))


func _log_line(key: String, value: String) -> Control:
	var h := UiKit.hbox(10)
	var k := UiKit.text(key, "body", UiKit.NOTE_INK_SOFT)
	k.add_theme_font_size_override("font_size", 16)
	k.custom_minimum_size.x = 96
	h.add_child(k)
	var v := UiKit.paragraph(value, "body", UiKit.NOTE_INK)
	v.add_theme_font_size_override("font_size", 17)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	return h

# ─── 장비 ───────────────────────────────────────────

func _build_gear() -> void:
	_list.add_child(UiKit.text("낚싯대", "label", UiKit.INK_SOFT))
	for id in GameState.owned_rods:
		var r := GearDB.rod(id)
		_list.add_child(_gear_row(GearDB.icon_art(r), r.name, "던지기 %d%%  ·  버티기 +%d%%" % [int(r.cast * 100), int(r.strength * 100)], id == GameState.equipped_rod, func():
			GameState.equipped_rod = id
			_gear_picked()))
	_list.add_child(UiKit.text("릴", "label", UiKit.INK_SOFT))
	for id in GameState.owned_reels:
		var l := GearDB.reel(id)
		_list.add_child(_gear_row(GearDB.icon_art(l), l.name, "감기 %d%%  ·  드랙 +%d%%" % [int(l.speed * 100), int(l.drag * 100)], id == GameState.equipped_reel, func():
			GameState.equipped_reel = id
			_gear_picked()))
	_list.add_child(UiKit.text("미끼", "label", UiKit.INK_SOFT))
	for id in BaitDB.ORDER:
		var n := GameState.bait_count(id)
		if n == 0:
			continue
		var b := BaitDB.bait(id)
		var stats := ("%d개" % n) + "  ·  잘 무는 고기: " + BaitDB.liked_names(id)
		_list.add_child(_gear_row(BaitDB.icon_art(id), b.name, stats, id == GameState.equipped_bait, func():
			GameState.equipped_bait = id
			_gear_picked()))
	_list.add_child(UiKit.text("새 장비와 미끼는 준호네 낚시방에서 살 수 있어요", "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))


func _gear_picked() -> void:
	Sound.play_sfx("tap")
	gear_changed.emit()
	_refresh()


## 장비 한 줄 (여울 미끼 줄): 쓰는 것은 금테 칸에 금빛 글자, 오른쪽 "쓰는 중"은 단추와 같은 크기
func _gear_row(icon: String, title: String, stats: String, equipped: bool, on_pick: Callable) -> PanelContainer:
	var row := PanelContainer.new()
	var s := UiKit.box(Color(UiKit.GOLD_SOFT, 0.7) if equipped else Color(UiKit.NOTE_DARK, 0.28), 16, UiKit.GOLD_DARK if equipped else Color(UiKit.NOTE_DARK, 0.6), 2 if equipped else 1, 10)
	s.content_margin_left = 12
	row.add_theme_stylebox_override("panel", s)
	var h := UiKit.hbox(UiKit.SPACE_MD)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(h)
	var ic := UiKit.icon_rect(icon, 52)
	if ic:
		h.add_child(ic)
	var info := UiKit.vbox(-2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UiKit.text(title, "title", UiKit.GOLD_DARK if equipped else UiKit.NOTE_INK)
	t.add_theme_font_size_override("font_size", 22)
	info.add_child(t)
	var st := UiKit.paragraph(stats, "body", UiKit.NOTE_INK_SOFT)
	st.add_theme_font_size_override("font_size", 16)
	info.add_child(st)
	h.add_child(info)
	if equipped:
		h.add_child(UiKit.status_tag("쓰는 중"))
	else:
		var b := UiKit.game_button("고르기")
		b.pressed.connect(on_pick)
		h.add_child(b)
	return row


# ─── 펫 ─────────────────────────────────────────────

func _build_pets() -> void:
	for id in PetDB.ORDER:
		_list.add_child(_pet_card(id))
	if PetDB.owned(GameState.flags).is_empty():
		_list.add_child(UiKit.text("마을 사람들과 친해지면 하나씩 만나요", "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))


## 펫 한 칸: 그림, 이름과 하는 일, 정 하트, 쓰다듬기. 못 만난 펫은 그림자와 단서
func _pet_card(id: String) -> PanelContainer:
	var p := PetDB.info(id)
	var has := PetDB.has_pet(GameState.flags, id)
	var row := PanelContainer.new()
	var s := UiKit.box(Color(UiKit.NOTE_DARK, 0.28) if has else Color(UiKit.NOTE_DARK, 0.12), 16, Color(UiKit.NOTE_DARK, 0.6), 1, 12)
	s.content_margin_left = 12
	row.add_theme_stylebox_override("panel", s)
	var h := UiKit.hbox(UiKit.SPACE_MD)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(h)
	var art := ArtSlot.make(str(p.art), str(p.kind), Vector2(96, 96))
	if not has:
		art.modulate = UiKit.SILHOUETTE
	h.add_child(art)
	var info := UiKit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	var head := UiKit.hbox(UiKit.SPACE_SM)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	info.add_child(head)
	var t := UiKit.text(PetDB.name_of(GameState, id) if has else "???", "title", UiKit.NOTE_INK)
	t.add_theme_font_size_override("font_size", 24)
	head.add_child(t)
	var chip := UiKit.status_tag("%s · %s" % [p.kind, p.role], UiKit.TEAL_BTN if has else UiKit.GRAY_DARK, Color.WHITE, Vector2(0, 36))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(chip)
	if not has:
		var hint := UiKit.paragraph(str(p.hint), "body", UiKit.NOTE_INK_SOFT)
		hint.add_theme_font_size_override("font_size", 17)
		info.add_child(hint)
		return row
	var lv := PetDB.level(GameState, id)
	var hearts := UiKit.text("♥".repeat(lv) + "♡".repeat(PetDB.MAX_LEVEL - lv), "title", UiKit.CORAL)
	hearts.add_theme_font_size_override("font_size", 22)
	head.add_child(hearts)
	var pw := UiKit.paragraph(PetDB.power_text(GameState, id), "body", UiKit.NOTE_INK)
	pw.add_theme_font_size_override("font_size", 18)
	info.add_child(pw)
	var left := PetDB.bond_to_next(GameState, id)
	var sub := ("다음 단계까지 %d번 더 쓰다듬어요" % left) if left > 0 else "정이 가득 들었어요"
	var st := UiKit.text(sub, "caption", UiKit.NOTE_INK_SOFT)
	st.add_theme_font_size_override("font_size", 15)
	info.add_child(st)
	if PetDB.petted_today(GameState, id):
		h.add_child(UiKit.status_tag("오늘 했어요"))
	else:
		var b := UiKit.game_button("쓰다듬기", UiKit.CORAL)
		b.custom_minimum_size = Vector2(0, 64)
		b.pressed.connect(func():
			PetDB.pet(GameState, id)
			Sound.play_sfx("good")
			_refresh())
		h.add_child(b)
	return row


# ─── 설정 ───────────────────────────────────────────

func _build_settings() -> void:
	_list.add_child(_toggle_row("배경음악", Sound.bgm_on, func(on: bool): Sound.set_bgm_on(on)))
	_list.add_child(_toggle_row("효과음", Sound.sfx_on, func(on: bool): Sound.set_sfx_on(on)))
	_list.add_child(_toggle_row("진동", GameState.vibration_on, func(on: bool):
		GameState.set_vibration(on)
		Haptics.play("hook"))) # 켰을 때 어떤 느낌인지 바로 알 수 있게 (끄면 울리지 않는다)
	_list.add_child(_toggle_row("화면 흔들림", GameState.screen_shake_on, func(on: bool): GameState.set_screen_shake(on)))
	_list.add_child(UiKit.gap(8))
	var title_btn := UiKit.game_button("한 번 더 누르면 타이틀로 가요" if _title_armed else "타이틀로", UiKit.RED_BTN if _title_armed else UiKit.GRAY_DARK, Vector2(0, 58))
	title_btn.pressed.connect(func():
		if not _title_armed:
			_title_armed = true
			Sound.play_sfx("tap")
			_refresh()
			return
		close()
		var scene := get_tree().current_scene
		if scene:
			UiKit.go_to(scene, TITLE_SCENE)
		else:
			get_tree().change_scene_to_file(TITLE_SCENE))
	_list.add_child(title_btn)
	_list.add_child(UiKit.text("마을 지도에 올 때마다 저절로 저장돼요. 낚시나 장사 도중은 저장되지 않아요", "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))


func _toggle_row(label: String, on: bool, setter: Callable) -> PanelContainer:
	var row := _row()
	var h: HBoxContainer = row.get_child(0)
	var l := UiKit.text(label, "title", UiKit.NOTE_INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := UiKit.game_button("켜짐" if on else "꺼짐", UiKit.TEAL_BTN if on else UiKit.GRAY_DARK)
	b.pressed.connect(func():
		setter.call(not on)
		Sound.play_sfx("tap")
		_refresh())
	h.add_child(b)
	return row


# ─── 공통 ───────────────────────────────────────────

## 목록 한 줄: 공책 줄 (get_child(0)이 HBoxContainer)
func _row() -> PanelContainer:
	return UiKit.note_row()


func _add_fish_thumb(h: HBoxContainer, id: String, dark: bool) -> void:
	var t := UiKit.icon_rect("fish_" + id, 44)
	if t:
		t.custom_minimum_size = Vector2(80, 44)
		if dark:
			t.modulate = UiKit.SILHOUETTE
		h.add_child(t)


func _empty_note(t: String) -> Control:
	var l := UiKit.paragraph(t, "body", UiKit.INK_SOFT, 0.0, HORIZONTAL_ALIGNMENT_CENTER)
	l.custom_minimum_size.y = 120
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
