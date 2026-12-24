extends Control
## 저녁 영업 (2일차부터). 하루 흐름은 DayFlow.
##   1. 문을 연다 (18:00). 특별 손님 몫 생선을 먼저 하나 빼 둔다
##   2. 보통 손님: 아이스박스 생선으로 알아서 구워 팔린다. 손님 줄이 하나씩 차오른다
##   3. 특별 손님(예약한 사람, 문 열고 첫 손님): 생선과 요리를 골라 세라에게 주문한다 (SpecialGuest). 별만큼 팁과 평판
##   4. 장부: 매출, 지출, 순이익, 평판. 밤 낚시, 마을 둘러보기, 집에 가서 자기 가운데 고른다
## 재료는 직접 낚은 생선만 쓴다. 생선이 모자라면 손님이 그냥 돌아간다.
## 그림: 식당 내부 저녁 DiningFloor.BG (오픈키친 빈 바탕 밤, 없으면 식당 외관을 어둡게 깐다)

const MAP_SCENE := "res://scenes/map/map.tscn"
const FISHING_SCENE := "res://scenes/fishing/fishing.tscn"
const GUEST_W := 300.0
const GUEST_H := 400.0

enum Step { INTRO, REGULARS, SPECIAL_TALK, COOK, SPECIAL_DONE, LEDGER }

var step := Step.INTRO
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
var _decor_list: GridContainer
var _decor_tabs := {} # 종류 → 탭 단추
var _decor_kind := "sign"
var _decor_scroll: ScrollContainer
var _decor_money: Label
const DECOR_KIND_NAMES := {"chair": "의자", "sign": "간판", "light": "줄전구", "bar": "소품", "wall": "벽", "plant": "화분"}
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
var _wish_row: HBoxContainer # 맞힌 바람 칩 셋
var _ledger: Control
var _ledger_rows: VBoxContainer
var _ledger_detail: VBoxContainer
var _night_btn: Button
var _guest: GuestSD # 특별 손님 SD (대화창 오른쪽 위, 얼굴 그림 자리에 선다)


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
			GameState.note("손님 %d명이 생선구이랑 튀김을 다 먹고 갔다. 복자 사장님께 배운 튀김이 %d접시나 나갔다." % [r.served.size(), fried], 1)
		else:
			GameState.note("손님 %d명이 배부르게 먹고 갔다. 가게가 북적였다." % r.served.size(), 1)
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
	_cook_title.text = "%s %s" % [FishDB.get_fish(special_fish.id).name, ServicePlan.dish_name(_pick_dish)]
	var style := SpecialGuest.style_of(_pick_dish)
	UiKit.set_chip(_cook_step, "세라가 굽는 중" if style == "grill" else "세라가 만드는 중")
	var tool: Array = {"grill": ["kitchen/grill", "화로"], "fry": ["kitchen/fryer", "튀김솥"], "raw": ["kitchen/board", "도마"]}.get(style, ["kitchen/pot", "냄비"])
	_cook_art.set_art(tool[0], tool[1])
	_cook_hint.text = "세라가 칼을 잡았어요. 잠깐만 기다려요" if style == "raw" else "세라가 불 앞에 섰어요. 잠깐만 기다려요"
	_stars.hide()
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
	_cook_hint.text = {3: "딱 맞혔어요", 2: "거의 맞혔어요", 1: "아쉬워요"}.get(st, "")
	# 무엇을 맞혔는지 바람 셋을 하나씩 (말로만 듣던 힌트의 답이 여기서 보인다)
	for c in _wish_row.get_children():
		c.queue_free()
	for w in [["생선", sc.fish], ["요리", sc.style], ["상태", sc.trait]]:
		_wish_row.add_child(UiKit.info_chip("✓" if w[1] else "✗", w[0], "good" if w[1] else "bad"))
	UiKit.pop_in(_cook_panel)
	special_price = DiningLogic.dish_price_of(special_fish.id, special_fish.size, _pick_dish)
	special_tip = DayFlow.special_tip(special_price, st)
	GameState.earn(special_price + special_tip)
	_pay_dish_cost(1)
	var who := Orders.call_name(special.name)
	if st >= 3:
		GameState.note("%s %s 먹고 또 오겠다고 했다." % [Josa.attach(who, "이/가"), Josa.attach(_cook_title.text, "을/를")], 3)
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


func _process(_delta: float) -> void:
	if step == Step.REGULARS:
		_header.set_minutes(_floor.clock_minutes())


# ─── 장부와 밤 ──────────────────────────────────────

func _show_ledger() -> void:
	step = Step.LEDGER
	_floor.closed = true
	_cook_panel.hide()
	GameState.reputation += rep_change
	GameState.time_minutes = DayFlow.SHOP_CLOSE
	_header.refresh()
	Sound.play_sfx("coin")
	for c in _ledger_rows.get_children():
		c.queue_free()
	var profit := GameState.sales_today - GameState.spent_today
	# 1. 가장 큰 숫자 하나: 오늘 남은 돈
	_ledger_rows.add_child(UiKit.text("오늘 남은 돈", "label", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var big := UiKit.text(GameState.format_won(profit), "h1", UiKit.INK if profit >= 0 else UiKit.DANGER, HORIZONTAL_ALIGNMENT_CENTER)
	big.add_theme_font_size_override("font_size", 60)
	_ledger_rows.add_child(big)
	var sub := UiKit.text("번 돈 %s, 쓴 돈 %s" % [GameState.format_won(GameState.sales_today), GameState.format_won(GameState.spent_today)], "label", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_ledger_rows.add_child(sub)
	create_tween().tween_method(func(x: float): big.text = GameState.format_won(int(roundf(x / 100.0) * 100.0)) if absf(x - profit) > 1.0 else GameState.format_won(profit), 0.0, float(profit), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	# 2. 목표 별 셋: 별 아래에 그 목표
	var goals: Array = result.get("goals", [])
	if not goals.is_empty():
		var row := UiKit.hbox(UiKit.SPACE_SM)
		for i in goals.size():
			row.add_child(_goal_star(goals[i], 0.7 + i * 0.25))
		_ledger_rows.add_child(row)
		if goal_bonus > 0:
			_ledger_rows.add_child(UiKit.callout("별 셋을 모두 받아 %s을 더 벌었어요" % GameState.format_won(goal_bonus), "good", "★"))
	# 3. 식당 등급과 평판
	_ledger_rows.add_child(_grade_block())
	# 4. 알아 둘 것만 한 줄 (상하는 생선, 못 받은 손님)
	var old := GameState.spoiling_tonight().size() if not GameState.inventory.is_empty() else 0
	var lost := int(result.get("sold_out", 0)) + int(result.get("missed", 0))
	if old > 0:
		_ledger_rows.add_child(UiKit.callout("생선 %d마리가 오늘 밤 상해요" % old, "warn", "!"))
	elif lost > 0:
		_ledger_rows.add_child(UiKit.callout("생선이 모자라 손님 %d명을 못 받았어요" % lost, "warn", "!"))
	# 5. 나머지는 접어 둔다
	_fill_ledger_detail()
	_ledger.show()
	UiKit.fade_in(_ledger, 0.4)
	_night_btn.grab_focus()


func _go_night_fishing() -> void:
	GameState.time_minutes = DayFlow.FISHING_SLOTS[DayFlow.NIGHT][2] # 21:00
	GameState.current_location = "breakwater"
	UiKit.go_to(self, FISHING_SCENE, 0.8)


## 밤마을 둘러보기 (12-22 사용자: 영업이 끝나면 마을을 볼 수 없다). 지도에서 밤 낚시나 집으로 이어 간다
func _go_town() -> void:
	GameState.time_minutes = maxi(GameState.time_minutes, DayFlow.SHOP_CLOSE)
	GameState.current_location = "shop"
	UiKit.go_to(self, MAP_SCENE, 0.8)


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
	_cook_art = ArtSlot.make("kitchen/grill", "화로", Vector2(380, 210))
	art_box.add_child(_cook_art)
	_stars = UiKit.text("", "h1", UiKit.SUN, HORIZONTAL_ALIGNMENT_CENTER)
	_stars.add_theme_font_override("font", UiKit.font("bold"))
	_stars.hide()
	v.add_child(_stars)
	_wish_row = UiKit.hbox(UiKit.SPACE_SM)
	_wish_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_wish_row)
	_cook_hint = UiKit.paragraph("", "body", UiKit.INK_SOFT, 0.0, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_cook_hint)
	_cook_panel.hide()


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
	v.add_child(UiKit.text("%s 장부" % Calendar.text(GameState.day), "h2", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_ledger_rows = UiKit.vbox(UiKit.SPACE_MD)
	v.add_child(_ledger_rows)
	# 내역은 접어 둔다. 펴면 요약 대신 내역만 보여서 창이 화면을 넘지 않는다
	var dscroll := ScrollContainer.new()
	DragScroll.attach(dscroll)
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dscroll.custom_minimum_size = Vector2(0, 520)
	_ledger_detail = UiKit.vbox(UiKit.SPACE_SM)
	_ledger_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(_ledger_detail)
	# 내역이 짧으면 창도 짧게
	_ledger_detail.minimum_size_changed.connect(func(): dscroll.custom_minimum_size.y = clampf(_ledger_detail.get_combined_minimum_size().y, 120.0, 520.0))
	dscroll.hide()
	v.add_child(dscroll)
	var fold := UiKit.action("내역 보기", "secondary", true)
	fold.pressed.connect(func():
		dscroll.visible = not dscroll.visible
		_ledger_rows.visible = not dscroll.visible
		fold.text = "요약 보기" if dscroll.visible else "내역 보기"
		Sound.play_sfx("page", 0.05, -6.0))
	v.add_child(fold)
	var row := UiKit.hbox(UiKit.SPACE_MD)
	var sleep_btn := UiKit.action("집에 가서 자기", "secondary")
	sleep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sleep_btn.pressed.connect(_go_sleep)
	row.add_child(sleep_btn)
	var town_btn := UiKit.action("마을 둘러보기", "secondary")
	town_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	town_btn.pressed.connect(_go_town)
	row.add_child(town_btn)
	v.add_child(row)
	_night_btn = UiKit.action("밤 낚시 가기")
	_night_btn.pressed.connect(_go_night_fishing)
	v.add_child(_night_btn)
	var late := UiKit.text("밤 낚시를 가면 내일 8시에 일어나요", "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	late.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
	v.add_child(late)
	var row2 := UiKit.hbox(UiKit.SPACE_MD)
	var staff_btn := UiKit.action("알바 관리", "secondary", true)
	staff_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	staff_btn.pressed.connect(_open_staff)
	row2.add_child(staff_btn)
	var decor_btn := UiKit.action("가게 꾸미기", "secondary", true)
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
	_staff_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_staff_list = UiKit.vbox(UiKit.SPACE_SM)
	_staff_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_staff_list)
	var close := UiKit.action("닫기", "secondary")
	close.pressed.connect(func():
		_staff_panel.hide()
		if step == Step.LEDGER:
			_ledger.show()
		else:
			_fill_plan() # 문 열기 전 메뉴판에서 열었다
			_plan_panel.show())
	v.add_child(close)
	_staff_panel.hide()


var _staff_slots: Label
var _staff_scroll: ScrollContainer


func _open_staff() -> void:
	for c in _staff_list.get_children():
		c.queue_free()
	var slots := StaffDB.slots(GameState.reputation)
	var used := StaffDB.count(GameState.staff)
	var nx := StaffDB.next_slot_rep(GameState.reputation)
	_staff_slots.text = "알바 자리 %d/%d" % [used, slots] + (". 평판 %d이면 하나 늘어요" % nx if nx > 0 else "")
	for id in StaffDB.LIST:
		_staff_list.add_child(_staff_card(id, slots, used))
	_staff_scroll.custom_minimum_size.y = minf(StaffDB.LIST.size() * 133.0, 800.0)
	_ledger.hide()
	if _plan_panel:
		_plan_panel.hide()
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
		b = UiKit.action("고용하기", "mint", true)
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


## 가게 꾸미기 (12-22 다시 짬): 아래쪽 창이라 위로 가게가 그대로 보인다. 종류 탭을 고르고 카드를 누르면 바로 놓인다
func _build_decor_panel() -> void:
	_decor_panel = Control.new()
	_decor_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_decor_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_decor_panel)
	var panel := UiKit.paper_panel(20)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 10
	panel.offset_right = -10
	panel.offset_bottom = -12
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_decor_panel.add_child(panel)
	var v := UiKit.vbox(UiKit.SPACE_MD)
	panel.add_child(v)
	var head := UiKit.hbox(UiKit.SPACE_MD)
	head.add_child(UiKit.text("가게 꾸미기", "h2", UiKit.INK))
	head.add_child(UiKit.spacer())
	_decor_money = UiKit.text("", "title", UiKit.INK)
	head.add_child(_decor_money)
	var close := UiKit.action("닫기", "secondary", true)
	close.pressed.connect(func():
		_decor_panel.hide()
		_ledger.show())
	head.add_child(close)
	v.add_child(head)
	var track := UiKit.tab_track()
	var th := UiKit.hbox(UiKit.SPACE_XS)
	track.add_child(th)
	for kind in ShopDecor.SHOP_KINDS:
		var b := UiKit.tab_button(DECOR_KIND_NAMES[kind])
		b.custom_minimum_size.y = 52
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(func():
			_decor_kind = kind
			_open_decor())
		_decor_tabs[kind] = b
		th.add_child(b)
	v.add_child(track)
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	_decor_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_decor_list = GridContainer.new()
	_decor_list.columns = 3
	_decor_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_decor_list.add_theme_constant_override("h_separation", UiKit.SPACE_SM)
	_decor_list.add_theme_constant_override("v_separation", UiKit.SPACE_SM)
	scroll.add_child(_decor_list)
	_decor_panel.hide()


func _open_decor() -> void:
	for c in _decor_list.get_children():
		c.queue_free()
	_decor_money.text = GameState.format_won(GameState.money)
	for k in _decor_tabs:
		_decor_tabs[k].set_pressed_no_signal(k == _decor_kind)
	_decor_scroll.custom_minimum_size.y = 340.0 # 둘째 줄이 반쯤 보이는 높이. 탭을 바꿔도 창이 들썩이지 않게 늘 같다
	var now := ShopDecor.kind_item(GameState.shop_decor, _decor_kind)
	for id in ShopDecor.items_of(_decor_kind):
		_decor_list.add_child(_decor_card(id, id == now))
	_ledger.hide()
	if not _decor_panel.visible:
		_decor_panel.show()
		UiKit.fade_in(_decor_panel, 0.2)


## 물건 카드: 그림, 이름, 값(산 것은 "놓기", 놓인 것은 "놓여 있음"). 돈이 모자라면 흐리게
func _decor_card(id: String, on: bool) -> Button:
	var it := ShopDecor.item(id)
	var owned := ShopDecor.owns(GameState.owned_decor, id)
	var poor: bool = not owned and GameState.money < int(it.price)
	var v := UiKit.vbox(2)
	var b := _card_button(v, 188, on)
	b.disabled = on or poor
	var ic := UiKit.icon_rect(ShopDecor.art_of(id), 82)
	if ic == null:
		ic = TextureRect.new() # 그림이 없는 기본 물건
		ic.custom_minimum_size = Vector2(82, 82)
	v.add_child(ic)
	var nl := UiKit.text(it.name, "label", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	nl.add_theme_font_size_override("font_size", 19)
	v.add_child(nl)
	if float(it.get("comfort", 0.0)) > 0.0:
		var cl := UiKit.text("손님이 %d초 더 기다림" % int(it.comfort), "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		cl.add_theme_font_size_override("font_size", 16)
		v.add_child(cl)
	var state := "놓여 있음" if on else ("놓기" if owned else GameState.format_won(int(it.price)))
	v.add_child(UiKit.text(state, "title", UiKit.DANGER if poor else UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	b.pressed.connect((_place_decor if owned else _buy_decor).bind(_decor_kind, id))
	return b


## 누르는 카드 바탕: 안에 세로 줄(v)을 담는다. on이면 산호 테두리
func _card_button(v: VBoxContainer, h: float, on := false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, h)
	var n := UiKit.chunky(UiKit.PAPER, 20, 0, 4, UiKit.CORAL if on else UiKit.OUTLINE)
	var pr := UiKit.chunky(UiKit.PAPER_DEEP, 20, 0, 4, UiKit.CORAL if on else UiKit.OUTLINE)
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, n)
	for st in ["hover", "pressed"]:
		b.add_theme_stylebox_override(st, pr)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -10
	v.offset_top = 10
	v.offset_bottom = -12
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	return b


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


## 장부 설명 글자 (caption 15px는 폰에서 너무 작았다)
const LEDGER_NOTE_PX := 19


## 한 줄: 이름, 설명, 금액
func _row(key: String, note: String, amount: String, color: Color) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.SPACE_MD)
	h.add_child(UiKit.text(key, "label", UiKit.INK))
	var nl := UiKit.text(note, "caption", UiKit.INK_SOFT)
	nl.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(nl)
	if not amount.is_empty():
		h.add_child(UiKit.text(amount, "label", color))
	return h


## 목표 하나: 큰 별과 그 아래 목표 글. 이룬 별은 차례로 톡 튀어나온다
func _goal_star(g: Dictionary, delay: float) -> Control:
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := UiKit.text("★" if g.done else "☆", "h1", UiKit.GOLD if g.done else UiKit.INK_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	st.add_theme_font_size_override("font_size", 58)
	if g.done:
		st.add_theme_constant_override("outline_size", 10)
		st.add_theme_color_override("font_outline_color", UiKit.OUTLINE)
		st.scale = Vector2.ZERO
		st.resized.connect(func(): st.pivot_offset = st.size / 2.0)
		var tw := st.create_tween()
		tw.tween_interval(delay)
		tw.tween_callback(func(): Sound.play_sfx("good", 0.05, -8.0))
		tw.tween_property(st, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	v.add_child(st)
	var l := UiKit.text(g.text, "label", UiKit.INK if g.done else UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
	v.add_child(l)
	return v


## 식당 등급 (ShopGrade): 이름, 오늘 평판, 다음 등급까지 막대. 오르면 새로 열린 것
func _grade_block() -> Control:
	var up := ShopGrade.update(GameState)
	var grade := ShopGrade.current(GameState)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.box(UiKit.GOLD_SOFT if up > 0 else UiKit.PAPER_DEEP, 20, Color.TRANSPARENT, 0, 16))
	var v := UiKit.vbox(UiKit.SPACE_SM)
	box.add_child(v)
	var h := UiKit.hbox(UiKit.SPACE_SM)
	h.add_child(UiKit.text(("이제 %s!" if up > 0 else "%s") % ShopGrade.name_of(grade), "title", UiKit.INK))
	h.add_child(UiKit.spacer())
	h.add_child(UiKit.text("평판 %s%d" % ["+" if rep_change >= 0 else "", rep_change], "title", UiKit.INK if rep_change >= 0 else UiKit.DANGER))
	v.add_child(h)
	if up > 0:
		Sound.play_sfx("newfish")
		for t in ShopGrade.perks(up):
			var pl := UiKit.paragraph(t, "label", UiKit.INK)
			v.add_child(pl)
		return box
	var nx := ShopGrade.next_rep(grade)
	if nx > 0:
		var lo := int(ShopGrade.info(grade).rep)
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(0, 16)
		bar.draw.connect(func(): UiKit.draw_bar(bar, Rect2(Vector2.ZERO, bar.size), clampf(float(GameState.reputation - lo) / float(nx - lo), 0.0, 1.0), UiKit.SUN, false))
		v.add_child(bar)
		var nl := UiKit.text("다음 등급까지 평판 %d" % maxi(0, nx - GameState.reputation), "caption", UiKit.INK_SOFT)
		nl.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
		v.add_child(nl)
	return box


## 접어 둔 내역: 번 돈, 쓴 돈, 손님 이야기. 줄을 다 더하면 위의 번 돈과 쓴 돈이 된다
func _fill_ledger_detail() -> void:
	for c in _ledger_detail.get_children():
		c.queue_free()
	var all: Array = result.get("served", [])
	var tips := int(result.get("tips", 0))
	var food := int(result.get("sales", 0)) - tips
	var won := func(n: int, sign: String) -> String: return sign + GameState.format_won(n)
	_ledger_detail.add_child(UiKit.section("번 돈"))
	_ledger_detail.add_child(_row("음식값", "손님 %d명" % all.size(), won.call(food, "+"), UiKit.INK))
	_ledger_detail.add_child(_row("팁", "", won.call(tips, "+"), UiKit.INK))
	if special_price > 0:
		_ledger_detail.add_child(_row(Orders.call_name(special.name), "%s, 팁 %s" % [ServicePlan.dish_name(_pick_dish), GameState.format_won(special_tip)], won.call(special_price + special_tip, "+"), UiKit.INK))
	if goal_bonus > 0:
		_ledger_detail.add_child(_row("목표 보너스", "", won.call(goal_bonus, "+"), UiKit.INK))
	var day_in := GameState.sales_today - food - tips - special_price - special_tip - goal_bonus
	if day_in > 0:
		_ledger_detail.add_child(_row("낮에 번 돈", "", won.call(day_in, "+"), UiKit.INK))
	_ledger_detail.add_child(UiKit.section("쓴 돈"))
	if dish_cost_paid > 0:
		_ledger_detail.add_child(_row("재료비", "%d접시" % (dish_cost_paid / DayFlow.DISH_COST), won.call(dish_cost_paid, "-"), UiKit.DANGER))
	if wage_paid > 0:
		var names := PackedStringArray()
		for id in GameState.staff.values():
			names.append(StaffDB.get_staff(id).name)
		_ledger_detail.add_child(_row("알바 일당", ", ".join(names), won.call(wage_paid, "-"), UiKit.DANGER))
	var day_out := GameState.spent_today - dish_cost_paid - wage_paid
	if day_out > 0:
		_ledger_detail.add_child(_row("낮에 쓴 돈", "", won.call(day_out, "-"), UiKit.DANGER))
	_ledger_detail.add_child(UiKit.section("오늘 손님"))
	for line in ServicePlan.ledger_lines(result):
		var lp := UiKit.paragraph(line, "caption", UiKit.INK)
		lp.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
		_ledger_detail.add_child(lp)
	if not GameState.inventory.is_empty():
		var sl := UiKit.paragraph("남은 생선 %d마리" % GameState.inventory.size(), "caption", UiKit.INK)
		sl.add_theme_font_size_override("font_size", LEDGER_NOTE_PX)
		_ledger_detail.add_child(sl)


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
		var panel := UiKit.paper_panel(22)
		panel.custom_minimum_size = Vector2(684, 0)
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
	var head := UiKit.hbox(UiKit.SPACE_MD)
	head.add_child(UiKit.text("오늘 메뉴판", "h1", UiKit.INK))
	head.add_child(UiKit.spacer())
	var auto := UiKit.action("알아서 고르기", "secondary", true)
	auto.pressed.connect(func():
		ServicePlan.auto_plan(GameState, plan)
		Sound.play_sfx("tap")
		_fill_plan())
	head.add_child(auto)
	_plan_body.add_child(head)
	var fc := ServicePlan.forecast(GameState)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	chips.add_child(UiKit.info_chip("", "올 손님 %d~%d명" % [fc.guests[0], fc.guests[1]]))
	chips.add_child(UiKit.info_chip("", "생선 %d마리" % fc.fish, "good" if int(fc.fish) >= int(fc.guests[1]) else ("warn" if int(fc.fish) >= int(fc.guests[0]) else "bad")))
	# 메뉴 가짓수 (식당 등급 상한, 구이 빼고)
	var cap := ShopGrade.menu_cap(ShopGrade.current(GameState))
	var kinds := ServicePlan.menu_kinds(plan, _today_fish_ids(), GameState.flags).size()
	chips.add_child(UiKit.info_chip("", "구이 말고 %d/%d가지" % [kinds, cap], "warn" if kinds >= cap else "ink"))
	if GameState.inventory.any(func(e): return DayFlow.too_pricey(e.id, e.size)):
		chips.add_child(UiKit.info_chip("", "회 찾는 손님 %d명쯤" % DayFlow.raw_guests(GameState.day)))
	_plan_body.add_child(chips)
	# 오늘 올 얼굴: 첫 손님(특별 손님)과 단골
	var faces := HFlowContainer.new()
	faces.add_theme_constant_override("h_separation", UiKit.SPACE_LG)
	faces.add_theme_constant_override("v_separation", UiKit.SPACE_SM)
	if not special.is_empty() and not special_fish.is_empty():
		faces.add_child(_face(special.name, "첫 손님, %s 챙겨 둠" % FishDB.get_fish(special_fish.id).name))
	for n in ServicePlan.regulars(GameState):
		faces.add_child(_face(n, "단골"))
	if faces.get_child_count() > 0:
		_plan_body.add_child(faces)
	var scroll := ScrollContainer.new()
	DragScroll.attach(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 8
	_plan_body.add_child(scroll)
	var rows := UiKit.vbox(UiKit.SPACE_MD)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var ids := _today_fish_ids()
	var grid := _plan_grid()
	for fid in ids:
		grid.add_child(_plan_card(plan, fid))
	rows.add_child(grid)
	_raised = _raised.filter(func(e): return GameState.inventory.has(e))
	var tank: Array = _raised + GameState.tank
	var tall := ceilf(ids.size() / 2.0) * (PLAN_CARD_H + 8.0)
	if not tank.is_empty():
		rows.add_child(UiKit.section("수조"))
		var tg := _plan_grid()
		for e in tank:
			tg.add_child(_tank_card(e, _raised.has(e)))
		rows.add_child(tg)
		tall += 50.0 + ceilf(tank.size() / 2.0) * (TANK_CARD_H + 8.0)
	# 넘치면 아래 카드가 반쯤 보이게 두어 더 있다는 걸 알린다
	scroll.custom_minimum_size = Vector2(0, clampf(tall, 200.0, 620.0))
	var go := UiKit.action("문 열기", "primary")
	go.pressed.connect(func():
		# 메뉴 가짓수를 넘는 요리는 구이로 (예전 메뉴판이 남아 있을 때)
		ServicePlan.enforce_cap(plan, GameState.inventory, GameState.flags, ShopGrade.menu_cap(ShopGrade.current(GameState)), GameState.day)
		_plan_panel.hide()
		_open_doors())
	# 오늘 메뉴와 손님을 보고 알바도 여기서 정한다 (일당은 마감 때 나간다)
	var foot := UiKit.hbox(UiKit.SPACE_MD)
	var crew := UiKit.action("알바 %d/%d" % [StaffDB.count(GameState.staff), StaffDB.slots(GameState.reputation)], "secondary")
	crew.pressed.connect(_open_staff)
	foot.add_child(crew)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(go)
	_plan_body.add_child(foot)


const PLAN_CARD_H := 224.0
## 요리 갈래마다 나오는 빠르기 (DiningLogic.STYLE_TIME). 보통인 구이, 튀김은 적지 않는다
const PACE_TEXT := {"raw": " · 금방 돼요", "soup": " · 오래 끓여요", "braise": " · 오래 졸여요"}
const TANK_CARD_H := 176.0


func _plan_grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", UiKit.SPACE_SM)
	g.add_theme_constant_override("v_separation", UiKit.SPACE_SM)
	return g


## 올 사람 하나: 얼굴, 부르는 이름, 한마디
func _face(who: String, note: String) -> Control:
	var h := UiKit.hbox(UiKit.SPACE_SM)
	h.add_child(UiKit.avatar(who, 52))
	var v := UiKit.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var n := UiKit.text(Orders.call_name(who), "label", UiKit.INK)
	n.add_theme_font_size_override("font_size", 19)
	v.add_child(n)
	var l := UiKit.text(note, "caption", UiKit.INK_SOFT)
	l.add_theme_font_size_override("font_size", 17)
	v.add_child(l)
	h.add_child(v)
	return h


## 오늘 메뉴판에 수조에서 올린 고기 (되돌릴 수 있게)
var _raised: Array = []


## 수조 고기 카드 (12-08 사용자: 수조에 있는 고기도 요리로 올릴 수 있게). 누르면 올리고, 올린 것은 다시 누르면 수조로
func _tank_card(e: Dictionary, raised: bool) -> Button:
	var v := UiKit.vbox(2)
	var b := _card_button(v, TANK_CARD_H, raised)
	var ic := UiKit.icon_rect("fish_" + e.id, 64)
	if ic:
		v.add_child(ic)
	v.add_child(UiKit.text("%s %.0fcm" % [FishDB.get_fish(e.id).name, e.size], "title", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var l := UiKit.text("눌러서 수조로 되돌리기" if raised else "눌러서 메뉴에 올리기", "caption", UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_size_override("font_size", 18)
	v.add_child(l)
	b.pressed.connect(func():
		if raised:
			if GameState.tank_put(e):
				_raised.erase(e)
		elif GameState.tank_take(e, true):
			_raised.append(GameState.inventory.back())
		Sound.play_sfx("tap")
		_fill_plan())
	return b


## 오늘 아이스박스 어종들 (메뉴 가짓수를 셀 때)
func _today_fish_ids() -> Array:
	var out := []
	for e in GameState.inventory:
		if not e.id in out:
			out.append(e.id)
	return out


## 메뉴판 카드 (12-22 다시 짬): 낼 요리가 크게, 그 위 구석에 생선과 마릿수. 카드 어디를 눌러도 요리를 고른다.
## 아직 안 골랐으면 점선 ? 칸 (11-26 사용자)
func _plan_card(plan: Dictionary, fid: String) -> Button:
	var list: Array = GameState.inventory.filter(func(x): return x.id == fid)
	var d := ServicePlan.dish_for(plan, fid, GameState.flags)
	var chosen: bool = plan.get("dishes", {}).has(fid)
	var v := UiKit.vbox(2)
	var b := _card_button(v, PLAN_CARD_H)
	var fish := UiKit.hbox(UiKit.SPACE_SM)
	fish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fi := UiKit.icon_rect("fish_" + fid, 34)
	if fi:
		fi.custom_minimum_size = Vector2(54, 34)
		fish.add_child(fi)
	var fl := UiKit.text("%s %d마리" % [FishDB.get_fish(fid).name, list.size()], "label", UiKit.INK)
	fl.add_theme_font_size_override("font_size", 20)
	fish.add_child(fl)
	v.add_child(fish)
	if chosen:
		var ic := UiKit.icon_rect("dish/" + DiningLogic.dish_art_id(fid, d), 100)
		if ic:
			v.add_child(ic)
	else:
		var slot := DashedSlot.make(Vector2(92, 92))
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(slot)
	v.add_child(UiKit.text(ServicePlan.dish_name(d) if chosen else "요리 고르기", "title", UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var note := _price_text(d, list)
	var bad := false
	if Menu.RECIPES.has(d) and not Menu.recipe(d).needs.is_empty():
		var n := Menu.plates(d, GameState.produce, GameState.seafood, Pantry.reserve_for(GameState))
		bad = n < list.size()
		note = "재료가 %d접시뿐" % n if bad else note
	note += str(PACE_TEXT.get(SpecialGuest.style_of(d), "")) if not bad else ""
	var pl := UiKit.text(note if chosen else "안 고르면 %s" % ServicePlan.dish_name(d), "label", UiKit.DANGER if bad and chosen else UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	pl.add_theme_font_size_override("font_size", 19)
	v.add_child(pl)
	b.pressed.connect(_open_dish_picker.bind(plan, fid))
	return b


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
			why = "오늘 메뉴가 꽉 찼어요 · 구이 말고 %d가지까지 (등급이 오르면 늘어요)" % cap
		items.append({"id": d, "tab": SpecialGuest.style_of(d), "art": "dish/" + DiningLogic.dish_art_id(fid, d),
			"title": ServicePlan.dish_name(d), "sub": _dish_note(d, list), "ok": ok, "why": why})
	var cur: String = plan.get("dishes", {}).get(fid, "")
	ChoicePicker.open(self, "%s 요리" % FishDB.get_fish(fid).name, items, ChoicePicker.DISH_TABS, cur, func(d):
		if not plan.has("dishes"):
			plan["dishes"] = {}
		plan.dishes[fid] = d
		_fill_plan())


## "5,000원", 크기가 다르면 "4,000원~6,000원"
func _price_text(d: String, list: Array) -> String:
	var lo := 1 << 30
	var hi := 0
	for e in list:
		var ok: bool = not Menu.RECIPES.has(d) or Menu.fits(d, e, GameState.day)
		var p := DiningLogic.dish_price_of(e.id, e.size, d if ok else "grill")
		lo = mini(lo, p)
		hi = maxi(hi, p)
	return GameState.format_won(hi) if lo == hi else "%s~%s" % [GameState.format_won(lo), GameState.format_won(hi)]


## "5,000원 · 무 1 (3접시)"
func _dish_note(d: String, list: Array) -> String:
	var t: String = _price_text(d, list) + str(PACE_TEXT.get(SpecialGuest.style_of(d), ""))
	if Menu.RECIPES.has(d):
		if Menu.recipe(d).get("fresh", false):
			t += " · 오늘 잡은 것만"
		if not Menu.recipe(d).needs.is_empty():
			var n := Menu.plates(d, GameState.produce, GameState.seafood, Pantry.reserve_for(GameState))
			t += " · %s (%s)" % [Menu.needs_text(d), "%d접시 됨" % n if n > 0 else "재료 없음"]
	return t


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
	_serve_body.add_child(UiKit.text("%s 낼 한 상" % Friends.to(special.name), "h2", UiKit.INK))
	# 바람 셋: 무엇에 대한 말인지 이름표를 붙인다. 답은 음식을 낸 뒤에 (_special_served)
	for i in _want.hints.size():
		var hr := UiKit.hbox(UiKit.SPACE_MD)
		hr.add_child(UiKit.badge(["생선", "요리", "상태"][i], UiKit.GOLD_SOFT, UiKit.INK))
		var hl := UiKit.paragraph(_want.hints[i], "body", UiKit.INK)
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.add_child(hl)
		_serve_body.add_child(hr)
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
	var dcol := _serve_slot("요리", ServicePlan.dish_name(_pick_dish) if not _pick_dish.is_empty() else "눌러서 고르기", _price_text(_pick_dish, [special_fish]) if not _pick_dish.is_empty() else "")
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
