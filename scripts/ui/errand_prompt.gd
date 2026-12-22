class_name ErrandPrompt
extends RefCounted
## 부탁 창: 부탁하는 말을 듣고 나서 "도와줄게요" / "다음에요"를 고른다 (11-29 사용자: 들어가면 수락, 거절).
## 마을 사람 이야기는 모두 이 창으로 받는다 (12-22 사용자: 퀘스트마다 받는 형식이 다르다).
## 쓰는 곳: 마을 사람 부탁(Errands), 순덕 할머니 부탁(Coop), 개인 이야기(Story의 offer). 메인 이야기는 저절로 이어진다


## dialogue로 부탁을 들려주고 고르는 창을 host 위에 띄운다. 끝나면 then(받았는지)를 부른다
static func ask(host: Control, dialogue: DialogueBox, errand_id: String, then: Callable) -> void:
	var info := {"title": str(Errands.get_errand(errand_id).title), "need": Errands.need_text(errand_id),
		"reward": "%s과 친밀도" % GameState.format_won(Errands.reward_of(errand_id))}
	_play(dialogue, Errands.request_lines(errand_id), func(): choose(host, info,
		func():
			Errands.take(GameState, errand_id)
			_play(dialogue, Errands.accept_lines(errand_id), func(): then.call(true)),
		func(): _play(dialogue, Errands.decline_lines(errand_id), func(): then.call(false))))


static func _play(dialogue: DialogueBox, lines: Array, after: Callable) -> void:
	for c in dialogue.finished.get_connections():
		if c.flags & Object.CONNECT_ONE_SHOT:
			dialogue.finished.disconnect(c.callable)
	dialogue.finished.connect(after, CONNECT_ONE_SHOT)
	dialogue.play(lines)


## 고르는 창만. info: {"title", "need": 할 일, "reward": 보상}
static func choose(host: Control, info: Dictionary, on_yes: Callable, on_no: Callable) -> void:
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
	v.add_child(UiKit.text(str(info.title), "h2", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiKit.callout("%s\n보상 %s" % [info.need, info.reward], "info", "?"))
	var yes := UiKit.action("도와줄게요", "primary")
	yes.pressed.connect(func():
		layer.queue_free()
		Sound.play_sfx("tap")
		on_yes.call())
	v.add_child(yes)
	var no := UiKit.action("다음에요", "secondary")
	no.pressed.connect(func():
		layer.queue_free()
		Sound.play_sfx("tap", 0.05, -6.0)
		on_no.call())
	v.add_child(no)
	UiKit.fade_in(layer, UiKit.MOTION_BASE)
