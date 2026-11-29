extends PlaceScene
## 뒷산 전망대: 하루 한 번 망원경으로 내일과 모레 바다를 본다 (Places.forecast)


func _ready() -> void:
	setup("lookout", "{player}")
	say("여기서 보니 마을이 생각보다 작네. 그래도 내 가게 지붕은 보인다.")
	_fill()
	GuideCard.show_once.call_deferred(self, "lookout")


func _fill() -> void:
	clear_body()
	heading("낡은 망원경")
	if not Places.done_today(GameState, "lookout"):
		if not Places.is_open(GameState, "lookout", GameState.time_minutes):
			para("어두워서 아무것도 안 보여요. 저녁 7시 전에 와요")
			return
		para("먼바다 물빛과 구름을 보면 내일과 모레 바다를 짐작할 수 있어요")
		big_button("망원경 들여다보기 (30분)", "primary", _look)
		return
	# 11-26: 글줄 대신 날마다 카드 하나 (날씨·물때 칩, 떼 알림, 낮·밤 잘 무는 고기 그림)
	for f in Places.forecast_cards(GameState.day):
		_body.add_child(_forecast_card(f))


func _forecast_card(f: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NOTE_DARK, 0.3), 20, Color.TRANSPARENT, 0, 16))
	var v := UiKit.vbox(10)
	card.add_child(v)
	var head := UiKit.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := UiKit.text(f.title, "title", UiKit.NOTE_INK)
	t.add_theme_font_size_override("font_size", 24)
	head.add_child(t)
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.info_chip("", f.weather))
	head.add_child(UiKit.info_chip("★" if f.good else "", f.tide + (" 좋음" if f.good else ""), "good" if f.good else "mute"))
	v.add_child(head)
	if not str(f.school).is_empty():
		v.add_child(UiKit.callout("%s 떼가 먼바다에서 들어오고 있어요!" % FishDB.get_fish(f.school).name, "warn", "!"))
	for row in [["낮", f.day_fish], ["밤", f.night_fish]]:
		var h := UiKit.hbox(10)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		var k := UiKit.text(row[0], "label", UiKit.NOTE_INK_SOFT)
		k.custom_minimum_size.x = 36
		h.add_child(k)
		for fid in row[1]:
			var ic := UiKit.icon_rect("fish_" + fid, 34)
			if ic:
				ic.custom_minimum_size = Vector2(60, 34)
				h.add_child(ic)
			var n := UiKit.text(FishDB.get_fish(fid).name, "title", UiKit.NOTE_INK)
			n.add_theme_font_size_override("font_size", 20)
			h.add_child(n)
		h.add_child(UiKit.spacer())
		v.add_child(h)
	var tl := UiKit.text(f.tides, "caption", UiKit.NOTE_INK_SOFT)
	tl.add_theme_font_size_override("font_size", 15)
	v.add_child(tl)
	return card


func _look() -> void:
	Places.mark(GameState, "lookout")
	Sound.play_sfx("newfish")
	var f: Array = Places.forecast(GameState.day)
	GameState.note("전망대에서 내일 바다를 미리 봤다. %s" % f[0].lines[0], 1)
	say("저 물빛이면 내일은 나가 볼 만하겠는데." if SeaDay.of(GameState.day + 1).tide_good else "물이 순하네. 내일은 욕심내지 말아야겠다.", "smile")
	_fill()
