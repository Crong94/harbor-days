extends PlaceScene
## 마을회관. 게시판에 붙은 마을 의뢰를 보고, 가진 물건을 맡겨 의뢰를 들어준다. 규칙은 Board, 화면 바탕은 PlaceScene
## 그림: 회관 안 bg_hall, 이장 일러스트 portrait/taesik

const GREETINGS := [
	"오셨습니까. 오늘도 게시판 한번 봐 주세요.",
	"요새 게시판 종이가 덜 바래서 좋습니다. 다 {player} 사장님 덕이지요.",
	"맡겨 주시면 제가 저녁 전에 다 전해 드립니다.",
]
const THANKS := [
	"아이고 고맙습니다. 좋아하시겠네요.",
	"잘 받았습니다. 저녁 전에 바로 갖다드릴게요.",
]

func _ready() -> void:
	setup("hall", "정태식")
	say(GREETINGS.pick_random())
	_fill()
	GuideCard.show_once.call_deferred(self, "hall")


func _fill() -> void:
	clear_body()
	var posts := Board.open_on(GameState.day, GameState.flags)
	var head := UiKit.hbox(UiKit.SPACE_MD)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(UiKit.text("마을 게시판", "h2", UiKit.NOTE_INK))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.info_chip("", "쪽지 %d장" % posts.size(), "ink"))
	_body.add_child(head)
	if posts.is_empty():
		note("오늘은 붙은 의뢰가 없어요. 내일 또 와 봐요", "info")
	for p in posts:
		_body.add_child(_post_line(p))


## 쪽지 한 장: 물건 그림 · 누가, 쪽지 글, 가진 수와 남은 날 · 맡기기 단추(사례금)
func _post_line(p: Dictionary) -> PanelContainer:
	var row := UiKit.note_row()
	var h: HBoxContainer = row.get_child(0)
	var icon_id: String = ("fish_" if p.kind == "fish" else "crop_") + p.item
	if p.item == "egg":
		icon_id = "egg"
	var icon: Control = UiKit.icon_rect(icon_id, 50)
	if icon == null:
		icon = Control.new() # 그림이 없어도 글줄이 나란하게 자리만 둔다
	icon.custom_minimum_size = Vector2(84, 50)
	h.add_child(icon)
	var text := UiKit.vbox(-2)
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var who := UiKit.text(p.who, "title", UiKit.NOTE_INK)
	who.add_theme_font_size_override("font_size", 22)
	text.add_child(who)
	var body := UiKit.paragraph(GameState.line(p.text), "body", UiKit.NOTE_INK)
	body.add_theme_font_size_override("font_size", 20)
	text.add_child(body)
	var have := Board.have(p, GameState.inventory, GameState.produce)
	var left := Board.days_left(p, GameState.day)
	var info := UiKit.text("가진 것 %d/%d  ·  %s" % [mini(have, int(p.count)), int(p.count), "오늘까지" if left <= 0 else "%d일 남음" % (left + 1)], "body", UiKit.NOTE_INK_SOFT)
	info.add_theme_font_size_override("font_size", 18)
	text.add_child(info)
	h.add_child(text)
	var give := UiKit.game_button(GameState.format_won(int(p.reward)), UiKit.CORAL_DEEP)
	give.disabled = not Board.can_deliver(p, GameState.inventory, GameState.produce)
	give.pressed.connect(_deliver.bind(p))
	h.add_child(give)
	return row


func _deliver(p: Dictionary) -> void:
	var got := Board.deliver(p, GameState)
	if got <= 0:
		return
	Sound.play_sfx("coin")
	Haptics.play("tap")
	say(THANKS.pick_random(), "smile")
	_fill()
