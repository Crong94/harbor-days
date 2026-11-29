class_name SeaCard
extends PanelContainer
## 오늘의 바다 카드 (11-29 사용자: 낚시를 시작할 때마다 같은 대사를 넘기는 대신).
## 낚시터에 오면 헤더 아래로 카드가 내려와 날씨, 물때, 잘 무는 고기, 주문, 통발 결과를 한눈에 보여 주고 몇 초 뒤 올라간다.
## 대사처럼 멈추지 않으니 바로 던질 수 있다. 누르면 바로 닫힌다. 내용은 data()로 만들어 헤드리스로 시험한다
##
## 생김새 (11-29 디자인 다시: 날씨 위젯처럼)
## - 머리 띠: 날씨마다 하늘색이 다르다(SKY_TONES). 왼쪽 흰 원 안에 큰 날씨 기호, 가운데 낚시터 이름, 오른쪽 물때를 크게
## - 몸통: 잘 무는 고기 세 칸(첫째는 금테), 떼 소식 알약, 주문과 통발은 왼쪽 띠가 있는 티켓
## - 맨 아래 얇은 줄이 줄어들며 남은 시간을 보여 준다

const SHOW_SEC := 5.0

## 날씨마다 머리 띠 색 [바탕, 빛]
const SKY_TONES := {
	"sunny": [Color("5aa9f5"), Color("a8dcff")],
	"cloudy": [Color("8393bd"), Color("c4cfe8")],
	"rain": [Color("56679a"), Color("8f9cc8")],
	"windy": [Color("33a39b"), Color("8fdccf")],
}

signal closed

var _closing := false
var _timer_bar: Panel
var _timer_w := 0.0


## 카드 내용. sea: SeaDay.of, order: 오늘 주문(없으면 {}), trap: 통발에서 걷은 고기 [{id, size, released}]
static func data(sea: Dictionary, spot: String, brightness: float, order: Dictionary, trap: Array, trapped := false) -> Dictionary:
	var chips: Array = [[str(sea.weather_icon), str(sea.weather_name), "ink"], ["◐", str(sea.tide), "good" if sea.tide_good else "ink"]]
	if sea.tide_good:
		chips.append(["↑", "물때 좋음", "good"])
	chips.append(["≋", "%s %dm/s" % [SeaDay.wind_name(int(sea.get("wind", 0))), int(sea.get("wind", 0))], "warn" if sea.get("windy", false) else "ink"])
	var school := str(sea.get("school", ""))
	if not school.is_empty():
		chips.append(["≋", "%s 떼" % FishDB.get_fish(school).name, "warn"])
	var notes: Array = []
	if not order.is_empty():
		notes.append(["✉", "주문 · " + Orders.goal_text(order)])
	if trapped:
		var kept := trap.filter(func(e): return not e.get("released", false))
		if trap.is_empty():
			notes.append(["◇", "통발 · 오늘은 비었어요"])
		elif kept.is_empty():
			notes.append(["◇", "통발 · 작은 고기라 다 놓아줬어요"])
		else:
			var names := PackedStringArray(kept.map(func(e): return "%s %.0fcm" % [FishDB.get_fish(e.id).name, e.size]))
			notes.append(["◇", "통발 · " + ", ".join(names)])
	return {
		"weather": Spots.sky_art(str(sea.weather), bool(sea.get("windy", false))), # 카드 머리 띠 색: 맑고 바람 센 날은 바람색
		"weather_icon": str(sea.weather_icon),
		"weather_name": str(sea.weather_name),
		"tide": str(sea.tide),
		"tide_good": bool(sea.tide_good),
		"wind": int(sea.get("wind", 0)),
		"school": school,
		"title": Spots.get_spot(spot).name,
		"chips": chips,
		"fish": SeaDay.best_fish(sea, brightness, 3, spot),
		"notes": notes,
	}


static func make(d: Dictionary) -> SeaCard:
	var c := SeaCard.new()
	c._build(d)
	return c


func _build(d: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var outer := UiKit.chunky(UiKit.PAPER, UiKit.RADIUS_LG, 0, UiKit.LIP)
	outer.set_content_margin_all(0)
	outer.content_margin_bottom = UiKit.LIP + 2
	UiKit.elevate(outer, 3)
	add_theme_stylebox_override("panel", outer)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	add_child(v)

	# ── 머리 띠 ──
	var tones: Array = SKY_TONES.get(str(d.get("weather", "sunny")), SKY_TONES.sunny)
	var band := PanelContainer.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := StyleBoxFlat.new()
	bs.bg_color = tones[0]
	var r := UiKit.RADIUS_LG - UiKit.OUTLINE_W
	bs.corner_radius_top_left = r
	bs.corner_radius_top_right = r
	bs.content_margin_left = 18
	bs.content_margin_right = 20
	bs.content_margin_top = 14
	bs.content_margin_bottom = 16
	band.add_theme_stylebox_override("panel", bs)
	v.add_child(band)
	var hb := UiKit.hbox(14)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	band.add_child(hb)
	# 날씨 기호: 흰 원 안에 크게, 은은한 빛 테
	var orb := PanelContainer.new()
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.custom_minimum_size = Vector2(68, 68)
	var os := UiKit.box(Color.WHITE, 34, Color(tones[1], 0.9), 4, 0)
	os.shadow_color = Color(0, 0, 0, 0.14)
	os.shadow_size = 6
	os.shadow_offset = Vector2(0, 3)
	orb.add_theme_stylebox_override("panel", os)
	var wi := UiKit.text(str(d.get("weather_icon", "☀")), "h1", Color(tones[0]).darkened(0.2), HORIZONTAL_ALIGNMENT_CENTER)
	wi.add_theme_font_override("font", UiKit.font("bold"))
	wi.add_theme_font_size_override("font_size", 36)
	wi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	orb.add_child(wi)
	hb.add_child(orb)
	var tv := UiKit.vbox(0)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(tv)
	var kick := UiKit.text("오늘의 바다  ·  %s" % d.get("weather_name", ""), "caption", Color(1, 1, 1, 0.95))
	kick.add_theme_font_override("font", UiKit.font("bold"))
	kick.add_theme_font_size_override("font_size", 17)
	tv.add_child(kick)
	var title := UiKit.text(str(d.title), "h1", Color.WHITE)
	title.add_theme_font_override("font", UiKit.font("cute"))
	title.add_theme_font_size_override("font_size", 34)
	UiKit.outlined(title, 8)
	tv.add_child(title)
	# 물때: 오른쪽에 크게
	var tide := UiKit.vbox(4)
	tide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tide.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(tide)
	var tl := UiKit.text(str(d.get("tide", "")), "h1", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	tl.add_theme_font_override("font", UiKit.font("cute"))
	tl.add_theme_font_size_override("font_size", 32)
	UiKit.outlined(tl, 8)
	tide.add_child(tl)
	var good: bool = d.get("tide_good", false)
	tide.add_child(_pill("물때 좋음" if good else "오늘 물때", UiKit.SUN if good else Color(1, 1, 1, 0.88), UiKit.INK))
	var wind: int = int(d.get("wind", 0))
	tide.add_child(_pill("바람 %dm/s" % wind, Color("ffe3d6") if wind >= SeaDay.WINDY_AT else Color(1, 1, 1, 0.88), UiKit.INK))

	# ── 몸통 ──
	var body := MarginContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("margin_left", 18)
	body.add_theme_constant_override("margin_right", 18)
	body.add_theme_constant_override("margin_top", 14)
	body.add_theme_constant_override("margin_bottom", 12)
	v.add_child(body)
	var bv := UiKit.vbox(12)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(bv)
	var lh := UiKit.hbox(8)
	lh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lh.alignment = BoxContainer.ALIGNMENT_CENTER
	var lt := UiKit.text("지금 잘 무는 고기", "label", UiKit.INK)
	lt.add_theme_font_override("font", UiKit.font("cute"))
	lt.add_theme_font_size_override("font_size", 22)
	lh.add_child(lt)
	lh.add_child(UiKit.spacer())
	if not str(d.get("school", "")).is_empty():
		lh.add_child(_pill("≋ %s 떼가 들어왔어요" % FishDB.get_fish(d.school).name, UiKit.GOLD_SOFT, UiKit.GOLD_DARK))
	bv.add_child(lh)
	var row := UiKit.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_child(row)
	var first := true
	for id in d.fish:
		row.add_child(_fish_tile(str(id), first))
		first = false
	for n in d.notes:
		bv.add_child(_ticket(str(n[0]), str(n[1])))

	# ── 남은 시간 줄 ──
	var track := Control.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.custom_minimum_size = Vector2(0, 6)
	v.add_child(track)
	_timer_bar = Panel.new()
	_timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_bar.add_theme_stylebox_override("panel", UiKit.box(Color(tones[0], 0.75), 3, Color.TRANSPARENT, 0, 0))
	track.add_child(_timer_bar)
	track.resized.connect(func():
		_timer_w = track.size.x - 48.0
		_timer_bar.position = Vector2(24, 0)
		_timer_bar.size = Vector2(_timer_w * _left, 6))


var _left := 1.0


func _pill(t: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := UiKit.box(bg, UiKit.RADIUS_PILL, Color.TRANSPARENT, 0, 0)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 3
	s.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", s)
	var l := UiKit.text(t, "caption", fg, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", UiKit.font("bold"))
	l.add_theme_font_size_override("font_size", 16)
	p.add_child(l)
	return p


## 고기 칸: 옅은 바다색 칸에 그림과 이름. 첫째는 크림색 바탕에 금테
func _fish_tile(id: String, best: bool) -> Control:
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.size_flags_stretch_ratio = 1.0
	var ts := UiKit.box(Color("fff1cf") if best else Color("e6f5f2"), 20, UiKit.GOLD_DARK if best else Color(UiKit.SEA, 0.45), 2, 0)
	ts.content_margin_top = 8
	ts.content_margin_bottom = 8
	tile.add_theme_stylebox_override("panel", ts)
	var tv := UiKit.vbox(2)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tile.add_child(tv)
	var ic := UiKit.icon_rect("fish_" + id, 60)
	if ic:
		ic.custom_minimum_size = Vector2(0, 60)
		tv.add_child(ic)
	var nl := UiKit.text(FishDB.get_fish(id).name, "label", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	nl.add_theme_font_override("font", UiKit.font("cute"))
	nl.add_theme_font_size_override("font_size", 19)
	tv.add_child(nl)
	return tile


## 주문, 통발 한 줄: 왼쪽 색 띠가 있는 티켓
func _ticket(icon: String, t: String) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := UiKit.box(Color(UiKit.CORAL, 0.1), 14, Color.TRANSPARENT, 0, 0)
	s.border_width_left = 6
	s.border_color = UiKit.CORAL
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 9
	p.add_theme_stylebox_override("panel", s)
	var h := UiKit.hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var il := UiKit.text(icon, "label", UiKit.CORAL_DEEP)
	il.add_theme_font_override("font", UiKit.font("bold"))
	il.add_theme_font_size_override("font_size", 20)
	h.add_child(il)
	var l := UiKit.text(t, "body", UiKit.INK)
	l.add_theme_font_override("font", UiKit.font("bold"))
	l.add_theme_font_size_override("font_size", 19)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS # 자동 줄바꿈은 폭 없이 재면 카드 높이가 늘어난다
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return p


func _ready() -> void:
	modulate.a = 0.0
	var y := position.y
	position.y = y - 40.0
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 1.0, 0.25)
	tw.tween_property(self, "position:y", y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var bar := create_tween()
	bar.tween_method(_set_left, 1.0, 0.0, SHOW_SEC)
	bar.tween_callback(close)


func _set_left(k: float) -> void:
	_left = k
	if is_instance_valid(_timer_bar):
		_timer_bar.size.x = _timer_w * k


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
		accept_event()
		close()


func close() -> void:
	if _closing or not is_inside_tree():
		return
	_closing = true
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_property(self, "position:y", position.y - 30.0, 0.25)
	tw.chain().tween_callback(func():
		closed.emit()
		queue_free())
