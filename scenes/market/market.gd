extends Control
## 물빛 수산시장 (세로). 아이스박스 생선을 한 마리씩 오용팔 경매사에게 판다. 규칙은 Market.
## 그림: 시장 내부 bg_market (아직 없음, 없으면 나무색 바탕), 오용팔 초상화 npc_yongpal (아직 없음, 그림 자리)
##
## 구성: 맨 위 공통 헤더 / 시장 이름과 나가기 / 용팔과 말풍선 / 아래 종이 시트(생선 목록)

const MAP_SCENE := "res://scenes/map/map.tscn"

const GREETINGS := [
	"자, 오늘 물건 좀 보자. 좋은 건 제값 쳐 줄게.",
	"요새 배가 안 들어와서 {player} 사장 고기가 귀하다니까.",
	"비싼 고기는 식당보다 여기가 낫지. 내가 도시로 넘겨 줄게.",
]

var _header: GameHeader
var _talk: Label
var _list: VBoxContainer
var _box: Label


func _ready() -> void:
	var base := ColorRect.new()
	base.color = UiKit.WOOD_DARK
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	var art := UiKit.cover_art("bg_market")
	if art:
		add_child(art)
	add_child(UiKit.shade([[0.0, 0.5], [0.2, 0.1], [0.35, 0.35], [1.0, 0.6]]))

	_header = GameHeader.new()
	add_child(_header)
	var row := UiKit.hbox(UiKit.SPACE_MD)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 22
	row.offset_right = -20
	row.offset_top = GameHeader.BOTTOM + 12.0
	add_child(row)
	var title := UiKit.text("물빛 수산시장", "h2", UiKit.FOAM)
	UiKit.outlined(title, 10)
	row.add_child(title)
	row.add_child(UiKit.spacer())
	var out := UiKit.game_button("나가기", UiKit.GRAY_DARK)
	out.pressed.connect(func(): UiKit.go_to(self, MAP_SCENE))
	row.add_child(out)

	_build_yongpal()
	_build_sheet()
	_refresh()
	Sound.play_bgm("market")
	UiKit.fade_in(self)
	GuideCard.show_once.call_deferred(self, "market") # 처음 오면 한 번 안내 (11-26)


func _build_yongpal() -> void:
	var row := UiKit.hbox(UiKit.SPACE_MD)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = GameHeader.BOTTOM + 76.0
	row.offset_bottom = GameHeader.BOTTOM + 300.0
	add_child(row)
	row.add_child(ArtSlot.make("portrait/yongpal_normal", "오용팔", Vector2(170, 220)))
	var holder := UiKit.vbox()
	holder.alignment = BoxContainer.ALIGNMENT_END
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(holder)
	var bubble := UiKit.glass_panel(22, UiKit.RADIUS_LG, true)
	holder.add_child(bubble)
	var bv := UiKit.vbox(UiKit.SPACE_SM)
	bubble.add_child(bv)
	var tag := UiKit.name_label("오용팔", Color(0, 0, 0, 0), 28)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bv.add_child(tag)
	_talk = UiKit.paragraph(GameState.line(_greeting()), "body", UiKit.FOAM)
	_talk.add_theme_font_size_override("font_size", 20)
	bv.add_child(_talk)
	holder.add_child(UiKit.gap(18))


## 오늘 값이 오른 고기가 있으면 그 얘기로 맞는다
func _greeting() -> String:
	var hot := Market.hot_fish(GameState.day)
	if not hot.is_empty():
		return "오늘은 %s 값이 좋아. 있으면 가져와 봐." % FishDB.get_fish(hot).name
	return GREETINGS.pick_random()


func _build_sheet() -> void:
	var sheet := UiKit.note_paper()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.offset_left = 22
	sheet.offset_right = -22
	sheet.offset_top = GameHeader.BOTTOM + 314.0
	sheet.offset_bottom = -24
	add_child(sheet)
	var v := UiKit.vbox(UiKit.SPACE_SM)
	sheet.add_child(v)
	var head := UiKit.hbox(UiKit.SPACE_MD)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiKit.text("생선 팔기", "h2", UiKit.NOTE_INK))
	head.add_child(UiKit.spacer())
	_box = UiKit.text("", "body", UiKit.NOTE_INK_SOFT)
	_box.add_theme_font_size_override("font_size", 18)
	head.add_child(_box)
	v.add_child(head)
	var tip := UiKit.paragraph("흔한 고기는 저녁에 구워 파는 게 더 남아요. 비싼 고기는 오늘 안에 회로 내거나, 회 손님이 모자라면 여기서 팔아요", "body", UiKit.NOTE_INK_SOFT)
	tip.add_theme_font_size_override("font_size", 16)
	v.add_child(tip)
	v.add_child(UiKit.gap(4))
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = UiKit.vbox(UiKit.SPACE_SM)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	UiKit.rise_in(sheet, 0.1, 30.0)


func _refresh() -> void:
	_header.refresh()
	_box.text = "아이스박스 %d/%d" % [GameState.inventory.size(), GameState.icebox_size]
	for c in _list.get_children():
		c.queue_free()
	if GameState.inventory.is_empty():
		var l := UiKit.paragraph("팔 생선이 없어요. 방파제에서 낚아 와요", "body", UiKit.NOTE_INK_SOFT, 0.0, HORIZONTAL_ALIGNMENT_CENTER)
		l.custom_minimum_size.y = 120
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_list.add_child(l)
		return
	# 오늘 밤 상하는 것 먼저, 그다음 비싼 순서
	var spoiling := GameState.spoiling_tonight()
	var order := range(GameState.inventory.size())
	order.sort_custom(func(a, b):
		var ea: Dictionary = GameState.inventory[a]
		var eb: Dictionary = GameState.inventory[b]
		var sa := spoiling.has(ea)
		if sa != spoiling.has(eb):
			return sa
		return Market.price(ea.id, ea.size, GameState.day) > Market.price(eb.id, eb.size, GameState.day))
	for i in order:
		var e: Dictionary = GameState.inventory[i]
		var sell := UiKit.game_button("팔기")
		sell.pressed.connect(_sell.bind(e))
		# 오늘 시세 (어제보다 오르고 내린 폭)와 시장이 나은 고기 표시
		var trend := Market.change_text(e.id, GameState.day)
		var note := "시세 " + trend
		if Market.better_here(e.id, e.size):
			note += "  ·  시장이 나아요"
		_list.add_child(FishLine.make(e, GameState.day, GameState.format_won(Market.price(e.id, e.size, GameState.day)), note, sell))


func _sell(e: Dictionary) -> void:
	var got := GameState.sell_fish(e)
	if got <= 0:
		return
	Sound.play_sfx("coin")
	Haptics.play("tap")
	var fname: String = FishDB.get_fish(e.id).name
	_say("%s %.0fcm! %s 쳐 줄게." % [fname, e.size, GameState.format_won(got)] if FishDB.stars(e.id, e.size) >= 3 else "%s 하나, %s." % [fname, GameState.format_won(got)])
	_refresh()


func _say(t: String) -> void:
	_talk.text = GameState.line(t)
	_talk.visible_ratio = 0.0
	create_tween().tween_property(_talk, "visible_ratio", 1.0, 0.4)
