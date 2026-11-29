extends Control
## 준호네 낚시방 (세로). 낚싯대와 릴(10단계), 찌와 도구를 한 단계씩 강화하고, 미끼를 산다 (11-29 사용자: 강화처럼).
## 이야기로 받는 장비(unlock story)는 조건만 보여 주고, 다음 바다 장비(later)는 진열하지 않는다.
## 그림: 가게 내부 bg_tackle_shop (지금은 바다 한 접시의 임시 그림), 준호 초상화 npc_junho (사용자에게 받음)
##       장비 아이콘 gear_icon/* (바다 한 접시에서 가져옴, GearDB의 icon)
##
## 구성: 위 유리 상단바 / 준호와 말풍선 / 아래 종이 시트(장비 강화·미끼 탭과 목록)
## 도구 탭(11-19, 여울 참고): 쿨러(아이스박스 칸 수)와 KitDB 도구 아홉 가지. 단계마다 하나씩 올려 산다

const MAP_SCENE := "res://scenes/map/map.tscn"
## 상품 오른쪽 칸 크기 (사기, 장착, 쓰는 중, 잠김 모두 같다)
const SHOP_BTN := Vector2(124, 52)

const GREETINGS := [
	"형, 어서 오세요! 오늘은 뭐 보러 오셨어요?",
	"형, 이 릴 기어비 보세요. 아니 진짜로, 보시라니까요.",
	"요즘 새벽 볼락 잘 붙는대요. 장비 하나 바꿔 보실래요?",
]

var _header: GameHeader
var _talk: Label
var _list: VBoxContainer
var _tab := "gear"
var _tab_buttons := {}


func _ready() -> void:
	GameState.flags["met_junho"] = true # 준호를 만났다 (주문, 게시판에 준호가 나온다)
	var base := ColorRect.new()
	base.color = UiKit.WOOD_DARK
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	var art := UiKit.cover_art("bg_tackle_shop")
	if art:
		add_child(art)
	add_child(UiKit.shade([[0.0, 0.5], [0.2, 0.1], [0.35, 0.35], [1.0, 0.6]]))

	_build_top_bar()
	_build_junho()
	_build_sheet()
	_refresh()
	Sound.play_bgm("market")
	UiKit.fade_in(self)
	GuideCard.show_once.call_deferred(self, "tackle") # 처음 오면 한 번 안내 (11-26)


## 맨 위 공통 헤더 + 그 아래 가게 이름과 나가기
func _build_top_bar() -> void:
	_header = GameHeader.new()
	add_child(_header)
	_header.gear_changed.connect(_refresh)
	var row := UiKit.hbox(UiKit.SPACE_MD)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 22
	row.offset_right = -20
	row.offset_top = GameHeader.BOTTOM + 12.0
	add_child(row)
	var title := UiKit.text("준호네 낚시방", "h2", UiKit.FOAM)
	UiKit.outlined(title, 10)
	row.add_child(title)
	row.add_child(UiKit.spacer())
	var out := UiKit.game_button("나가기", UiKit.GRAY_DARK)
	out.pressed.connect(func(): UiKit.go_to(self, MAP_SCENE))
	row.add_child(out)


## 준호 초상화와 말풍선
func _build_junho() -> void:
	var row := UiKit.hbox(UiKit.SPACE_MD)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = GameHeader.BOTTOM + 76.0
	row.offset_bottom = GameHeader.BOTTOM + 330.0
	add_child(row)
	# 주인은 시트(계산대) 뒤에 서 있다: 아래 끝을 시트 뒤로 숨긴다 (UiKit.counter_portrait)
	add_child(UiKit.counter_portrait("portrait/junho_normal", "이준호", GameHeader.BOTTOM + 344.0))
	var room := Control.new()
	room.custom_minimum_size = Vector2(214, 0)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(room)
	var bubble_holder := UiKit.vbox()
	bubble_holder.alignment = BoxContainer.ALIGNMENT_END
	bubble_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bubble_holder)
	var bubble := UiKit.glass_panel(22, UiKit.RADIUS_LG, true)
	bubble_holder.add_child(bubble)
	var bv := UiKit.vbox(UiKit.SPACE_SM)
	bubble.add_child(bv)
	var tag := UiKit.name_label("이준호", Color(0, 0, 0, 0), 28)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bv.add_child(tag)
	_talk = UiKit.paragraph(GameState.line(GREETINGS.pick_random()), "body", UiKit.FOAM)
	_talk.add_theme_font_size_override("font_size", 20)
	bv.add_child(_talk)
	bubble_holder.add_child(UiKit.gap(18))


## 아래 종이 시트: 탭과 상품 목록
func _build_sheet() -> void:
	var sheet := UiKit.note_paper(20, 20)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 18
	sheet.offset_right = -18
	sheet.offset_top = GameHeader.BOTTOM + 344.0
	sheet.offset_bottom = -22
	add_child(sheet)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	sheet.add_child(v)
	v.add_child(_make_tabs())
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = UiKit.vbox(UiKit.SPACE_MD)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	UiKit.rise_in(sheet, 0.1, 30.0)


## 낚싯대 / 릴 탭 (알약 모양 분할 버튼)
func _make_tabs() -> PanelContainer:
	var track := UiKit.tab_track()
	var h := UiKit.hbox(UiKit.SPACE_XS)
	track.add_child(h)
	for kind in [["gear", "장비 강화"], ["bait", "미끼"]]:
		var b := UiKit.tab_button(kind[1])
		b.pressed.connect(func():
			_tab = kind[0]
			Sound.play_sfx("tap", 0.05, -8.0)
			_refresh())
		_tab_buttons[kind[0]] = b
		h.add_child(b)
	return track


func _refresh() -> void:
	_header.refresh()
	for k in _tab_buttons:
		_tab_buttons[k].set_pressed_no_signal(k == _tab)
	for c in _list.get_children():
		c.queue_free()
	if _tab == "gear":
		# 11-29 사용자: 한 번에 높은 단계를 사지 않고 강화처럼 한 단계씩. 낚싯대, 릴, 찌, 도구를 한 화면에
		# 11-29 사용자: 낚싯대와 릴, 찌와 도구로 나눌 필요 없다. 한 목록에 모두
		_list.add_child(_gear_card("rod"))
		_list.add_child(_gear_card("reel"))
		_list.add_child(_kit_card("float"))
		_list.add_child(_cooler_card())
		for k in KitDB.KITS:
			if k.id != "float":
				_list.add_child(_kit_card(k.id))
	else:
		for id in BaitDB.ORDER:
			if BaitDB.bait(id).amount > 0:
				_list.add_child(_bait_card(id))


## 낚싯대나 릴 강화 칸: 지금 단계와 능력치, 다음 단계에서 오르는 것, 강화 단추 (이야기 단계는 잠김)
func _gear_card(kind: String) -> PanelContainer:
	var cur: String = GameState.equipped_rod if kind == "rod" else GameState.equipped_reel
	var item: Dictionary = GearDB.rod(cur) if kind == "rod" else GearDB.reel(cur)
	var nx := GearDB.next_id(kind, cur)
	var ni: Dictionary = {} if nx.is_empty() else (GearDB.rod(nx) if kind == "rod" else GearDB.reel(nx))
	var label := "낚싯대" if kind == "rod" else "릴"
	var title := "%s Lv.%d · %s" % [label, int(item.tier), item.name]
	var now := _gear_stats(kind, item)
	var next_text := "" if ni.is_empty() else "Lv.%d %s · %s" % [int(ni.tier), ni.name, _gear_stats(kind, ni)]
	if not ni.is_empty() and ni.unlock == "story":
		var card := _tool_card(GearDB.icon_art(item), title, item.desc, now, next_text, -1, Callable())
		var h: HBoxContainer = card.get_child(0)
		h.get_child(h.get_child_count() - 1).queue_free()
		var lock := UiKit.vbox(4)
		lock.alignment = BoxContainer.ALIGNMENT_CENTER
		lock.add_child(UiKit.status_tag("잠김", Color(UiKit.NOTE_DARK, 0.8), UiKit.NOTE_INK_SOFT, SHOP_BTN))
		lock.add_child(UiKit.paragraph(ni.get("unlock_text", ""), "caption", UiKit.NOTE_INK_SOFT, SHOP_BTN.x, HORIZONTAL_ALIGNMENT_CENTER))
		h.add_child(lock)
		return card
	return _tool_card(GearDB.icon_art(item), title, item.desc, now, next_text, -1 if ni.is_empty() else int(ni.price), func():
		var err := GameState.upgrade_gear(kind)
		if not err.is_empty():
			Sound.play_sfx("bad", 0.0, -6.0)
			_say("아이고 형, " + err)
			return
		Sound.play_sfx("sold")
		_say("강화 끝! %s 바로 달아 드렸어요. 방파제 가면 차이 느끼실걸요." % ni.name)
		_refresh())


func _gear_stats(kind: String, it: Dictionary) -> String:
	if kind == "rod":
		return "던지기 %d%% · 버티기 +%d%%" % [int(it.cast * 100), int(it.strength * 100)]
	return "감기 %d%% · 드랙 +%d%%" % [int(it.speed * 100), int(it.drag * 100)]


## 상품 칸: 공책 위 옅은 칸. 쓰는 것은 금테
func _card_box(on: bool) -> StyleBoxFlat:
	var s := UiKit.box(Color(UiKit.GOLD_SOFT, 0.7) if on else Color(UiKit.NOTE_DARK, 0.28), 18, UiKit.GOLD_DARK if on else Color(UiKit.NOTE_DARK, 0.6), 2 if on else 1, 14)
	return s


## 미끼 한 줄: 아이콘, 이름, 잘 무는 고기, 가진 수, 사기
func _bait_card(id: String) -> PanelContainer:
	var b := BaitDB.bait(id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_box(false))
	var h := UiKit.hbox(UiKit.SPACE_LG)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	var thumb := PanelContainer.new()
	thumb.add_theme_stylebox_override("panel", UiKit.box(Color.WHITE, UiKit.RADIUS_MD, Color.TRANSPARENT, 0, 6))
	thumb.custom_minimum_size = Vector2(92, 92)
	var ic := UiKit.icon_rect(BaitDB.icon_art(id), 80)
	if ic:
		thumb.add_child(ic)
	h.add_child(thumb)
	var info := UiKit.vbox(UiKit.SPACE_XS)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiKit.text("%s  ·  %d개 묶음" % [b.name, b.amount], "title", UiKit.INK))
	info.add_child(UiKit.paragraph(b.desc, "caption", UiKit.INK_SOFT))
	var stat_row := UiKit.hbox(UiKit.SPACE_MD)
	stat_row.add_child(_stat_text("잘 무는 고기: " + BaitDB.liked_names(id)))
	info.add_child(stat_row)
	info.add_child(UiKit.text("가진 것 %d개" % maxi(GameState.bait_count(id), 0), "caption", UiKit.INK_SOFT))
	h.add_child(info)
	var cost := AppWork.shop_price(GameState.flags, int(b.price))
	var buy := UiKit.game_button(GameState.format_won(cost), UiKit.CORAL_DEEP, SHOP_BTN, 19)
	buy.disabled = GameState.money < cost
	buy.pressed.connect(func():
		var err := GameState.buy_bait(id)
		if not err.is_empty():
			Sound.play_sfx("bad", 0.0, -6.0)
			_say("아이고 형, " + err)
			return
		Sound.play_sfx("sold")
		GameState.equipped_bait = id
		_say("%s 넣어 드렸어요! %s 노리시는 거죠?" % [b.name, BaitDB.liked_names(id)])
		_refresh())
	h.add_child(buy)
	return card


func _say(t: String) -> void:
	_talk.text = GameState.line(t)
	_talk.visible_ratio = 0.0
	create_tween().tween_property(_talk, "visible_ratio", 1.0, 0.4)


## 능력치 한 토막 (알약 대신 청록 글자)
func _stat_text(t: String) -> Label:
	var l := UiKit.text(t, "body", UiKit.TEAL_BTN)
	l.add_theme_font_override("font", UiKit.font("bold"))
	l.add_theme_font_size_override("font_size", 15)
	return l


## 도구 칸 하나: 그림, 이름(지금 단계), 지금 효과, 다음 단계 효과, 사기
func _tool_card(icon: String, title: String, desc: String, now: String, next_text: String, price: int, on_buy: Callable) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_box(false))
	var h := UiKit.hbox(UiKit.SPACE_LG)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	var thumb := PanelContainer.new()
	thumb.add_theme_stylebox_override("panel", UiKit.box(Color.WHITE, UiKit.RADIUS_MD, Color.TRANSPARENT, 0, 6))
	thumb.custom_minimum_size = Vector2(92, 92)
	var ic := UiKit.icon_rect(icon, 80)
	if ic:
		thumb.add_child(ic)
	h.add_child(thumb)
	var info := UiKit.vbox(UiKit.SPACE_XS)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiKit.text(title, "title", UiKit.INK))
	info.add_child(UiKit.paragraph(desc, "caption", UiKit.INK_SOFT))
	if not now.is_empty():
		info.add_child(_stat_text("지금: " + now))
	if not next_text.is_empty():
		var nl := UiKit.paragraph("다음: " + next_text, "caption", UiKit.NOTE_INK_SOFT)
		info.add_child(nl)
	h.add_child(info)
	if price < 0:
		h.add_child(UiKit.status_tag("다 갖춤", UiKit.GOLD_SOFT, UiKit.GOLD_DARK, SHOP_BTN))
	else:
		var cost := AppWork.shop_price(GameState.flags, price)
		var buy := UiKit.game_button(GameState.format_won(cost), UiKit.CORAL_DEEP, SHOP_BTN, 19)
		buy.disabled = GameState.money < cost
		buy.pressed.connect(on_buy)
		h.add_child(buy)
	return card


func _cooler_card() -> PanelContainer:
	var cur := KitDB.cooler(GameState.cooler)
	var has_next: bool = GameState.cooler + 1 < KitDB.COOLERS.size()
	var nx: Dictionary = KitDB.cooler(GameState.cooler + 1) if has_next else {}
	return _tool_card("kit/cooler", "아이스박스 · %s" % cur.name, cur.desc, "아이스박스 %d칸" % GameState.icebox_size,
		("%s · %d칸" % [nx.name, nx.size]) if has_next else "", int(nx.price) if has_next else -1,
		func():
			var err := GameState.buy_cooler()
			if not err.is_empty():
				Sound.play_sfx("bad", 0.0, -6.0)
				_say("아이고 형, " + err)
				return
			Sound.play_sfx("sold")
			_say("%s! 이제 %d마리까지 들어가요. 놓아줄 고민 덜 하시겠네요." % [KitDB.cooler(GameState.cooler).name, GameState.icebox_size])
			_refresh())


func _kit_card(id: String) -> PanelContainer:
	var k := KitDB.kit(id)
	var lv := KitDB.level(GameState.kits, id)
	var nx := KitDB.next_level(GameState.kits, id)
	var title: String = k.name if lv <= 0 else "%s · %s" % [k.name, k.levels[lv - 1][0]]
	return _tool_card("kit/" + id, title, KIT_TALK.get(id, ""), KitDB.effect_text(id, lv),
		("%s · %s" % [nx[0], KitDB.effect_text(id, lv + 1)]) if not nx.is_empty() else "", int(nx[1]) if not nx.is_empty() else -1,
		func():
			var err := GameState.buy_kit(id)
			if not err.is_empty():
				Sound.play_sfx("bad", 0.0, -6.0)
				_say("아이고 형, " + err)
				return
			Sound.play_sfx("sold")
			_say("%s 챙겨 드렸어요. %s." % [k.levels[KitDB.level(GameState.kits, id) - 1][0], KitDB.effect_text(id, KitDB.level(GameState.kits, id))])
			_refresh())


## 도구마다 준호가 붙인 한 줄 설명
const KIT_TALK := {
	"line": "줄이 좋으면 큰 놈이 차고 나가도 덜 불안해요.",
	"hook": "바늘이 좋으면 줄이 좀 늘어져도 안 빠져요.",
	"float": "찌가 예민하면 입질을 더 오래 볼 수 있어요.",
	"tacklebox": "칸이 많으면 미끼를 더 챙겨 다닐 수 있죠.",
	"net": "가까이 오면 뜰채로 바로 떠요. 발밑에서 놓치는 일이 줄어요.",
	"lamp": "밤낚시엔 랜턴이 있어야 채비를 빨리 갈죠.",
	"chair": "편하게 앉아 있어야 오래 버텨요. 입질도 더 자주 보고요.",
	"boots": "비 오는 날 미끄럽지 않으면 자리 잡기가 쉬워요.",
	"trap": "방파제에 걸어 두면 밤새 바위 고기가 들어가요. 다음 날 방파제 가시면 걷어요.",
}
