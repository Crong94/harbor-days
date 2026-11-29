class_name ErrandPrompt
extends RefCounted
## 마을 사람 부탁 듣기: 부탁하는 말을 듣고 나서 "도와줄게요" / "다음에요"를 고른다 (11-29 사용자: 들어가면 수락, 거절).
## 지도(map.gd)와 읍내 장터(town_market.gd)가 함께 쓴다. 규칙은 Errands


## dialogue로 부탁을 들려주고 고르는 창을 host 위에 띄운다. 끝나면 then(받았는지)를 부른다
static func ask(host: Control, dialogue: DialogueBox, errand_id: String, then: Callable) -> void:
	_play(dialogue, Errands.request_lines(errand_id), func(): _choose(host, dialogue, errand_id, then))


static func _play(dialogue: DialogueBox, lines: Array, after: Callable) -> void:
	for c in dialogue.finished.get_connections():
		if c.flags & Object.CONNECT_ONE_SHOT:
			dialogue.finished.disconnect(c.callable)
	dialogue.finished.connect(after, CONNECT_ONE_SHOT)
	dialogue.play(lines)


static func _choose(host: Control, dialogue: DialogueBox, errand_id: String, then: Callable) -> void:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(layer)
	layer.add_child(UiKit.scrim(0.5))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := UiKit.paper_panel(28)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_LG)
	panel.add_child(v)
	var e := Errands.get_errand(errand_id)
	v.add_child(UiKit.text(str(e.title), "h2", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiKit.callout("%s · 보상 %s" % [Errands.need_text(errand_id), GameState.format_won(Errands.reward_of(errand_id))], "info", "?"))
	var yes := UiKit.action("도와줄게요", "primary")
	yes.pressed.connect(func():
		layer.queue_free()
		Sound.play_sfx("tap")
		Errands.take(GameState, errand_id)
		_play(dialogue, Errands.accept_lines(errand_id), func(): then.call(true)))
	v.add_child(yes)
	var no := UiKit.action("다음에요", "secondary")
	no.pressed.connect(func():
		layer.queue_free()
		Sound.play_sfx("tap", 0.05, -6.0)
		_play(dialogue, Errands.decline_lines(errand_id), func(): then.call(false)))
	v.add_child(no)
	UiKit.fade_in(layer, UiKit.MOTION_BASE)
