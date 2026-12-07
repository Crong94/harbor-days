extends Control
## 저녁 영업 (2일차부터). 하루 흐름은 DayFlow.
##   1. 문을 연다 (18:00). 특별 손님 몫 생선을 먼저 하나 빼 둔다
##   2. 보통 손님: 아이스박스 생선으로 알아서 구워 팔린다. 손님 줄이 하나씩 차오른다
##   3. 특별 손님(오늘 주문서를 낸 마을 사람): 직접 간을 맞추고 굽는다 (CookingLogic). 별점만큼 값과 평판
##   4. 장부: 매출, 지출, 순이익, 평판. 밤 낚시를 갈지 집에 가서 잘지 고른다
## 재료는 직접 낚은 생선만 쓴다. 생선이 모자라면 손님이 그냥 돌아간다.
## 그림: 식당 내부 저녁 DiningFloor.BG (오픈키친 빈 바탕 밤, 없으면 식당 외관을 어둡게 깐다)

const MAP_SCENE := "res://scenes/map/map.tscn"
const FISHING_SCENE := "res://scenes/fishing/fishing.tscn"
const GUEST_W := 300.0
const GUEST_H := 400.0

enum Step { INTRO, REGULARS, SPECIAL_TALK, COOK, SPECIAL_DONE, LEDGER }

var step := Step.INTRO
var cook := CookingLogic.new()
var result := {} # 영업 판(DiningFloor) 결과 {served, missed, sales, angry, hearts}
var special := {} # {"name", "fish"}
var special_fish := {} # 특별 손님에게 낼 생선 {"id", "size"}
var special_price := 0 # 특별 손님 음식값
var special_tip := 0 # 특별 손님 팁
var wage_paid := 0 # 오늘 알바 일당
var dish_cost_paid := 0 # 오늘 재료비 (낸 접시 수 × DayFlow.DISH_COST)
var _staff_panel: Control
var _staff_list: VBoxContainer
var _decor_panel: Control
var _decor_list: VBoxContainer
var _decor_money: Label
const DECOR_KIND_NAMES := {"table": "바 (가게 한가운데 U자 바)", "chair": "의자 (편할수록 손님이 오래 기다려요)",
	"stove": "화구", "hood": "후드", "tool": "조리대 도구", "shelf": "뒷벽 선반", "lamp": "천장 등", "sign": "간판", "light": "줄전구",
	"bar": "바 위 소품", "wall": "벽 장식", "plant": "화분"}
var rep_change := 0
var stars := 0 # 오늘 목표 별 (ServiceGoals)
var goal_bonus := 0 # 목표 셋 다 이룬 보너스

var _header: GameHeader
var _dialogue: DialogueBox
var _floor: DiningFloor # 보통 손님 영업 판 (앉아서 주문, 자동 조리, 들고 가서 서빙)
var _cook_panel: PanelContainer
var _cook_title: Label
var _cook_step: PanelContainer
var _cook_art: ArtSlot
var _cook_hint: Label
var _stars: Label
var _gauge: Control
var _ledger: Control
var _ledger_rows: VBoxContainer
var _night_btn: Button
var _guest: GuestSD # 특별 손님 SD (대화창 오른쪽 위, 얼굴 그림 자리에 선다)
var _held := false
var _sizzle := 0.0
var _recipe := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := ColorRect.new()
	base.color = Color("1e1826")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)
	var has_inside := ArtSlot.has_art(DiningFloor.BG)
	var bg := UiKit.cover_art(DiningFloor.BG if has_inside else "bg_shop_front")
	if bg:
		if not has_inside:
			bg.modulate = Color(0.62, 0.55, 0.72) # 외관을 저녁빛으로 눌러 임시 배경으로
		else:
			bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED # 영업 판(DiningFloor.floor_rect)과 같이 화면 안에 다 들어오게
		add_child(bg)
	add_child(UiKit.shade([[0.0, 0.45], [0.12, 0.0], [0.86, 0.0], [1.0, 0.4]], Color("1a1410")))

	if str(GameState.staff.get("kitchen", "")) == "sera":
		GameState.staff.erase("kitchen") # 예전 저장의 주방 알바 자리 (세라는 이제 요리사. 주방 보조 자리는 은비)
	GameState.time_minutes = maxi(GameState.time_minutes, DayFlow.SHOP_OPEN)
	GameState.opened_today = true
	GameState.current_location = "shop"
	_header = GameHeader.new()
	add_child(_header)

	_floor = DiningFloor.new()
	add_child(_floor)
	_floor.finished.connect(_on_floor_finished)
	_floor.prepare() # 대사가 나오는 동안에도 바와 의자, 요리사가 보인다
	_build_cook_panel()
	_build_ledger()
	_guest = GuestSD.new()
	_guest.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_guest.offset_left = -GUEST_W - 4
	_guest.offset_right = -4
	_guest.offset_top = -DialogueBox.BOTTOM - DialogueBox.HEIGHT - GUEST_H + 26
	_guest.offset_bottom = -DialogueBox.BOTTOM - DialogueBox.HEIGHT + 26
	_guest.hide()
	add_child(_guest)
	_dialogue = DialogueBox.new()
	add_child(_dialogue)
	_dialogue.finished.connect(_on_dialogue_finished)

	_reserve_special()
	Sound.play_bgm("town")
	UiKit.fade_in(self, 0.6)
	var n := GameState.inventory.size() + (1 if not special_fish.is_empty() else 0)
	var lines := [{"speaker": "", "text": "저녁 여섯 시. {shop} 문을 열었다."}]
	if not GameState.has_flag("sera_first_shift"):
		# 세라와 처음 여는 저녁 장사 (Story.SERA_FIRST_SHIFT). 세라는 첫날 아침에 만났다 (first_guest)
		lines.append_array(Story.SERA_FIRST_SHIFT)
		GameState.flags["sera_first_shift"] = true
		GameState.flags["sera_joined"] = true
	var live := GameState.tank.size()
	if n == 0 and live == 0:
		lines.append({"speaker": "{player}", "text": "아이스박스가 텅 비었네. 오늘은 팔 게 없다."})
	elif live > 0:
		lines.append({"speaker": "{player}", "text": "아이스박스에 생선 %d마리, 수조에 활어 %d마리. 오늘도 잘 팔려야 할 텐데." % [n, live]})
	else:
		lines.append({"speaker": "{player}", "text": "아이스박스에 생선 %d마리. 오늘도 잘 팔려야 할 텐데." % n})
	_dialogue.play(lines)


## 특별 손님 몫을 먼저 빼 둔다. 아이스박스와 수조에서 찾는 생선, 바라는 상태·크기에 맞는 것을 앞세운다 (12-08 수조 고기도)
func _reserve_special() -> void:
	special = DayFlow.special_guest(GameState.day, GameState.flags)
	var pool: Array = GameState.inventory + GameState.tank
	if special.is_empty() or pool.is_empty():
		return
	var w: Dictionary = special.get("want", {})
	var cheap := pool.any(func(x): return not DayFlow.too_pricey(x.id, x.size))
	var best := {}
	var best_rank := -INF
	for e in pool:
		var rank := FishDB.value_of(e.id, e.size) / 1000000.0
		if e.id == special.fish:
			rank += 4.0
			if not w.is_empty() and SpecialGuest.trait_ok(w.trait, e, GameState.day):
				rank += 2.0
		elif cheap and DayFlow.too_pricey(e.id, e.size):
			rank -= 1.0 # 비싼 생선은 회로 제값을 받게 남긴다
		if rank > best_rank:
			best_rank = rank
			best = e
	special_fish = best
	_out_of_pool(best)


## 그 생선을 있던 곳(수조면 수조, 아니면 아이스박스)에서 뺀다 / 되돌린다
func _out_of_pool(e: Dictionary) -> void:
	if e.get("alive", false):
		GameState.tank.erase(e)
	else:
		GameState.inventory.erase(e)


func _back_to_pool(e: Dictionary) -> void:
	if e.get("alive", false):
		GameState.tank.append(e)
	else:
		GameState.inventory.append(e)


# ─── 진행 ───────────────────────────────────────────

func _on_dialogue_finished() -> void:
	match step:
		Step.INTRO:
			if GameState.inventory.is_empty() and GameState.tank.is_empty():
				_open_doors()
			else:
				_open_plan() # 영업 전 오늘 메뉴판 (ServicePlan)
		Step.SPECIAL_TALK:
			_open_serve()
		Step.SPECIAL_DONE:
			_guest_leaves()
			_cook_panel.hide()
			# 특별 손님을 먼저 대접하고 나서 보통 손님을 받는다 (11-26)
			var tw := create_tween()
			tw.tween_interval(0.5)
			tw.tween_callback(_serve_regulars)


## 문을 연다. 특별 손님이 오는 날은 그 손님이 첫 손님이다.
## (11-26 사용자: 특별 손님 주려고 잡아 온 고기가 맨 마지막에 오는 바람에 다른 손님에게 나간다.
##  예전에는 보통 손님 영업이 끝난 뒤에 와서 고를 고기가 남아 있지 않았다)
func _open_doors() -> void:
	if not special.is_empty() and not special_fish.is_empty():
		_special_arrives()
	else:
		_serve_regulars()


## 보통 손님 영업: 손님이 앉아 주문하면 화로가 알아서 굽고, 주인공이 들고 가서 낸다 (DiningFloor)
## 생선은 GameState.inventory에서 바로 빠진다 (특별 손님 몫은 미리 빼 둠)
func _serve_regulars() -> void:
	step = Step.REGULARS
	_floor.start(GameState.day, GameState.inventory)


func _on_floor_finished(r: Dictionary) -> void:
	result = r
	wage_paid = StaffDB.wages(GameState.staff)
	if wage_paid > 0:
		GameState.spend(wage_paid)
	GameState.earn(int(r.sales))
	_pay_dish_cost(r.served.size())
	# 알바는 일한 날이 쌓이면 솜씨가 오른다 (StaffDB.level)
	for id in GameState.staff.values():
		if StaffDB.LIST.has(id):
			GameState.staff_days[id] = int(GameState.staff_days.get(id, 0)) + 1
	# 오늘 목표 별 (ServiceGoals): 별마다 평판, 셋 다면 보너스
	stars = int(r.get("stars", 0))
	rep_change += stars * ServiceGoals.REP
	if stars >= 3 and r.get("goals", []).size() >= 3:
		goal_bonus = ServiceGoals.ALL_BONUS
		GameState.earn(goal_bonus)
	# 이번 주 도전 (WeekGoals)
	WeekGoals.add(GameState, "hearts", int(r.get("hearts", 0)))
	WeekGoals.best(GameState, "combo", int(r.get("best_combo", 0)))
	for x in r.served:
		WeekGoals.add_dish(GameState, x.get("dish", "grill"))
	# 단골을 대접하면 더 친해진다 (ServicePlan regular)
	for x in r.served:
		if x.get("kind", "") == "regular" and Friends.PEOPLE.has(x.guest):
			GameState.friendship[x.guest] = mini(int(GameState.friendship.get(x.guest, 0)) + int(ServicePlan.KINDS.regular.friend), Friends.HEART * Friends.MAX_HEARTS)
	rep_change += r.served.size() * DayFlow.REP_SERVED + int(r.missed) * DayFlow.REP_MISS + int(r.get("hearts", 0))
	if int(r.get("angry", 0)) > 0:
		GameState.note("손님 %d명이 기다리다 그냥 갔다. 다 구운 접시는 얼른 날라야지." % r.angry, 2)
	elif int(r.missed) > 0:
		GameState.note("생선이 모자라 손님 %d명이 그냥 돌아갔다. 내일은 더 잡아 와야지." % r.missed, 2)
	elif int(r.get("sold_out", 0)) > 0:
		GameState.note("생선이 다 팔려서 일찍 문을 닫았다. 손님 %d명은 못 받았다. 내일은 더 잡아 와야지." % r.sold_out, 2)
	elif r.served.size() >= DiningLogic.GUESTS_MIN:
		var fried: int = r.served.filter(func(x): return x.get("dish", "grill") == "fry").size()
		if fried > 0:
			GameState.note("손님 %d명이 생선구이랑 튀김을 다 먹고 갔다. 복자 할머니 튀김이 %d접시나 나갔다." % [r.served.size(), fried], 1)
		else:
			GameState.note("손님 %d명이 다 생선구이를 먹고 갔다. 가게가 북적였다." % r.served.size(), 1)
	_header.refresh()
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(_show_ledger) # 특별 손님은 문 열 때 먼저 받았다


func _special_arrives() -> void:
	if special.is_empty() or special_fish.is_empty():
		_serve_regulars()
		return
	step = Step.SPECIAL_TALK
	Sound.play_sfx("door")
	_guest_enters()
	var fname: String = FishDB.get_fish(special_fish.id).name
	var want_name: String = FishDB.get_fish(special.fish).name
	var wanted: bool = special_fish.id == special.fish
	# 아침 쪽지를 낸 사람이 VIP일 때만 "보내 준 것 잘 받았다"고 한다 (12-03 VIP 예약과 쪽지를 나눔)
	var sent: bool = GameState.order_done and GameState.today_order().get("customer", "") == special.name
	var ask := SpecialGuest.ask(special.name, want_name, sent, wanted)
	# 사흘 전에 말해 둔 바람 (Vip). 손님이 다시 짚어 준다
	_want = special.get("want", {})
	if _want.is_empty():
		_want = SpecialGuest.want(GameState.day, special.name, special.fish, ("windy" if SeaDay.of(GameState.day).windy else SeaDay.of(GameState.day).weather), SpecialGuest.styles_ok(GameState.flags, special.fish))
	var talk := [
		{"speaker": "", "text": "문에 단 종이 딸랑 울렸다. %s다." % Orders.call_name(special.name)},
		{"speaker": special.name, "text": ask},
	]
	for h in _want.hints.slice(1):
		talk.append({"speaker": special.name, "text": h})
	talk.append({"speaker": "최세라", "text": "사장님, 뭘로 해 드릴지 골라 줘요. 저는 불 앞에 있을게요."})
	_dialogue.play(talk)


## 특별 손님 한 접시는 세라가 굽는다 (11-19 사용자: 주인공은 요리에 소질이 없다). 별은 주인공이 잡아 온 생선으로 정해진다:
## 기본 하나 + 손님이 원한 생선(또는 아침에 주문을 채워 보냄) + 오늘 잡은 싱싱한 생선
func _start_cooking() -> void:
	step = Step.COOK
	_recipe = Catalog.recipe(FishDB.get_fish(special_fish.id).get("grill", "bollak-gui"))
	_cook_title.text = "%s %s" % [FishDB.get_fish(special_fish.id).name, ServicePlan.dish_name(_pick_dish)]
	var style := SpecialGuest.style_of(_pick_dish)
	UiKit.set_chip(_cook_step, "세라가 굽는 중" if style == "grill" else "세라가 만드는 중")
	var tool: Array = {"grill": ["kitchen/grill", "화로"], "fry": ["kitchen/fryer", "튀김솥"], "raw": ["kitchen/board", "도마"]}.get(style, ["kitchen/pot", "냄비"])
	_cook_art.set_art(tool[0], tool[1])
	_cook_hint.text = "세라가 칼을 잡았어요. 잠깐만 기다려요" if style == "raw" else "세라가 불 앞에 섰어요. 잠깐만 기다려요"
	_stars.hide()
	_gauge.hide()
	_guest.hide()
	# 영업 판 위에서 세라가 화구에 올려 만드는 걸 보여 주고(말풍선 막대가 찬다), 다 되면 결과 창을 띄운다
	_floor.start_special_cook(special_fish.id, _pick_dish, SPECIAL_COOK_SEC)
	Sound.play_sfx("sizzle", 0.05, -6.0)
	var tw := create_tween()
	tw.tween_interval(SPECIAL_COOK_SEC + 0.5)
	tw.tween_callback(func():
		_floor.special_cook = {}
		_cook_panel.show()
		UiKit.fade_in(_cook_panel, 0.3)
		_special_served())


## 특별 손님 한 접시를 세라가 만드는 시간 (판 위에서 보여 준다)
const SPECIAL_COOK_SEC := 3.2


static func special_stars(wanted: bool, order_done: bool, fresh: bool) -> int:
	return 1 + int(wanted or order_done) + int(fresh)


func _on_phase_changed() -> void:
	match cook.phase:
		CookingLogic.Phase.GRILL:
			_held = false
			Sound.play_sfx("tap")
			Haptics.play("tap")
			_cook_hint.text = "노릇해 보이면 눌러서 세라에게 \"지금!\" 하고 알려요"
			UiKit.set_chip(_cook_step, "2 / 2 굽기 (세라)")
			_sizzle = 0.0
		CookingLogic.Phase.DONE:
			_held = false
			_special_served()


## 낸 접시만큼 재료비 (밥, 반찬, 가스)
func _pay_dish_cost(plates: int) -> void:
	if plates <= 0:
		return
	var c := plates * DayFlow.DISH_COST
	dish_cost_paid += c
	GameState.spend(c)


func _special_served() -> void:
	step = Step.SPECIAL_DONE
	var sc := SpecialGuest.score(_want, special_fish, _pick_dish, GameState.day)
	var st: int = sc.stars
	Sound.play_sfx("good" if st >= 3 else "okay")
	Haptics.play("catch" if st >= 3 else "hook")
	_cook_title.text = "%s %s" % [FishDB.get_fish(special_fish.id).name, ServicePlan.dish_name(_pick_dish)]
	_cook_art.set_art(Catalog.dish_art(DiningLogic.dish_art_id(special_fish.id, _pick_dish)), _cook_title.text)
	UiKit.set_chip(_cook_step, "완성")
	_stars.text = "★".repeat(st) + "☆".repeat(3 - st)
	_stars.show()
	_gauge.hide()
	_cook_hint.text = {3: "딱 맞혔어요", 2: "거의 맞혔어요", 1: "아쉬워요"}.get(st, "")
	UiKit.pop_in(_cook_panel)
	special_price = DiningLogic.dish_price_of(special_fish.id, special_fish.size, _pick_dish)
	special_tip = DayFlow.special_tip(special_price, st)
	GameState.earn(special_price + special_tip)
	_pay_dish_cost(1)
	var who := Orders.call_name(special.name)
	if st >= 3:
		GameState.note("%s 세라가 구운 생선을 먹고 또 오겠다고 했다." % Josa.attach(who, "이/가"), 3)
	elif st <= 1:
		GameState.note("%s 아쉬운 얼굴로 돌아갔다. 원하는 생선을 싱싱할 때 잡아 와야겠다." % Josa.attach(who, "이/가"), 2)
	rep_change += st
	_header.refresh()
	var react: Array = Orders.customer(special.name).get("react", ["잘 먹었어요.", "잘 먹었어요.", "잘 먹었어요."])
	# 손님 얼굴은 대화창 일러스트로 (별 셋이면 웃고, 하나면 곤란한 얼굴)
	var after := [{"speaker": special.name, "text": react[clampi(3 - st, 0, 2)], "face": "smile" if st >= 3 else ("sad" if st <= 1 else "normal")}]
	if sc.perfect:
		# 셋 다 맞히면 더 친해지고 사연을 한 토막 들려준다
		if Friends.PEOPLE.has(special.name):
			GameState.friendship[special.name] = mini(int(GameState.friendship.get(special.name, 0)) + SpecialGuest.PERFECT_FRIEND, Friends.HEART * Friends.MAX_HEARTS)
		var tale := SpecialGuest.next_tale(GameState.flags, special.name)
		if not tale.is_empty():
			after.append({"speaker": special.name, "text": tale})
			GameState.flags["tale_" + special.name] = int(GameState.flags.get("tale_" + special.name, 0)) + 1
			GameState.note("%s 옛날 얘기를 해 줬다." % Josa.attach(Orders.call_name(special.name), "이/가"), 4)
	after.append({"speaker": "최세라", "text": SpecialGuest.review(_want, sc)})
	after.append({"speaker": "", "text": "%s 음식값 %s에 팁 %s을 얹어 냈다." % [Josa.attach(Orders.call_name(special.name), "이/가"), GameState.format_won(special_price), GameState.format_won(special_tip)]})
	_dialogue.play(after)


## 특별 손님 SD: 시트가 있는 사람만 서고, 그동안은 대화창 얼굴 그림을 띄우지 않는다
func _guest_enters() -> void:
	var id := GuestSD.id_for(special.get("name", ""))
	if not GuestSD.has_sheet(id):
		return
	_guest.guest_id = id # SD는 띄우지 않는다. 말할 때 대화창 오른쪽 아래에 일러스트가 나온다 (11-23)


func _guest_leaves() -> void:
	if _guest.visible:
		var tw := _guest.create_tween()
		tw.tween_property(_guest, "modulate:a", 0.0, 0.3)
		tw.tween_callback(_guest.hide)


# ─── 입력 (굽기) ────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if true:
		return # 특별 손님도 세라가 굽는다 (11-19). 손으로 굽는 입력은 받지 않는다
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
	elif event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		pressed = event.pressed
	else:
		return
	get_viewport().set_input_as_handled()
	_held = pressed
	var before := cook.phase
	if pressed:
		cook.press()
	else:
		cook.release()
	if cook.phase != before:
		_on_phase_changed()


func _process(delta: float) -> void:
	if step == Step.REGULARS:
		_header.set_minutes(_floor.clock_minutes())
	if true:
		return # 손으로 굽는 판은 쓰지 않는다 (11-19)
	var before := cook.phase
	cook.update(delta, _held)
	if cook.phase != before:
		_on_phase_changed()
	if cook.phase == CookingLogic.Phase.GRILL:
		_sizzle -= delta
		if _sizzle <= 0.0:
			Sound.play_sfx("sizzle", 0.05, -8.0)
			_sizzle = 1.4
	_gauge.queue_redraw()


# ─── 장부와 밤 ──────────────────────────────────────

func _show_ledger() -> void:
	step = Step.LEDGER
	_cook_panel.hide()
	GameState.reputation += rep_change
	GameState.time_minutes = DayFlow.SHOP_CLOSE
	_header.refresh()
	Sound.play_sfx("coin")
	for c in _ledger_rows.get_children():
		c.queue_free()
	var served: int = result.get("served", []).size()
	var tips := int(result.get("tips", 0))
	var tipped: int = result.get("served", []).filter(func(x): return int(x.get("tip", 0)) > 0).size()
	_ledger_rows.add_child(_row("음식값", "보통 손님 %d명" % served, "+" + GameState.format_won(int(result.get("sales", 0)) - tips), UiKit.SEA))
	_ledger_rows.add_child(_row("팁", "만족한 손님 %d명" % tipped if tipped > 0 else "팁을 준 손님이 없어요", "+" + GameState.format_won(tips), UiKit.LEAF))
	for line in ServicePlan.ledger_lines(result):
		var lp := UiKit.paragraph(line, "caption", UiKit.INK_SOFT)
		lp.add_theme_font_size_override("font_size", LEDGER_NOTE_PX) # 폰에서도 읽히게 (11-23)
		_ledger_rows.add_child(lp)
	if special_price > 0:
		var note := "세라가 만든 %s" % ServicePlan.dish_name(_pick_dish)
		_ledger_rows.add_child(_row(special.name, note, "+" + GameState.format_won(special_price), UiKit.SEA))
		_ledger_rows.add_child(_row("%s 팁" % Orders.call_name(special.name), "", "+" + GameState.format_won(special_tip), UiKit.LEAF))
	var goals: Array = result.get("goals", [])
	if not goals.is_empty():
		var marks := "".join(PackedStringArray(goals.map(func(g): return "★" if g.done else "☆")))
		_ledger_rows.add_child(_row("오늘 목표", marks, ("+" + GameState.format_won(goal_bonus)) if goal_bonus > 0 else "", UiKit.GOLD_DARK))
		# 목표 내용은 장부 폭 전체를 쓰는 아랫줄에 (설명 칸에 넣으면 좁아서 목표 이름이 쪼개졌다)
		var got := goals.filter(func(g): return g.done).map(func(g): return g.text)
		var miss := goals.filter(func(g): return not g.done).map(func(g): return g.text)
		var parts := []
		if not got.is_empty():
			parts.append("이룬 목표: " + ", ".join(PackedStringArray(got)))
		if not miss.is_empty():
			parts.append("못 이룬 목표: " + ", ".join(PackedStringArray(miss)))
		var gp := UiKit.paragraph(" · ".join(PackedStringArray(parts)), "caption", UiKit.INK_SOFT)
		gp.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
		_ledger_rows.add_child(gp)
	var bc := int(result.get("best_combo", 0))
	if bc >= 2:
		_ledger_rows.add_child(_row("하트 잇기", "가장 길게 %d번 (팁에 포함)" % bc, "", UiKit.CORAL))
	if int(result.get("missed", 0)) > 0:
		_ledger_rows.add_child(_row("돌아간 손님", "%d명" % result.missed, "", UiKit.INK_MUTED))
	if int(result.get("sold_out", 0)) > 0:
		_ledger_rows.add_child(_row("재료 소진", "일찍 닫아서 받지 못한 손님 %d명" % result.sold_out, "", UiKit.INK_MUTED))
	if wage_paid > 0:
		var names := []
		for id in GameState.staff.values():
			names.append(StaffDB.get_staff(id).name)
		_ledger_rows.add_child(_row("알바 일당", ", ".join(PackedStringArray(names)), "-" + GameState.format_won(wage_paid), UiKit.DANGER))
	if dish_cost_paid > 0:
		_ledger_rows.add_child(_row("재료비", "밥, 반찬, 가스 %d접시" % (dish_cost_paid / DayFlow.DISH_COST), "-" + GameState.format_won(dish_cost_paid), UiKit.DANGER))
	_ledger_rows.add_child(_row("지출", "미끼, 장비, 알바, 재료비", ("-" if GameState.spent_today > 0 else "") + GameState.format_won(GameState.spent_today), UiKit.DANGER))
	_ledger_rows.add_child(UiKit.divider())
	_ledger_rows.add_child(_row("순이익", "", GameState.format_won(GameState.sales_today - GameState.spent_today), UiKit.INK, true))
	_ledger_rows.add_child(_row("평판", "", ("+%d" % rep_change) if rep_change >= 0 else str(rep_change), UiKit.CORAL if rep_change >= 0 else UiKit.DANGER))
	# 식당 등급 (ShopGrade, 12-07): 오르면 새로 열린 것을 한 줄로. 아니면 다음 등급까지 남은 평판
	var up := ShopGrade.update(GameState)
	var grade := ShopGrade.current(GameState)
	if up > 0:
		Sound.play_sfx("newfish")
		_ledger_rows.add_child(_row("등급 올라감", "★%d %s" % [up, ShopGrade.name_of(up)], "", UiKit.GOLD_DARK, true))
		var pp := UiKit.paragraph(" · ".join(PackedStringArray(ShopGrade.perks(up))), "caption", UiKit.INK_SOFT)
		pp.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
		_ledger_rows.add_child(pp)
	else:
		var nx := ShopGrade.next_rep(grade)
		_ledger_rows.add_child(_row("식당 등급", "★%d %s" % [grade, ShopGrade.name_of(grade)], "다음까지 %d" % maxi(0, nx - GameState.reputation) if nx > 0 else "", UiKit.GOLD_DARK))
	if not GameState.inventory.is_empty():
		var old := GameState.spoiling_tonight().size()
		var note := "남은 생선 %d마리는 내일 팔아요" % GameState.inventory.size()
		if old > 0:
			note = "남은 생선 %d마리 중 %d마리는 오늘 밤 상해요" % [GameState.inventory.size(), old]
		var sl := UiKit.text(note, "caption", UiKit.CORAL_DEEP if old > 0 else UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		sl.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
		_ledger_rows.add_child(sl)
	_ledger.show()
	UiKit.fade_in(_ledger, 0.4)
	_night_btn.grab_focus()


func _go_night_fishing() -> void:
	GameState.time_minutes = DayFlow.FISHING_SLOTS[DayFlow.NIGHT][2] # 21:00
	GameState.current_location = "breakwater"
	UiKit.go_to(self, FISHING_SCENE, 0.8)


func _go_sleep() -> void:
	GameState.current_location = "home"
	GameState.end_day()
	UiKit.go_to(self, MAP_SCENE, 0.8)


# ─── 화면 구성 ──────────────────────────────────────

func _build_cook_panel() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.offset_top = GameHeader.BOTTOM + 10
	holder.offset_bottom = -280
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_cook_panel = UiKit.paper_panel(28)
	UiKit.elevate(_cook_panel.get_theme_stylebox("panel"), 3)
	_cook_panel.custom_minimum_size = Vector2(640, 0)
	_cook_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_cook_panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cook_panel.add_child(v)
	var head := UiKit.hbox(UiKit.SPACE_MD)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cook_title = UiKit.text("", "h1", UiKit.INK)
	head.add_child(_cook_title)
	head.add_child(UiKit.spacer())
	_cook_step = UiKit.chip("", "", "", false)
	head.add_child(_cook_step)
	v.add_child(head)
	var art_box := PanelContainer.new()
	art_box.add_theme_stylebox_override("panel", UiKit.inset_box(UiKit.SPACE_LG, UiKit.RADIUS_LG))
	art_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(art_box)
	_cook_art = ArtSlot.make("kitchen/grill", "화로", Vector2(540, 300))
	art_box.add_child(_cook_art)
	_stars = UiKit.text("", "h1", UiKit.SUN, HORIZONTAL_ALIGNMENT_CENTER)
	_stars.add_theme_font_override("font", UiKit.font("bold"))
	_stars.hide()
	v.add_child(_stars)
	_gauge = Control.new()
	_gauge.custom_minimum_size = Vector2(0, 64)
	_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge.draw.connect(_draw_gauge)
	v.add_child(_gauge)
	_cook_hint = UiKit.paragraph("", "body", UiKit.INK_SOFT, 0.0, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_cook_hint)
	_cook_panel.hide()


## 판정 게이지. 간 맞추기는 뿌린 양만(감으로 친다), 굽기는 노릇한 구간을 보여 준다
func _draw_gauge() -> void:
	var font := UiKit.font("semibold")
	var r := Rect2(Vector2(0, 34), Vector2(_gauge.size.x, 24))
	if cook.phase == CookingLogic.Phase.SEASON:
		_gauge.draw_string(font, Vector2(0, 20), Catalog.flavor(cook.flavor).get("name", "간"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiKit.INK_SOFT)
		UiKit.draw_bar(_gauge, r, cook.amount, UiKit.SEA, false)
	else:
		_gauge.draw_string(font, Vector2(0, 20), "익은 정도", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiKit.INK_SOFT)
		var col := UiKit.CORAL if cook.doneness > CookingLogic.GRILL_GOOD.y else UiKit.WOOD
		UiKit.draw_bar(_gauge, r, cook.doneness, col, false, CookingLogic.GRILL_GOOD)


func _build_ledger() -> void:
	_ledger = Control.new()
	_ledger.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ledger)
	_ledger.add_child(UiKit.scrim())
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ledger.add_child(center)
	var panel := UiKit.paper_panel(32)
	UiKit.elevate(panel.get_theme_stylebox("panel"), 3)
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_LG)
	panel.add_child(v)
	v.add_child(UiKit.badge(Calendar.text(GameState.day) + " 저녁",UiKit.NAVY_DEEP, UiKit.FOAM))
	v.add_child(UiKit.text("오늘 장부", "h1", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_ledger_rows = UiKit.vbox(UiKit.SPACE_SM)
	v.add_child(_ledger_rows)
	v.add_child(UiKit.text("밤 낚시를 가면 내일은 늦잠을 자서 8시에 일어나요", "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var row := UiKit.hbox(UiKit.SPACE_MD)
	var sleep_btn := UiKit.action("집에 가서 자기", "secondary")
	sleep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sleep_btn.pressed.connect(_go_sleep)
	row.add_child(sleep_btn)
	_night_btn = UiKit.action("밤 낚시 가기")
	_night_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_night_btn.pressed.connect(_go_night_fishing)
	row.add_child(_night_btn)
	v.add_child(row)
	var row2 := UiKit.hbox(UiKit.SPACE_MD)
	var staff_btn := UiKit.action("알바 관리", "mint", true)
	staff_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	staff_btn.pressed.connect(_open_staff)
	row2.add_child(staff_btn)
	var decor_btn := UiKit.action("가게 꾸미기", "mint", true)
	decor_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	decor_btn.pressed.connect(_open_decor)
	row2.add_child(decor_btn)
	v.add_child(row2)
	_ledger.hide()
	_build_staff_panel()
	_build_decor_panel()


## 알바 관리 창 (12-01 다시 짬): 위에 자리 수, 아래 알바 카드 목록(끌어서 넘김).
## 카드: 얼굴, 이름과 역할, 지금 솜씨로 하는 일 한 줄, 일당과 다음 솜씨까지 남은 날, 뽑기/그만두게 하기(못 뽑으면 까닭)
func _build_staff_panel() -> void:
	_staff_panel = Control.new()
	_staff_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_staff_panel)
	_staff_panel.add_child(UiKit.scrim(0.6))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_staff_panel.add_child(center)
	var panel := UiKit.paper_panel(28)
	panel.custom_minimum_size = Vector2(660, 0)
	center.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	v.add_child(UiKit.text("알바 관리", "h1", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_staff_slots = UiKit.text("", "label", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_staff_slots)
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.custom_minimum_size = Vector2(0, 760)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_staff_list = UiKit.vbox(UiKit.SPACE_SM)
	_staff_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_staff_list)
	var close := UiKit.action("닫기", "secondary")
	close.pressed.connect(func(): _staff_panel.hide())
	v.add_child(close)
	_staff_panel.hide()


var _staff_slots: Label


func _open_staff() -> void:
	for c in _staff_list.get_children():
		c.queue_free()
	var slots := StaffDB.slots(GameState.reputation)
	var used := StaffDB.count(GameState.staff)
	var nx := StaffDB.next_slot_rep(GameState.reputation)
	_staff_slots.text = "알바 자리 %d/%d" % [used, slots] + (" · 평판 %d이 되면 자리가 하나 늘어요" % nx if nx > 0 else "")
	for id in StaffDB.LIST:
		_staff_list.add_child(_staff_card(id, slots, used))
	if not _staff_panel.visible:
		_staff_panel.show()
		UiKit.fade_in(_staff_panel, 0.2)


func _staff_card(id: String, slots: int, used: int) -> PanelContainer:
	var st: Dictionary = StaffDB.LIST[id]
	var hired := StaffDB.is_hired(GameState.staff, id)
	var days := int(GameState.staff_days.get(id, 0))
	var lv := StaffDB.level(days)
	var lock := StaffDB.lock_reason(GameState, id)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.chunky(UiKit.GOLD_SOFT if hired else UiKit.PAPER_DEEP, 20, UiKit.SPACE_MD, 4))
	var row := UiKit.hbox(UiKit.SPACE_MD)
	card.add_child(row)
	row.add_child(ArtSlot.make(st.portrait if ArtSlot.has_art(st.portrait) else st.art, st.name, Vector2(96, 96)))
	var info := UiKit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := UiKit.hbox(UiKit.SPACE_SM)
	head.add_child(UiKit.text(st.name, "title", UiKit.INK))
	head.add_child(UiKit.badge(StaffDB.ROLES[st.role], UiKit.SEA, UiKit.INK))
	info.add_child(head)
	var stars_t := "★".repeat(lv) + "☆".repeat(3 - lv)
	var eff := UiKit.text("%s  %s" % [stars_t, StaffDB.effect_text(id, lv)], "label", UiKit.INK)
	eff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(eff)
	var more := StaffDB.days_to_next(days)
	var sub := "일당 %s" % GameState.format_won(int(st.wage))
	if hired:
		sub += " · " + ("%d일 더 일하면 솜씨가 올라요" % more if more > 0 else "솜씨를 모두 익혔어요")
	var subl := UiKit.text(sub, "caption", UiKit.INK_SOFT)
	subl.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
	info.add_child(subl)
	row.add_child(info)
	var b: Button
	if hired:
		b = UiKit.action("그만두게\n하기", "secondary", true)
		b.pressed.connect(_toggle_staff.bind(id))
	elif not lock.is_empty():
		b = UiKit.action(lock, "secondary", true)
		b.disabled = true
	elif used >= slots:
		b = UiKit.action("자리가\n찼어요", "secondary", true)
		b.disabled = true
	else:
		b = UiKit.action("고용하기", "primary", true)
		b.pressed.connect(_toggle_staff.bind(id))
	b.custom_minimum_size = Vector2(150, 64)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(b)
	return card


func _toggle_staff(id: String) -> void:
	if StaffDB.is_hired(GameState.staff, id):
		StaffDB.fire(GameState.staff, id)
	else:
		StaffDB.hire(GameState.staff, id, StaffDB.slots(GameState.reputation))
	Sound.play_sfx("tap")
	_open_staff()
	if _floor:
		_floor.prepare() # 뒤에 보이는 가게에도 바로 선다


## 가게 꾸미기 창: 종류마다 물건을 사고, 고른 물건으로 그 종류 자리를 한 번에 바꾼다 (ShopDecor)
func _build_decor_panel() -> void:
	_decor_panel = Control.new()
	_decor_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_decor_panel)
	_decor_panel.add_child(UiKit.scrim(0.6))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_decor_panel.add_child(center)
	var panel := UiKit.paper_panel(28)
	panel.custom_minimum_size = Vector2(660, 0)
	center.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	v.add_child(UiKit.text("가게 꾸미기", "h1", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_decor_money = UiKit.text("", "label", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_decor_money)
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.custom_minimum_size = Vector2(0, 820)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_decor_list = UiKit.vbox(UiKit.SPACE_SM)
	_decor_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_decor_list)
	var close := UiKit.action("닫기", "secondary")
	close.pressed.connect(func(): _decor_panel.hide())
	v.add_child(close)
	_decor_panel.hide()


func _open_decor() -> void:
	for c in _decor_list.get_children():
		c.queue_free()
	_decor_money.text = "가진 돈 " + GameState.format_won(GameState.money)
	for kind in ShopDecor.SHOP_KINDS:
		_decor_list.add_child(UiKit.text(DECOR_KIND_NAMES[kind], "title", UiKit.INK))
		var now := ShopDecor.kind_item(GameState.shop_decor, kind)
		for id in ShopDecor.items_of(kind):
			var it := ShopDecor.item(id)
			var row := UiKit.hbox(UiKit.SPACE_MD)
			var pic := TextureRect.new()
			pic.custom_minimum_size = Vector2(76, 76)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var art := ShopDecor.art_of(id)
			if not art.is_empty() and ArtSlot.has_art(art):
				pic.texture = load(ArtSlot.art_path(art))
			row.add_child(pic)
			var info := UiKit.vbox(2)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(UiKit.text(it.name, "label", UiKit.INK))
			var note := "기본" if int(it.price) == 0 else GameState.format_won(int(it.price))
			if float(it.get("comfort", 0.0)) > 0.0:
				note += " · 손님이 %d초 더 기다려요" % int(it.comfort)
			info.add_child(UiKit.text(note, "caption", UiKit.INK_SOFT))
			row.add_child(info)
			var b: Button
			if id == now:
				b = UiKit.action("놓여 있음", "secondary", true)
				b.disabled = true
			elif ShopDecor.owns(GameState.owned_decor, id):
				b = UiKit.action("놓기", "primary", true)
				b.pressed.connect(_place_decor.bind(kind, id))
			else:
				b = UiKit.action("사기", "primary", true)
				b.disabled = GameState.money < int(it.price)
				b.pressed.connect(_buy_decor.bind(kind, id))
			row.add_child(b)
			_decor_list.add_child(row)
	if not _decor_panel.visible:
		_decor_panel.show()
		UiKit.fade_in(_decor_panel, 0.2)


## 사면 바로 그 종류 자리에 놓는다
func _buy_decor(kind: String, id: String) -> void:
	var cost := ShopDecor.buy(GameState.owned_decor, id, GameState.money)
	if cost < 0:
		return
	GameState.spend(cost)
	_place_decor(kind, id)


func _place_decor(kind: String, id: String) -> void:
	ShopDecor.place_all(GameState.shop_decor, GameState.owned_decor, kind, id)
	if _floor:
		_floor._load_decor() # 뒤에 보이는 가게에도 바로 놓인다
	Sound.play_sfx("tap")
	_open_decor()


## 한 줄: 이름, 설명, 금액
## 장부 설명 글자 (caption 15px는 폰에서 너무 작았다)
const LEDGER_NOTE_PX := 19


func _row(key: String, note: String, amount: String, color: Color, strong := false) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.SPACE_MD)
	h.add_child(UiKit.text(key, "title" if strong else "body", UiKit.INK))
	if not note.is_empty():
		var nl := UiKit.text(note, "caption", UiKit.INK_SOFT)
		nl.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(nl)
	h.add_child(UiKit.spacer())
	if not amount.is_empty():
		h.add_child(UiKit.text(amount, "h2" if strong else "title", color))
	return h


# ─── 영업 전 오늘 메뉴판 (ServicePlan, 11-19) ─────────────────

var _plan_panel: Control
var _plan_body: VBoxContainer


func _open_plan() -> void:
	step = Step.REGULARS
	if _plan_panel == null:
		_plan_panel = Control.new()
		_plan_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_plan_panel)
		_plan_panel.add_child(UiKit.scrim(0.5))
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_plan_panel.add_child(center)
		var panel := UiKit.paper_panel(28)
		panel.custom_minimum_size = Vector2(640, 0)
		center.add_child(panel)
		_plan_body = UiKit.vbox(UiKit.SPACE_MD)
		panel.add_child(_plan_body)
	_fill_plan()
	_plan_panel.show()
	UiKit.fade_in(_plan_panel, 0.3)


func _fill_plan() -> void:
	for c in _plan_body.get_children():
		c.queue_free()
	var plan := ServicePlan.plan_of(GameState)
	_plan_body.add_child(UiKit.text("오늘 메뉴판", "h1", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	# 11-26 정리: 예상 문단 대신 칩, 단골은 얼굴, 요령은 안내 상자 하나
	var fc := ServicePlan.forecast(GameState)
	var chips := HFlowContainer.new()
	chips.alignment = FlowContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	chips.add_child(UiKit.info_chip("", "손님 %d~%d명" % [fc.guests[0], fc.guests[1]]))
	chips.add_child(UiKit.info_chip("", "생선 %d마리" % fc.fish, "good" if int(fc.fish) >= int(fc.guests[0]) else "bad"))
	# 메뉴 가짓수 (식당 등급 상한, 구이 빼고)
	var cap := ShopGrade.menu_cap(ShopGrade.current(GameState))
	var kinds := ServicePlan.menu_kinds(plan, _today_fish_ids(), GameState.flags).size()
	chips.add_child(UiKit.info_chip("★", "메뉴 구이 + %d/%d" % [kinds, cap], "warn" if kinds >= cap else "good"))
	if GameState.inventory.any(func(e): return DayFlow.too_pricey(e.id, e.size)):
		chips.add_child(UiKit.info_chip("", "회 손님 약 %d명" % DayFlow.raw_guests(GameState.day), "warn"))
	_plan_body.add_child(chips)
	if not str(fc.note).is_empty():
		var nl := UiKit.paragraph(fc.note, "caption", UiKit.INK_SOFT, 0.0, HORIZONTAL_ALIGNMENT_CENTER)
		nl.add_theme_font_size_override("font_size", 16)
		_plan_body.add_child(nl)
	# 특별 손님 몫은 따로 빼 두었다. 문을 열면 그 손님이 먼저 온다
	if not special.is_empty() and not special_fish.is_empty():
		var sp := UiKit.callout("첫 손님 %s 몫으로 %s %.0fcm를 따로 두었어요" % [Orders.call_name(special.name), FishDB.get_fish(special_fish.id).name, special_fish.size], "warn", "★")
		_plan_body.add_child(sp)
	var regs := ServicePlan.regulars(GameState)
	if not regs.is_empty():
		var rr := UiKit.hbox(UiKit.SPACE_SM)
		rr.alignment = BoxContainer.ALIGNMENT_CENTER
		var rl := UiKit.text("올 것 같은 단골", "label", UiKit.INK_SOFT)
		rr.add_child(rl)
		for n in regs:
			rr.add_child(UiKit.avatar(n, 44))
			var cl := UiKit.text(Friends.person(n).get("call", n), "label", UiKit.INK)
			cl.add_theme_font_size_override("font_size", 17)
			rr.add_child(cl)
		_plan_body.add_child(rr)
	var head := UiKit.hbox(UiKit.SPACE_MD)
	head.add_child(UiKit.text("생선마다 낼 요리", "title", UiKit.INK))
	head.add_child(UiKit.spacer())
	var auto := UiKit.action("알아서 고르기", "mint", true)
	auto.pressed.connect(func():
		ServicePlan.auto_plan(GameState, plan)
		Sound.play_sfx("tap")
		_fill_plan())
	head.add_child(auto)
	_plan_body.add_child(head)
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 8
	_plan_body.add_child(scroll)
	var rows := UiKit.vbox(UiKit.SPACE_SM)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var seen := {}
	for e in GameState.inventory:
		if not seen.has(e.id):
			seen[e.id] = true
			rows.add_child(_plan_row(plan, e.id))
	if not _plan_pick.is_empty() and seen.has(_plan_pick):
		_fill_dish_picker(rows, plan)
	var tank_rows := _fill_tank_rows(rows)
	scroll.custom_minimum_size = Vector2(0, clampf((seen.size() + (ServicePlan.dish_options(_plan_pick, GameState.flags).size() if not _plan_pick.is_empty() else 0)) * 118.0 + tank_rows * 84.0 + (56.0 if tank_rows > 0 else 0.0), 118.0, 560.0))
	_plan_body.add_child(UiKit.callout("노릇할 때 바로 내면 팁을 받아요. 비싼 생선은 활어를 회로 내야 제값을 받아요", "tip", "✓"))
	var go := UiKit.action("문 열기", "primary")
	go.pressed.connect(func():
		# 메뉴 가짓수를 넘는 요리는 구이로 (예전 메뉴판이 남아 있을 때)
		ServicePlan.enforce_cap(plan, GameState.inventory, GameState.flags, ShopGrade.menu_cap(ShopGrade.current(GameState)), GameState.day)
		_plan_panel.hide()
		_open_doors())
	_plan_body.add_child(go)


## 오늘 메뉴판에 수조에서 올린 고기 (되돌릴 수 있게)
var _raised: Array = []


## 수조 칸 (12-08 사용자: 수조에 있는 고기도 요리로 올릴 수 있게). 수조 활어와 오늘 올린 고기를 한 줄씩. 줄 수를 돌려준다
func _fill_tank_rows(rows: VBoxContainer) -> int:
	_raised = _raised.filter(func(e): return GameState.inventory.has(e))
	if GameState.tank.is_empty() and _raised.is_empty():
		return 0
	var head := UiKit.hbox(UiKit.SPACE_SM)
	head.add_child(UiKit.text("수조", "title", UiKit.INK))
	var cnt := UiKit.text("활어 %d마리 · 올리면 오늘 메뉴에 들어가요" % GameState.tank.size(), "caption", UiKit.INK_SOFT)
	cnt.add_theme_font_size_override("font_size", 16)
	head.add_child(cnt)
	rows.add_child(head)
	for e in _raised:
		rows.add_child(_tank_row(e, true))
	for e in GameState.tank:
		rows.add_child(_tank_row(e, false))
	return _raised.size() + GameState.tank.size()


## 수조 고기 한 줄: [생선] 이름 크기 / 활어 ...... [올리기 | 수조로]
func _tank_row(e: Dictionary, raised: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.SEA, 0.12 if raised else 0.06), 16, Color(UiKit.SEA, 0.45), 1, 8))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := UiKit.hbox(UiKit.SPACE_MD)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	var ic := UiKit.icon_rect("fish_" + e.id, 44)
	if ic:
		ic.custom_minimum_size = Vector2(72, 44)
		h.add_child(ic)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := UiKit.text("%s %.0fcm" % [FishDB.get_fish(e.id).name, e.size], "title", UiKit.INK)
	t.add_theme_font_size_override("font_size", 19)
	v.add_child(t)
	var st := UiKit.text("메뉴에 올림 · 활어" if raised else "활어 · 수조", "caption", UiKit.SEA if not raised else UiKit.INK_SOFT)
	st.add_theme_font_size_override("font_size", 15)
	v.add_child(st)
	h.add_child(v)
	var b := UiKit.game_button("수조로" if raised else "올리기", UiKit.SKY if raised else UiKit.TEAL_BTN, Vector2(120, 64))
	b.pressed.connect(func():
		if raised:
			if GameState.tank_put(e):
				_raised.erase(e)
		elif GameState.tank_take(e, true):
			_raised.append(GameState.inventory.back())
		Sound.play_sfx("tap")
		_fill_plan())
	h.add_child(b)
	return card


## 메뉴판에서 요리를 고르는 중인 어종 (없으면 "")
var _plan_pick := ""


## 오늘 아이스박스 어종들 (메뉴 가짓수를 셀 때)
func _today_fish_ids() -> Array:
	var out := []
	for e in GameState.inventory:
		if not e.id in out:
			out.append(e.id)
	return out


## 생선 한 줄: 요리 그림, 이름과 마리 수, 지금 요리와 값. 누르면 아래에 요리 목록이 펼쳐진다
## 메뉴판 한 줄 (11-26 다시 짬. 사용자: 눌러서 바뀌는 방식 말고 점선 ? 칸을 누르면 고르게).
## [생선 그림] 이름 마릿수 / 요리와 값 ...... [요리 칸: 안 골랐으면 점선 ?, 고르면 요리 그림]
func _plan_row(plan: Dictionary, fid: String) -> Control:
	var list: Array = GameState.inventory.filter(func(x): return x.id == fid)
	var d := ServicePlan.dish_for(plan, fid, GameState.flags)
	var chosen: bool = plan.get("dishes", {}).has(fid)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.NOTE_DARK, 0.25), 16, Color(UiKit.NOTE_DARK, 0.5), 1, 10))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := UiKit.hbox(UiKit.SPACE_MD)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	var ic := UiKit.icon_rect("fish_" + fid, 56)
	if ic:
		ic.custom_minimum_size = Vector2(90, 56)
		h.add_child(ic)
	var v := UiKit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UiKit.text("%s %d마리" % [FishDB.get_fish(fid).name, list.size()], "title", UiKit.INK))
	var sub := "%s · %s" % [ServicePlan.dish_name(d), _dish_note(d, list)] if chosen else "눌러서 요리를 골라요 · 고르지 않으면 %s" % ServicePlan.dish_name(d)
	var sl := UiKit.paragraph(sub, "caption", UiKit.INK_SOFT if chosen else UiKit.CORAL_DEEP)
	sl.add_theme_font_size_override("font_size", 16)
	v.add_child(sl)
	h.add_child(v)
	var slot := DashedSlot.make(Vector2(92, 92))
	slot.set_art("dish/" + DiningLogic.dish_art_id(fid, d) if chosen else "")
	slot.pressed.connect(_open_dish_picker.bind(plan, fid))
	h.add_child(slot)
	return card


## 요리 고르기 창: 갈래 탭(구이, 회, 국물, 조림, 튀김) + 요리 카드
func _open_dish_picker(plan: Dictionary, fid: String) -> void:
	var list: Array = GameState.inventory.filter(func(x): return x.id == fid)
	var items: Array = []
	for d in ServicePlan.dish_options(fid, GameState.flags):
		var ok := true
		var why := ""
		if Menu.RECIPES.has(d) and not Menu.recipe(d).needs.is_empty() and Menu.plates(d, GameState.produce, GameState.seafood, Pantry.reserve_for(GameState)) <= 0:
			ok = false
			why = "재료 없음 · " + Menu.needs_text(d)
		var cap := ShopGrade.menu_cap(ShopGrade.current(GameState))
		if ok and not ServicePlan.fits_cap(plan, _today_fish_ids(), GameState.flags, fid, d, cap):
			ok = false
			why = "오늘 메뉴가 꽉 찼어요 · 구이 + %d가지 (등급이 오르면 늘어요)" % cap
		items.append({"id": d, "tab": SpecialGuest.style_of(d), "art": "dish/" + DiningLogic.dish_art_id(fid, d),
			"title": ServicePlan.dish_name(d), "sub": _dish_note(d, list), "ok": ok, "why": why})
	var cur: String = plan.get("dishes", {}).get(fid, "")
	ChoicePicker.open(self, "%s 요리" % FishDB.get_fish(fid).name, items, ChoicePicker.DISH_TABS, cur, func(d):
		if not plan.has("dishes"):
			plan["dishes"] = {}
		plan.dishes[fid] = d
		_fill_plan())


## 펼친 요리 목록 (그 어종 줄 바로 아래)
func _fill_dish_picker(rows: VBoxContainer, plan: Dictionary) -> void:
	var fid := _plan_pick
	var list: Array = GameState.inventory.filter(func(x): return x.id == fid)
	var at := 0
	for i in rows.get_child_count():
		if rows.get_child(i).get_meta("art", "") == "fish_" + fid:
			at = i + 1
	for d in ServicePlan.dish_options(fid, GameState.flags):
		var on: bool = ServicePlan.dish_for(plan, fid, GameState.flags) == d
		var line := _dish_line("dish/" + DiningLogic.dish_art_id(fid, d), ServicePlan.dish_name(d), _dish_note(d, list), "고름" if on else "고르기", not on,
			func():
				plan.dishes[fid] = d
				_plan_pick = ""
				Sound.play_sfx("tap")
				_fill_plan(), true)
		rows.add_child(line)
		rows.move_child(line, at)
		at += 1


## "5,000원 · 무 1 (3접시)"
func _dish_note(d: String, list: Array) -> String:
	var lo := 1 << 30
	var hi := 0
	for e in list:
		var ok: bool = not Menu.RECIPES.has(d) or Menu.fits(d, e, GameState.day)
		var p := DiningLogic.dish_price_of(e.id, e.size, d if ok else "grill")
		lo = mini(lo, p)
		hi = maxi(hi, p)
	var t := GameState.format_won(hi) if lo == hi else "%s~%s" % [GameState.format_won(lo), GameState.format_won(hi)]
	if Menu.RECIPES.has(d):
		if Menu.recipe(d).get("fresh", false):
			t += " · 오늘 잡은 것만"
		if not Menu.recipe(d).needs.is_empty():
			var n := Menu.plates(d, GameState.produce, GameState.seafood, Pantry.reserve_for(GameState))
			t += " · %s (%s)" % [Menu.needs_text(d), "%d접시 됨" % n if n > 0 else "재료 없음"]
	return t


func _dish_line(art: String, title: String, sub: String, btn: String, enabled: bool, on_press: Callable, inner := false) -> PanelContainer:
	var card := PanelContainer.new()
	card.set_meta("art", art)
	card.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.GOLD_SOFT, 0.55) if inner else Color(UiKit.NOTE_DARK, 0.25), 16, Color(UiKit.NOTE_DARK, 0.5), 1, 10))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := UiKit.hbox(UiKit.SPACE_MD)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(h)
	var ic := UiKit.icon_rect(art, 60)
	if ic:
		h.add_child(ic)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.text(title, "label", UiKit.INK))
	var sl := UiKit.paragraph(sub, "caption", UiKit.INK_SOFT)
	sl.add_theme_font_size_override("font_size", 17)
	v.add_child(sl)
	h.add_child(v)
	var b := UiKit.game_button(btn, UiKit.TEAL_BTN, Vector2(108, 50), 19)
	b.disabled = not enabled
	b.pressed.connect(on_press)
	h.add_child(b)
	return card


# ─── 알아맞히기 대접 고르기 (SpecialGuest, 11-19) ─────────────

var _want := {}
var _pick_dish := "grill"
var _serve_panel: Control
var _serve_body: VBoxContainer


## 특별 손님 칸 한 기둥: 작은 이름 / 칸 / 고른 것 / 작은 설명
func _serve_slot(label: String, title: String, sub: String) -> VBoxContainer:
	var v := UiKit.vbox(6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := UiKit.text(label, "label", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(l)
	var t := UiKit.text(title, "title", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_font_size_override("font_size", 21)
	v.add_child(t)
	var s := UiKit.text(sub, "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(s)
	return v


func _open_fish_picker() -> void:
	var items: Array = []
	var fishes := _fish_choices()
	for i in fishes.size():
		var e: Dictionary = fishes[i]
		items.append({"id": str(i), "tab": "", "art": "fish_" + e.id, "title": "%s %.0fcm" % [FishDB.get_fish(e.id).name, e.size],
			"sub": FishLine.stage(e, GameState.day).name + (" · 따로 빼 둔 것" if i == 0 else ""), "ok": true})
	ChoicePicker.open(self, "낼 생선", items, [], "0", func(id):
		var nx: Dictionary = fishes[int(id)]
		if nx != special_fish:
			_out_of_pool(nx)
			_back_to_pool(special_fish)
			special_fish = nx
		if not _pick_dish in _dish_choices():
			_pick_dish = ""
		_fill_serve())


func _open_serve_dish_picker() -> void:
	var items: Array = []
	var ok_list := _dish_choices()
	for d in ServicePlan.dish_options(special_fish.id, GameState.flags):
		var ok: bool = d in ok_list
		items.append({"id": d, "tab": SpecialGuest.style_of(d), "art": "dish/" + DiningLogic.dish_art_id(special_fish.id, d),
			"title": ServicePlan.dish_name(d), "sub": SpecialGuest.STYLES[SpecialGuest.style_of(d)].name, "ok": ok,
			"why": "재료가 없거나 싱싱하지 않아요" if not ok else ""})
	ChoicePicker.open(self, "%s 요리" % FishDB.get_fish(special_fish.id).name, items, ChoicePicker.DISH_TABS, _pick_dish, func(d):
		_pick_dish = d
		_fill_serve())


## 고를 수 있는 생선: 남겨 둔 한 마리, 수조의 활어, 아이스박스의 모든 생선 (크기와 상태도 손님이 바라는 것이다)
func _fish_choices() -> Array:
	var out := [special_fish]
	for e in GameState.tank:
		out.append(e)
	for e in GameState.inventory:
		out.append(e)
	return out


func _dish_choices() -> Array:
	return ServicePlan.dish_options(special_fish.id, GameState.flags).filter(func(d): return not Menu.RECIPES.has(d) or (Menu.fits(d, special_fish, GameState.day) and Menu.can_make(d, GameState.produce, GameState.seafood, Pantry.reserve_for(GameState))))


func _open_serve() -> void:
	_pick_dish = "" # 요리는 점선 ? 칸을 눌러 고른다 (11-26)
	if _serve_panel == null:
		_serve_panel = Control.new()
		_serve_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_serve_panel)
		_serve_panel.add_child(UiKit.scrim(0.45))
		var panel := UiKit.paper_panel(26)
		panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		panel.offset_left = 16
		panel.offset_right = -16
		panel.offset_bottom = -20
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_serve_panel.add_child(panel)
		_serve_body = UiKit.vbox(UiKit.SPACE_MD)
		panel.add_child(_serve_body)
	_fill_serve()
	_serve_panel.show()
	UiKit.fade_in(_serve_panel, 0.3)


func _fill_serve() -> void:
	for c in _serve_body.get_children():
		c.queue_free()
	var who := Orders.call_name(special.name)
	_serve_body.add_child(UiKit.text("%s 낼 한 상" % Friends.to(special.name), "h2", UiKit.INK))
	for h in _want.hints:
		var hl := UiKit.paragraph("\"%s\"" % h, "body", UiKit.INK_SOFT)
		_serve_body.add_child(hl)
	# 생선 칸과 요리 칸 (11-26: 눌러서 바꾸기 대신 칸을 눌러 고르기 창에서 고른다)
	var slots := UiKit.hbox(UiKit.SPACE_XL)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	var fcol := _serve_slot("생선", "%s %.0fcm" % [FishDB.get_fish(special_fish.id).name, special_fish.size], FishLine.stage(special_fish, GameState.day).name)
	var fslot := DashedSlot.make(Vector2(132, 132))
	fslot.set_art("fish_" + special_fish.id)
	fslot.pressed.connect(_open_fish_picker)
	fcol.add_child(fslot)
	fcol.move_child(fslot, 1)
	slots.add_child(fcol)
	var plus := UiKit.text("+", "h1", UiKit.INK_MUTED)
	slots.add_child(plus)
	var dcol := _serve_slot("요리", ServicePlan.dish_name(_pick_dish) if not _pick_dish.is_empty() else "눌러서 고르기", SpecialGuest.STYLES[SpecialGuest.style_of(_pick_dish)].name if not _pick_dish.is_empty() else "")
	var dslot := DashedSlot.make(Vector2(132, 132))
	dslot.set_art("dish/" + DiningLogic.dish_art_id(special_fish.id, _pick_dish) if not _pick_dish.is_empty() else "")
	dslot.pressed.connect(_open_serve_dish_picker)
	dcol.add_child(dslot)
	dcol.move_child(dslot, 1)
	slots.add_child(dcol)
	_serve_body.add_child(slots)
	var go := UiKit.action("세라에게 주문" if not _pick_dish.is_empty() else "요리를 골라요", "primary")
	go.disabled = _pick_dish.is_empty()
	go.pressed.connect(func():
		_serve_panel.hide()
		if Menu.RECIPES.has(_pick_dish):
			Menu.take(_pick_dish, GameState.produce, GameState.seafood)
		_start_cooking())
	_serve_body.add_child(go)
