extends SceneTree
## 헤드리스 테스트. 실행: godot --headless --path . --script res://tests/run_tests.gd

var _fail := 0
var _pass := 0


func _init() -> void:
	_test_josa()
	_test_format()
	_test_validation()
	_test_won()
	_test_fish_db()
	_test_fishing()
	_test_fishing_feel()
	_test_fun()
	_test_sea_day()
	_test_header()
	_test_locations()
	_test_gear()
	_test_realism()
	_test_brightness()
	_test_catalog()
	_test_cooking()
	_test_economy()
	_test_sound()
	_test_day_flow()
	_test_garden()
	_test_coop()
	_test_save()
	_test_shop_grade()
	_test_walk_town()
	_test_quest_view()
	_test_freshness()
	_test_month()
	_test_icebox()
	_test_market()
	_test_brief()
	_test_story()
	_test_fishing_depth()
	_test_journal()
	_test_fight_view()
	_test_fight_moves()
	_test_new_fish()
	_test_guest_sd()
	_test_dining()
	_test_shop_decor()
	_test_gear_help()
	_test_sides()
	_test_walkers()
	_test_flat()
	_test_kitchen()
	_test_serving_flow()
	_test_staff()
	_test_seated()
	_test_decor_shop()
	_test_sundeok_art()
	_test_bus()
	_test_board()
	_test_quests()
	_test_kits()
	_test_service_plan()
	_test_tide_times()
	_test_special_guest()
	_test_shop4()
	_test_spots()
	_test_dining_fun()
	_test_special_more()
	_test_ch3()
	_test_places()
	_test_1126()
	_test_pets()
	print("\n결과: %d 통과, %d 실패" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


func _eq(actual, expected, label: String) -> void:
	if actual == expected:
		_pass += 1
	else:
		_fail += 1
		print("실패 %s: 기대 [%s] / 실제 [%s]" % [label, expected, actual])


func _test_josa() -> void:
	var cases := [
		["준", "이/가", "준이"], ["한바다", "이/가", "한바다가"],
		["준", "은/는", "준은"], ["한바다", "은/는", "한바다는"],
		["준", "을/를", "준을"], ["한바다", "을/를", "한바다를"],
		["준", "아/야", "준아"], ["한바다", "아/야", "한바다야"],
		["물빛식당", "으로/로", "물빛식당으로"], ["한 접시", "으로/로", "한 접시로"],
		["갯마을", "으로/로", "갯마을로"], ["오늘의 식탁", "이/가", "오늘의 식탁이"],
		["Bob", "이/가", "Bob가"], ["7", "은/는", "7는"], ["", "이/가", "가"],
	]
	for c in cases:
		_eq(Josa.attach(c[0], c[1]), c[2], "attach %s+%s" % [c[0], c[1]])


func _test_format() -> void:
	var v := {"player": "한바다", "shop": "물빛식당"}
	_eq(Josa.format("{shop|이/가}라... 이름 좋네.", v), "물빛식당이라... 이름 좋네.", "format 1")
	_eq(Josa.format("{player|아/야}, {shop|으로/로} 가자", v), "한바다야, 물빛식당으로 가자", "format 2")
	_eq(Josa.format("{player} 씨", v), "한바다 씨", "format 3")
	_eq(Josa.format("{unknown} 그대로", v), "{unknown} 그대로", "format unknown")
	_eq(Josa.format("괄호 없음", v), "괄호 없음", "format plain")


func _test_validation() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(gs.validate_player_name(""), "", "빈 이름은 기본값 처리")
	_eq(gs.validate_player_name("한바다"), "", "정상 이름")
	_eq(gs.validate_player_name("Sea94"), "", "영문 숫자")
	_eq(gs.validate_player_name("일곱글자이름임"), "6자까지 쓸 수 있어요.", "길이 초과")
	_eq(gs.validate_player_name("한 바다"), "한글, 영문, 숫자만 쓸 수 있어요.", "이름 공백 금지")
	_eq(gs.validate_player_name("ㅋㅋ"), "한글, 영문, 숫자만 쓸 수 있어요.", "자모만 금지")
	_eq(gs.validate_player_name("바다!"), "한글, 영문, 숫자만 쓸 수 있어요.", "특수문자 금지")
	_eq(gs.validate_shop_name("오늘의 식탁"), "", "가게명 공백 허용")
	_eq(gs.validate_shop_name("병신식당"), "다른 이름을 써 주세요.", "금지어")
	_eq(gs.validate_shop_name("가나다라마바사아자차카"), "10자까지 쓸 수 있어요.", "가게명 길이")
	gs.free()


func _test_won() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(gs.format_won(180000), "180,000원", "원 1")
	_eq(gs.format_won(30000000), "30,000,000원", "원 2")
	_eq(gs.format_won(500), "500원", "원 3")
	_eq(gs.format_won(-7000), "-7,000원", "원 4")
	gs.free()


func _test_fish_db() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for id in FishDB.FISH:
		var f := FishDB.get_fish(id)
		for i in 200:
			var s := FishDB.roll_size(rng, id)
			if s < f.min_cm or s > f.max_cm:
				_eq(s, "범위 안", "%s 크기 범위" % id)
				return
	_eq(Josa.attach("볼락", "을/를"), "볼락을", "볼락 조사")
	var dark := 0
	var bright := 0
	for i in 3000:
		if FishDB.pick(rng, 0.0) == "bolak": dark += 1
		if FishDB.pick(rng, 1.0) == "bolak": bright += 1
	_eq(dark > bright + 300, true, "밝아지면 볼락이 덜 잡힘 (%d vs %d)" % [dark, bright])


## 상태가 바뀔 때까지 시간을 돌린다. 최대 max_sec초.
func _run_until(l: FishingLogic, states: Array, held_fn: Callable, max_sec := 60.0) -> void:
	var t := 0.0
	while t < max_sec and not (l.state in states):
		l.update(1.0 / 60.0, held_fn.call(l))
		t += 1.0 / 60.0


func _new_logic(seed_value: int) -> FishingLogic:
	var l := FishingLogic.new()
	l.rng.seed = seed_value
	return l


## 요령: 장력이 높으면 손을 떼고, 동작마다 맞게 버틴다
func _smart(x: FishingLogic) -> bool:
	x.steer = -x.run_dir
	x.steer_y = 1.0 if x.move == "dive" else 0.0
	match x.move:
		"run":
			return false
		"shake":
			return fmod(x._t, 0.36) < 0.2
		"side", "dive", "jump":
			return true
	return x.tension < 0.75


## 힘겨루기 다섯 동작: 맞게 버티면 체력이 깎이고, 글 없이도 어종이 겹치게 섞인다
func _test_fight_moves() -> void:
	var S := FishingLogic.State
	for mv in ["side", "run", "dive", "shake", "jump"]:
		var drains := []
		for good in [true, false]:
			var l := _new_logic(200)
			l.forgiving = false
			l.force_first_fish = "gamseongdom"
			_cast(l)
			_run_until(l, [S.BITE], func(_x): return false, 20.0)
			l.press()
			l.moves_left = 0
			l._start_move(mv, 1.0)
			l._run_time = 9.0
			l.tension = 0.4
			var hp := l.fish_hp
			var d := l.distance
			for i in 40:
				var h: bool = _smart(l) if good else mv == "run"
				if not good:
					l.steer = 0.0
					l.steer_y = 0.0
				l.update(1.0 / 60.0, h)
				if l.state != S.REELING:
					break
			_eq(str(FightView.move_tip(mv)[1]).is_empty(), false, "%s 안내 글" % mv)
			if good:
				_eq(l.countering, true, "%s 맞게 버티기" % mv)
			drains.append(hp - l.fish_hp)
			if mv == "run" and good:
				_eq(l.distance > d, true, "내달리면 멀어짐")
				_eq(l.dist_rate > 0.0, true, "멀어지는 빠르기")
		_eq(drains[0] > drains[1], true, "%s 잘 버티면 체력이 더 깎임" % mv)
	# 한 동작은 두 가지가 넘는 버릇이 함께 쓴다
	for mv in ["side", "run", "dive", "shake"]:
		_eq(FishingLogic.HABIT_MOVES.values().filter(func(t): return t.has(mv)).size() >= 3, true, "%s는 여러 어종이 함께 씀" % mv)
	for id in FishDB.FISH:
		_eq(FishingLogic.HABIT_MOVES.has(FishDB.get_fish(id).habit), true, "%s 동작 표" % id)
	# 작은 고기는 많아야 한 번, 큰 고기는 두 번 넘게
	var b := FishingLogic.new()
	b.forgiving = false
	for i in 30:
		b.fish_id = "mangsang"
		b.fish_size = 15.0
		_eq(b.move_budget() <= 1, true, "망상어 동작 수")
		b.fish_id = "gamseongdom"
		b.fish_size = 45.0
		_eq(b.move_budget() >= 3, true, "감성돔 동작 수")
	# 손을 떼도 장력이 한 번에 뚝 떨어지지 않는다
	var t := _new_logic(201)
	t.forgiving = false
	_cast(t)
	_run_until(t, [S.BITE], func(_x): return false, 20.0)
	t.press()
	t.tension = 0.7
	t.update(0.25, false)
	_eq(t.tension > 0.5, true, "0.25초 떼도 천천히 (%.2f)" % t.tension)


## 지역, 수심, 금어기 (2026-11-25)
func _test_new_fish() -> void:
	_eq(FishDB.weight_of("doldom", {}), 0.0, "돌돔은 방파제에 없음")
	_eq(FishDB.weight_of("doldom", {"spot": "rocks"}) > 0.0, true, "돌돔은 갯바위")
	_eq(FishDB.weight_of("borimyeol", {"spot": "rocks"}), 0.0, "보리멸은 갯바위에 없음")
	for id in ["dodari", "gwangeo", "borimyeol"]:
		_eq(FishDB.weight_of(id, {"tana": 2}) > FishDB.weight_of(id, {"tana": 0}) * 5.0, true, "%s는 바닥" % id)
	_eq(FishDB.weight_of("bengedom", {"tana": 0}) > FishDB.weight_of("bengedom", {"tana": 2}), true, "벵에돔은 상층")
	_eq(FishDB.weight_of("bulgbari", {"spot": "rocks", "month": 1}) < FishDB.weight_of("bulgbari", {"spot": "rocks", "month": 8}) * 0.1, true, "붉바리는 겨울에 안 나옴")
	_eq(FishDB.must_release("gamseongdom", 50.0, 5), true, "감성돔 5월 금어기")
	_eq(FishDB.must_release("gamseongdom", 50.0, 6), false, "감성돔 6월")
	_eq(FishDB.must_release("dodari", 30.0, 12), true, "도다리 12월 금어기")
	_eq(FishDB.must_release("gwangeo", 35.0), true, "광어 35cm")
	_eq(BaitDB.like_mult("shell", "doldom") > 1.0, true, "돌돔은 소라살")
	# 철마다, 낚시터마다, 수심마다 무언가는 나온다
	for spot in Spots.SPOTS:
		for m in range(1, 13):
			for tn in 3:
				var tot := 0.0
				for id in FishDB.FISH:
					tot += FishDB.weight_of(id, {"spot": spot, "month": m, "tana": tn, "brightness": 1.0})
				_eq(tot > 0.5, true, "%s %d월 수심 %d" % [spot, m, tn])


func _cast(l: FishingLogic) -> void:
	l.press()
	_run_until(l, [], func(_x): return true, 0.5)
	l.release()
	_run_until(l, [FishingLogic.State.WAITING], func(_x): return false, 2.0)


## 낚시 손맛: 진동 패턴, 진동과 화면 흔들림 설정 저장, 장력 단계, 실패 뒤 바로 다시 던지기
func _test_fishing_feel() -> void:
	var S := FishingLogic.State
	# 진동 패턴: [세기, 울림, 쉼, 울림 ...]. 울림으로 끝나고 길이와 세기가 알맞다
	for kind in Haptics.PATTERNS:
		var p: Array = Haptics.pattern(kind)
		_eq(p.size() >= 2 and p.size() % 2 == 0, true, "진동 %s 울림으로 끝남" % kind)
		_eq(Haptics.amplitude(kind) > 0.0 and Haptics.amplitude(kind) <= 1.0, true, "진동 %s 세기" % kind)
		var ok := true
		for i in range(1, p.size()):
			ok = ok and int(p[i]) >= Haptics.MIN_MS and int(p[i]) <= Haptics.MAX_MS
		_eq(ok, true, "진동 %s 길이" % kind)
	for kind in ["bite", "hook", "perfect", "pull", "danger", "broke", "lost", "catch"]:
		_eq(Haptics.PATTERNS.has(kind), true, "낚시 진동 %s 있음" % kind)
	_eq(Haptics.pulses("bite"), [[0, 45], [100, 75]], "입질 진동은 쿵쿵 두 번")
	_eq(Haptics.total_ms("bite"), 175, "입질 진동 전체 길이")
	_eq(Haptics.amplitude("pull") < Haptics.amplitude("hook"), true, "당김은 챔질보다 약하게")
	_eq(Haptics.amplitude("hook") < Haptics.amplitude("perfect"), true, "PERFECT는 챔질보다 세게")
	_eq(Haptics.total_ms("broke") > Haptics.total_ms("lost"), true, "끊김은 놓침보다 길게")
	_eq(Haptics.should_play("bite", true), true, "진동 켜짐이면 울림")
	_eq(Haptics.should_play("bite", false), false, "진동 꺼짐이면 안 울림")
	_eq(Haptics.should_play("없는진동", true), false, "없는 진동은 안 울림")
	_eq(Haptics.pattern("없는진동"), [], "없는 진동 패턴은 빈 배열")

	# 진동, 화면 흔들림 설정 저장과 불러오기 (테스트용 파일)
	var path := "user://test_settings_fishing.cfg"
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(gs.vibration_on, true, "진동 기본 켜짐")
	_eq(gs.screen_shake_on, true, "화면 흔들림 기본 켜짐")
	gs.vibration_on = false
	gs.screen_shake_on = false
	gs.save_settings(path)
	var gs2 = load("res://scripts/autoload/game_state.gd").new()
	gs2.load_settings(path)
	_eq(gs2.vibration_on, false, "진동 꺼짐 저장됨")
	_eq(gs2.screen_shake_on, false, "화면 흔들림 꺼짐 저장됨")
	var gs3 = load("res://scripts/autoload/game_state.gd").new()
	gs3.load_settings("user://없는_설정.cfg")
	_eq(gs3.vibration_on, true, "설정 파일이 없으면 기본값")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	gs.free()
	gs2.free()
	gs3.free()

	# 장력 단계: 안전 / 주의 / 위험
	_eq(FishingLogic.tension_level(0.3), 0, "장력 낮으면 안전")
	_eq(FishingLogic.tension_level(0.7), 1, "장력 중간이면 주의")
	_eq(FishingLogic.tension_level(0.9), 2, "장력 높으면 위험")
	_eq(FishingLogic.tension_level(FishingLogic.TENSION_DANGER), 2, "위험 경계값")

	# 실패 뒤: 바로 누르면 그대로, 조금 지나 누르면 바로 힘 모으기
	var l := _new_logic(5)
	_cast(l)
	l.press()
	_eq(l.state, S.FAILED, "기다리다 누르면 실패")
	_eq(l.can_skip_fail(), false, "실패 직후엔 못 건너뜀")
	l.press()
	_eq(l.state, S.FAILED, "실패 직후 누르면 그대로")
	l.update(FishingLogic.FAIL_SKIP_AFTER + 0.05, false)
	_eq(l.can_skip_fail(), true, "조금 지나면 건너뛸 수 있음")
	l.press()
	_eq(l.state, S.CHARGING, "실패 안내 건너뛰고 바로 힘 모으기")
	_eq(l.power, 0.0, "힘은 0부터")
	_eq(l.break_progress(), 0.0, "줄다리기 아닐 때 끊김 진행 0")
	for r in ["nibble", "early", "missed", "broke", "slack", "escaped"]:
		_eq(FishingLogic.fail_short(r).is_empty(), false, "실패 짧은 글자 %s" % r)
		_eq(FishingLogic.fail_message(r).is_empty(), false, "실패 안내 %s" % r)

	# 줄이 끊어지기 직전: 장력이 끝까지 찬 채로 버티면 끊김 진행이 차오른다
	var b := _new_logic(9)
	_cast(b)
	_run_until(b, [S.BITE], func(_x): return false, 30.0)
	b.press()
	_eq(b.state, S.REELING, "챔질하면 줄다리기")
	b.tension = 1.0
	b.update(FishingLogic.BREAK_HOLD * 0.5, true)
	_eq(b.state == S.REELING and b.break_progress() > 0.0, true, "장력 끝까지면 끊김 진행 (%.2f)" % b.break_progress())


func _test_fishing() -> void:
	var S := FishingLogic.State
	var never := func(_x): return false
	var always := func(_x): return true
	# 요령: 장력이 높으면 손을 떼고, 물고기가 옆으로 가면 반대로 끈다
	var smart := func(x):
		return _smart(x)

	var l := _new_logic(3)
	l.press()
	_eq(l.state, S.CHARGING, "누르면 힘 모으기")
	_run_until(l, [], always, 0.5)
	l.release()
	_eq(l.state, S.CASTING, "떼면 던지기")
	_eq(l.cast_power > 0.25 and l.cast_power < 0.5, true, "0.5초 힘 (%.2f)" % l.cast_power)
	_run_until(l, [S.WAITING], never, 2.0)
	_eq(l.state, S.WAITING, "던진 뒤 기다리기")

	l.press()
	_eq(l.state, S.FAILED, "기다리는 중 누르면 끝남")
	_eq(l.fail_reason in ["retrieved", "nibble"], true, "조용할 땐 회수, 톡톡일 땐 헛챔질")
	_run_until(l, [S.READY], never, 3.0)
	_eq(l.state, S.READY, "실패 후 다시 준비")

	_cast(l)
	_run_until(l, [S.BITE], never, 10.0)
	_eq(l.state, S.BITE, "입질")
	_run_until(l, [S.FAILED], never, 3.0)
	_eq(l.fail_reason, "missed", "입질 놓침")
	_run_until(l, [S.READY], never, 3.0)

	_cast(l)
	_run_until(l, [S.BITE], never, 10.0)
	l.press()
	_eq(l.state, S.REELING, "챔질 성공")
	_eq(l.fish_id, "bolak", "첫 물고기는 볼락")
	_run_until(l, [S.CAUGHT, S.FAILED], smart, 60.0)
	_eq(l.state, S.CAUGHT, "장력 조절하면 잡힌다")
	_eq(l.catch_count, 1, "잡은 수")
	_eq(l.forgiving, false, "첫 물고기 뒤엔 판정 정상화")
	l.acknowledge()
	_eq(l.state, S.READY, "카드 닫기")

	var l2 := _new_logic(5)
	_cast(l2)
	_run_until(l2, [S.BITE], never, 10.0)
	l2.press()
	_run_until(l2, [S.CAUGHT, S.FAILED], always, 30.0)
	_eq(l2.fail_reason, "broke", "계속 감으면 줄이 끊김")

	var l3 := _new_logic(6)
	_cast(l3)
	_run_until(l3, [S.BITE], never, 10.0)
	l3.press()
	_run_until(l3, [S.CAUGHT, S.FAILED], never, 30.0)
	_eq(l3.fail_reason, "slack", "안 감으면 바늘이 빠짐")

	var caught := 0
	for seed_value in 20:
		var l4 := _new_logic(100 + seed_value)
		l4.catch_count = 1
		l4.forgiving = false
		_cast(l4)
		_run_until(l4, [S.BITE], never, 20.0)
		l4.press()
		_run_until(l4, [S.CAUGHT, S.FAILED], smart, 60.0)
		if l4.state == S.CAUGHT:
			caught += 1
	_eq(caught >= 16, true, "보통 판정에서도 요령 있게 하면 대부분 잡힘 (%d/20)" % caught)

	# 물고기가 차고 나갈 때 반대로 끌지 않으면 잘 못 잡는다
	var lazy_caught := 0
	var lazy := func(x):
		x.steer = 0.0
		return x.tension < 0.8
	for seed_value in 20:
		var l5 := _new_logic(100 + seed_value)
		l5.catch_count = 1
		l5.forgiving = false
		_cast(l5)
		_run_until(l5, [S.BITE], never, 20.0)
		l5.press()
		_run_until(l5, [S.CAUGHT, S.FAILED], lazy, 60.0)
		if l5.state == S.CAUGHT:
			lazy_caught += 1
	_eq(lazy_caught < caught, true, "반대로 끌어야 더 잘 잡힘 (%d < %d)" % [lazy_caught, caught])


## 재미 요소: 캐스팅 포인트, 챔질 판정, 연속 PERFECT, 줄다리기, 희귀도
func _test_fun() -> void:
	var S := FishingLogic.State
	var never := func(_x): return false

	# 포인트에 맞춰 던지면 NICE, 많이 빗나가면 판정 없음
	var a := _new_logic(31)
	a.point_depth = 0.5
	a.press()
	a.power = 0.5 / a.cast_mult
	a.release()
	_eq(a.cast_grade, "nice", "포인트에 딱 맞추면 NICE CAST")
	var b := _new_logic(31)
	b.point_depth = 0.9
	b.press()
	b.power = 0.2
	b.release()
	_eq(b.cast_grade, "", "많이 빗나가면 판정 없음")

	# NICE CAST는 입질이 빠르다 (같은 난수로 비교)
	var waits := []
	for depth in [0.5, 0.95]:
		var l := _new_logic(32)
		l.catch_count = 1
		l.forgiving = false
		l.point_depth = depth
		l.press()
		l.power = 0.5
		l.release()
		_run_until(l, [S.WAITING], never, 2.0)
		var t := 0.0
		while l.state == S.WAITING and t < 30.0:
			l.update(1.0 / 60.0, false)
			t += 1.0 / 60.0
		waits.append(t)
	_eq(waits[0] < waits[1], true, "NICE CAST면 입질이 빠름 (%.1fs < %.1fs)" % [waits[0], waits[1]])

	# 찌가 잠기는 한가운데에 채면 PERFECT, 너무 일찍 채면 GOOD
	var grades := []
	for when in [0.5, 0.1]:
		var l := _new_logic(33)
		_cast(l)
		_run_until(l, [S.BITE], never, 10.0)
		while l.bite_depth < when:
			l.update(1.0 / 60.0, false)
		l.press()
		grades.append(l.hook_grade)
		_eq(l.state, S.REELING, "챔질 성공 (%.1f)" % when)
	_eq(grades, ["perfect", "good"], "챔질 판정")

	# PERFECT로 시작하면 물고기 체력이 깎인 채로 시작
	var p := _new_logic(34)
	_cast(p)
	_run_until(p, [S.BITE], never, 10.0)
	while p.bite_depth < 0.5:
		p.update(1.0 / 60.0, false)
	p.press()
	_eq(p.fish_hp < 1.0, true, "PERFECT면 물고기 체력이 덜 찬 채로 시작")
	_eq(p.perfect_streak, 1, "연속 PERFECT 1")
	p.perfect_streak = FishingLogic.STREAK_HOT
	_eq(p.is_hot(), true, "연속 PERFECT 3번이면 물 오름")

	# 반대로 끌면 물고기 체력이 더 빨리 깎인다
	var hp := []
	for counter in [true, false]:
		var l := _new_logic(35)
		l.catch_count = 1
		l.forgiving = false
		_cast(l)
		_run_until(l, [S.BITE], never, 20.0)
		l.press()
		l.steer = -1.0 if counter else 0.0
		l.tension = 0.3
		for i in 30:
			l.run_dir = 1
			l._run_time = 5.0
			l.update(1.0 / 60.0, true)
		hp.append(l.fish_hp)
	_eq(hp[0] < hp[1], true, "반대로 버티면 체력이 더 깎임 (%.2f < %.2f)" % [hp[0], hp[1]])

	# 지친 물고기는 빨리 끌려온다
	var e := _new_logic(36)
	_cast(e)
	_run_until(e, [S.BITE], never, 10.0)
	e.press()
	e.fish_hp = 0.0
	e.update(1.0 / 60.0, true)
	_eq(e.exhausted, true, "체력이 0이면 지침")
	var d0 := e.distance
	for i in 30:
		e.update(1.0 / 60.0, true)
	_eq(d0 - e.distance > 0.15, true, "지친 물고기는 빨리 끌려옴 (%.2f)" % (d0 - e.distance))

	# 어종: 학공치는 먼 물, 볼락은 가까운 물. 미끼를 좋아하면 잘 나온다
	var near := FishDB.weight_of("hakgongchi", {"brightness": 1.0, "depth": 0.05})
	var mid := FishDB.weight_of("hakgongchi", {"brightness": 1.0, "depth": 0.5})
	_eq(mid > near and near > mid * 0.4, true, "학공치는 방파제 앞 표층에 떼로 몰려온다 (발밑에도 나옴)")
	for id in FishDB.FISH:
		var fd: Dictionary = FishDB.FISH[id]
		_eq(fd.min_cm < fd.max_cm and fd.max_cm <= {"bolak": 36.0, "mangsang": 30.0, "noraemi": 33.0, "ssombaengi": 36.0, "ureok": 65.0, "hakgongchi": 40.0, "gamseongdom": 60.0, "nongeo": 102.0}.get(id, 100.0), true, "%s 크기가 실제 최대 전장 안" % id)
	_eq(FishDB.weight_of("bolak", {"brightness": 0.0, "depth": 0.1}) > FishDB.weight_of("bolak", {"brightness": 0.0, "depth": 0.9}), true, "볼락은 가까운 물")
	_eq(FishDB.weight_of("ureok", {"bait": "worm"}) > FishDB.weight_of("ureok", {"bait": "krill"}), true, "우럭은 청갯지렁이를 좋아함")
	_eq(FishDB.weight_of("gamseongdom", {"rare_boost": 2.0}) > FishDB.weight_of("gamseongdom", {}), true, "물 오름은 희귀 어종을 늘림")
	_eq(FishDB.weight_of("bolak", {"rare_boost": 2.0}), FishDB.weight_of("bolak", {}), "물 오름은 일반 어종엔 영향 없음")
	for id in FishDB.FISH:
		var f := FishDB.get_fish(id)
		_eq(ArtSlot.has_art("fish_" + id), true, "%s 그림" % id)
		_eq(FishDB.RARITY.has(f.rarity), true, "%s 희귀도" % id)
		_eq(FishDB.stars(id, f.min_cm), 1, "%s 작으면 별 하나" % id)
		_eq(FishDB.stars(id, f.max_cm), 3, "%s 크면 별 셋" % id)
		_eq(FishDB.is_trophy(id, f.max_cm), true, "%s 최대 크기는 대물" % id)
		_eq(FishDB.value_of(id, f.max_cm) > FishDB.value_of(id, f.min_cm), true, "%s 클수록 비쌈" % id)
	_eq(FishDB.value_of("gamseongdom", 40.0) > FishDB.value_of("bolak", 20.0), true, "전설 어종은 비쌈")
	for id in BaitDB.BAITS:
		_eq(ArtSlot.has_art(BaitDB.icon_art(id)), true, "%s 미끼 그림" % id)
		for f in BaitDB.bait(id).likes:
			_eq(FishDB.FISH.has(f), true, "%s 미끼가 좋아하는 %s" % [id, f])


## 오늘의 바다 카드, 주문, 미끼 사기
func _test_sea_day() -> void:
	_eq(SeaDay.of(5), SeaDay.of(5), "같은 날은 같은 바다")
	_eq(SeaDay.of(1).tide, "7물", "첫날은 7물")
	_eq(SeaDay.of(1).weather, "sunny", "첫날은 맑음")
	var seen := {}
	for d in range(2, 40):
		seen[SeaDay.of(d).weather] = true
	_eq(seen.size() >= 3, true, "날씨가 여러 가지 (%d)" % seen.size())
	_eq(SeaDay.best_fish(SeaDay.of(1), 0.0, 2).size(), 2, "잘 무는 고기 두 종")
	_eq(Orders.of(1), {}, "첫날은 주문 없음")
	var o := Orders.of(3)
	_eq(FishDB.FISH.has(o.fish), true, "주문 어종")
	_eq(o.reward > 0, true, "주문 보상")
	_eq(Orders.matches(o, o.fish, o.min_cm), true, "조건 맞는 물고기")
	_eq(Orders.matches(o, o.fish, o.min_cm - 1.0), false, "너무 작으면 안 받음")

	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.flags = {"met_sundeok": true, "met_mansu": true, "met_junho": true, "met_kyungja": true, "met_bokja": true, "met_yongpal": true, "met_taesik": true}.duplicate()
	gs.day = 3
	gs.money = 0
	var got := 0
	for i in o.count:
		got = gs.offer_to_order(o.fish, o.min_cm + 1.0)
	_eq(got, o.reward, "주문을 다 채우면 보상")
	_eq(gs.order_done, true, "주문 완료")
	_eq(gs.money, o.reward, "보상만큼 돈")
	_eq(gs.offer_to_order(o.fish, o.min_cm + 1.0), 0, "완료 뒤에는 더 안 받음")
	gs.money = 5000
	_eq(gs.buy_bait("worm"), "", "청갯지렁이 사기")
	_eq(gs.bait_count("worm"), 10, "10개 들어옴")
	var kr0: int = gs.bait_count("krill")
	gs.money = maxi(gs.money, 50000)
	_eq(gs.buy_bait("krill"), "", "크릴도 봉지로 삼")
	_eq(gs.bait_count("krill") - kr0 >= 20, true, "크릴 한 봉지 20개")
	gs.money = 0
	_eq(gs.buy_bait("shrimp"), "돈이 모자라요.", "돈 모자람")
	gs.equipped_bait = "worm"
	gs.use_bait()
	_eq(gs.bait_count("worm"), 9, "미끼 하나 씀")
	gs.baits["worm"] = 1
	gs.use_bait()
	_eq(gs.equipped_bait, "krill", "다 쓰면 크릴로")
	gs.equipped_bait = "krill"
	var kr1: int = gs.bait_count("krill")
	gs.use_bait()
	_eq(gs.bait_count("krill"), kr1 - 1, "크릴도 하나씩 줄어듦")
	gs.baits = {"krill": 1, "squid": 2}
	gs.equipped_bait = "krill"
	gs.use_bait()
	_eq(gs.equipped_bait, "squid", "크릴이 떨어지면 남은 미끼로")
	gs.baits = {"krill": 1}
	gs.equipped_bait = "krill"
	gs.use_bait()
	_eq(gs.has_bait(), false, "미끼가 다 떨어짐")
	gs.end_day()
	_eq(gs.order_filled + int(gs.order_done), 0, "다음 날 주문 새로")
	gs.free()


func _test_locations() -> void:
	for id in Locations.LIST:
		var loc := Locations.get_loc(id)
		var p: Vector2 = loc.pos
		_eq(p.x >= 0.0 and p.x <= 1.0 and p.y >= 0.0 and p.y <= 1.0, true, "%s 위치 범위" % id)
		var scene: String = loc.scene
		if not scene.is_empty():
			_eq(ResourceLoader.exists(scene), true, "%s 장면 파일 존재" % id)
	_eq(Locations.travel_minutes("shop", "shop"), 0, "같은 장소 이동 0분")
	_eq(Locations.travel_minutes("shop", "tackle"), 5, "바로 옆 가게는 최소 5분")
	_eq(Locations.travel_minutes("shop", "breakwater") > Locations.travel_minutes("shop", "tackle"), true, "방파제는 옆 가게보다 멀다")
	_eq(Locations.is_visible("cave", {}), false, "숨은 장소는 열리기 전에 안 보임")
	_eq(Locations.is_visible("cave", {"found_sea_cave": true}), true, "찾으면 숨은 장소가 보임")
	_eq(Locations.is_visible("rocks", {}), false, "잠긴 보통 장소도 지도에 안 보임 (점 없음)")
	_eq(Locations.is_visible("rocks", {"learned_tide": true}), true, "열리면 보임")
	_eq(Locations.travel_minutes("shop", "breakwater"), Locations.travel_minutes("breakwater", "shop"), "이동 시간 대칭")
	_eq(Locations.travel_minutes("shop", "breakwater") % 5, 0, "5분 단위")
	# 구역 (12-01 지도 개편)
	var zone_ids: Array = Locations.ZONES.map(func(z): return z[0])
	for id in Locations.LIST:
		_eq(Locations.zone_of(id) in zone_ids, true, "%s 구역 있음" % id)
	for z in zone_ids:
		var c := Locations.zone_center(z, {})
		_eq(c.x > 0.0 and c.x < 1.0 and c.y > 0.0 and c.y < 1.0, true, "%s 구역 가운데 범위" % z)
	_eq(Locations.zone_center("harbor", {}).y < Locations.zone_center("shore", {}).y, true, "항구가 바닷가보다 북쪽(위)")
	for id in Locations.TEASE:
		_eq(not Locations.get_loc(id).unlock.is_empty() and not str(Locations.get_loc(id).get("hint", "")).is_empty(), true, "%s 잠긴 곳에 해금 안내" % id)
	_eq(Locations.is_teased("hall", {}), true, "잠긴 회관은 흐린 핀")
	_eq(Locations.is_teased("hall", {"hall_open": true}), false, "열리면 보통 핀")
	_eq(Locations.is_teased("cave", {}), false, "숨은 곳은 안내 핀도 없음")
	# 길 따라 이동 (12-02)
	for id in Locations.LIST:
		_eq(Locations.LOC_NODE.has(id) and Locations.ROAD_NODES.has(Locations.LOC_NODE[id]), true, "%s 길 갈림점 있음" % id)
		_eq(Locations.road_px(Locations.LOC_NODE["shop"], Locations.LOC_NODE[id]) < INF, true, "%s 가게에서 길로 이어짐" % id)
	for e in Locations.ROAD_EDGES:
		_eq(Locations.ROAD_NODES.has(e[0]) and Locations.ROAD_NODES.has(e[1]) and float(e[2]) >= 1.0, true, "길 %s-%s" % [e[0], e[1]])
	var straight: float = (Locations.get_loc("home").pos * Locations.MAP_PX).distance_to(Locations.get_loc("breakwater").pos * Locations.MAP_PX) / Locations.MAP_PX.y
	_eq(Locations.travel_distance("home", "breakwater") >= straight, true, "길 따라 거리는 곧은 거리보다 길다")
	_eq(Locations.travel_minutes("shop", "breakwater") >= 10 and Locations.travel_minutes("shop", "breakwater") <= 25, true, "식당에서 방파제 10~25분")
	_eq(Locations.travel_minutes("home", "grandma") <= 10, true, "옆집 할머니 집은 가깝다")
	_eq(Locations.travel_minutes("shop", "island") > Locations.travel_minutes("shop", "rocks"), true, "섬은 배 시간 추가")
	_eq(Locations.is_unlocked("shop", {}), true, "식당은 처음부터 열림")
	_eq(Locations.is_unlocked("rocks", {}), false, "갯바위는 잠김")
	_eq(Locations.is_unlocked("rocks", {"learned_tide": true}), true, "물때 배우면 갯바위 열림")


func _test_gear() -> void:
	var S := FishingLogic.State
	_eq(GearDB.RODS.size(), 10, "낚싯대 10단계")
	_eq(GearDB.REELS.size(), 10, "릴 10단계")
	for id in GearDB.RODS:
		_eq(ArtSlot.has_art(GearDB.blank_art(id)), true, "%s 대 몸통 그림" % id)
		_eq(ArtSlot.has_art(GearDB.float_art(id)), true, "%s 찌 그림" % id)
	for id in GearDB.REELS:
		_eq(ArtSlot.has_art(GearDB.butt_art(id)), true, "%s 밑동 그림" % id)
	var prev := 0.0
	for i in range(1, 11):
		var r := GearDB.rod("rod_%d" % i)
		_eq(r.cast >= prev, true, "낚싯대 %d단계 던지기 거리" % i)
		prev = r.cast
	_eq(GearDB.rod("없는것").name, GearDB.rod(GearDB.DEFAULT_ROD).name, "없는 낚싯대는 기본값")
	_eq(GearDB.shop_list("rod").has(GearDB.DEFAULT_ROD), false, "처음 장비는 진열 안 함")
	_eq(GearDB.shop_list("rod").has("rod_8"), false, "다음 바다 장비는 진열 안 함")
	_eq(GearDB.shop_list("reel")[0], "reel_2", "릴 진열 순서")

	var basic := _new_logic(9)
	GearDB.apply(basic, "rod_1", "reel_1")
	var good := _new_logic(9)
	GearDB.apply(good, "rod_4", "reel_3")
	_eq(good.tension_mult < basic.tension_mult, true, "좋은 장비는 장력이 덜 오름")
	_eq(good.reel_mult > basic.reel_mult, true, "좋은 릴은 빨리 감김")

	# 같은 힘으로 던지면 좋은 낚싯대가 더 멀리
	for l in [basic, good]:
		l.press()
		_run_until(l, [], func(_x): return true, 0.5)
		l.release()
	_eq(good.cast_power > basic.cast_power, true, "좋은 낚싯대가 더 멀리 (%.2f > %.2f)" % [good.cast_power, basic.cast_power])

	# 계속 감기만 할 때 좋은 장비가 더 오래 버틴다
	var times := []
	for gear in [["rod_1", "reel_1"], ["rod_4", "reel_3"]]:
		var l := _new_logic(11)
		GearDB.apply(l, gear[0], gear[1])
		_cast(l)
		_run_until(l, [S.BITE], func(_x): return false, 10.0)
		l.press()
		var t := 0.0
		while l.state == S.REELING and t < 30.0:
			l.update(1.0 / 60.0, true)
			t += 1.0 / 60.0
		times.append(t)
	_eq(times[1] > times[0], true, "좋은 장비가 더 오래 버팀 (%.1fs > %.1fs)" % [times[1], times[0]])


## 실제 찌낚시 규칙 (docs/찌낚시_동작_조사.md)
func _test_realism() -> void:
	var S := FishingLogic.State
	# 견제하면 입질이 빨리 온다
	var waits := []
	for mend in [false, true]:
		var l := _new_logic(21)
		l.catch_count = 1
		l.forgiving = false
		_cast(l)
		var t := 0.0
		while l.state == S.WAITING and t < 30.0:
			l.update(1.0 / 60.0, false, mend)
			t += 1.0 / 60.0
		waits.append(t)
	_eq(waits[1] < waits[0], true, "견제하면 입질이 빨라짐 (%.1fs < %.1fs)" % [waits[1], waits[0]])

	# 견제하지 않으면 찌가 흘러가고, 견제하면 멈춘다
	var a := _new_logic(22)
	_cast(a)
	for i in 60:
		a.update(1.0 / 60.0, false, false)
	var drifted := a.drift
	for i in 60:
		a.update(1.0 / 60.0, false, true)
	_eq(drifted > 0.0, true, "찌가 조류에 흘러감")
	_eq(is_equal_approx(a.drift, drifted) or a.state != S.WAITING, true, "견제하면 흐름이 멈춤")

	# 입질 중에는 찌가 점점 깊이 잠긴다
	var b := _new_logic(23)
	_cast(b)
	_run_until(b, [S.BITE], func(_x): return false, 10.0)
	var d0 := b.bite_depth
	for i in 20:
		b.update(1.0 / 60.0, false)
	_eq(b.bite_depth > d0, true, "입질 중 찌가 점점 잠김")


func _test_brightness() -> void:
	_eq(SeaBackdrop.sun_path(4 * 60).z, 0.0, "새벽 4시에는 해 없음")
	_eq(SeaBackdrop.sun_path(6 * 60).y < SeaBackdrop.sun_path(5 * 60 + 10).y, true, "해가 떠오름")
	_eq(SeaBackdrop.sun_path(10 * 60).y < SeaBackdrop.sun_path(7 * 60).y, true, "아침 내내 올라감")
	_eq(SeaBackdrop.sun_path(10 * 60).x > SeaBackdrop.sun_path(6 * 60).x, true, "동쪽을 보니 해는 오른쪽(남쪽)으로 감")
	_eq(SeaBackdrop.sun_path(15 * 60).z, 0.0, "오후에는 해가 등 뒤(서쪽)로 넘어가 안 보임")
	_eq(SeaBackdrop.sun_path(21 * 60).z, 0.0, "밤에는 해 없음")
	var sch := SeaBackdrop.FISHING_SCHEDULE
	_eq(SeaBackdrop.schedule_mix(sch, 2 * 60)[2], 0.0, "새벽 2시는 밤 그림 그대로")
	_eq(sch[SeaBackdrop.schedule_mix(sch, 12 * 60)[0]][1], "bg_fishing_morning_v", "낮 12시는 아침 그림")
	var mx: Array = SeaBackdrop.schedule_mix(sch, 6 * 60 + 30)
	_eq(mx[2] > 0.0 and mx[2] < 1.0, true, "6시 반은 새벽과 아침 사이")
	_eq(sch[SeaBackdrop.schedule_mix(sch, 23 * 60)[0]][1], "bg_fishing_night_v", "밤 11시는 밤 그림")
	for e in sch:
		_eq(ArtSlot.has_art(e[1]), true, "%s 그림" % e[1])
	var z := SeaBackdrop.sun_path(5 * 60 + 30).z
	_eq(z > 0.0 and z < 1.0, true, "해는 서서히 나타남 (%.2f)" % z)
	var prev := SeaBackdrop.sun_path(5 * 60)
	var smooth := true
	for m in range(5 * 60 + 1, 19 * 60 + 30):
		var p := SeaBackdrop.sun_path(m)
		if Vector2(p.x, p.y).distance_to(Vector2(prev.x, prev.y)) > 0.01:
			smooth = false
		prev = p
	_eq(smooth, true, "해가 1분에 조금씩만 움직임 (갑자기 튀지 않음)")
	_eq(FishingLogic.brightness_at(3 * 60), 0.0, "새벽 3시는 어두움")
	_eq(FishingLogic.brightness_at(6 * 60), 0.5, "새벽 6시는 반쯤 밝음")
	_eq(FishingLogic.brightness_at(12 * 60), 1.0, "낮 12시는 밝음")
	_eq(FishingLogic.brightness_at(18.5 * 60), 0.5, "저녁 6시 반은 반쯤 어두움")
	_eq(FishingLogic.brightness_at(22 * 60), 0.0, "밤 10시는 어두움")
	_eq(FishingLogic.brightness_at(25 * 60), 0.0, "자정 넘김도 처리")


## 바다 한 접시에서 가져온 어종, 레시피 데이터
func _test_catalog() -> void:
	_eq(Catalog.species_ids().size(), 71, "어종 71종")
	_eq(Catalog.recipe_ids().size(), 54, "레시피 54개")
	_eq(Catalog.species("bollak").get("name", ""), "볼락", "볼락 데이터")
	_eq(Catalog.flavor("salty").get("name", ""), "짠맛", "짠맛 데이터")
	_eq(Catalog.month_factor("bollak", 7) < Catalog.month_factor("bollak", 12), true, "볼락은 여름보다 겨울")
	for id in Catalog.recipe_ids():
		var r := Catalog.recipe(id)
		if not Catalog.species(r.species).has("id"):
			_eq(r.species, "있는 어종", "%s 레시피 어종" % id)
		if not ArtSlot.has_art(Catalog.dish_art(id)):
			_eq(id, "그림 있음", "요리 그림")
		if not ArtSlot.has_art(Catalog.tool_art(r.tool)):
			_eq(r.tool, "그림 있음", "조리도구 그림")
	for id in FishDB.FISH:
		var f := FishDB.get_fish(id)
		_eq(Catalog.species(f.catalog).has("id"), true, "%s 카탈로그 연결" % id)
		_eq(Catalog.recipe(f.grill).get("species", ""), f.catalog, "%s 구이 레시피" % id)
	_eq(ArtSlot.has_art("kitchen/grill"), true, "화로 그림")


func _test_cooking() -> void:
	var P := CookingLogic.Phase
	_eq(CookingLogic.judge_season(0.58, 0.58), "good", "간 딱 맞음")
	_eq(CookingLogic.judge_season(0.2, 0.58), "bland", "싱거움")
	_eq(CookingLogic.judge_season(0.9, 0.58), "strong", "짬")
	_eq(CookingLogic.judge_grill(0.3), "raw", "덜 익음")
	_eq(CookingLogic.judge_grill(0.75), "good", "노릇함")
	_eq(CookingLogic.judge_grill(0.95), "burnt", "탐")

	var c := CookingLogic.new()
	c.setup(Catalog.recipe("bollak-gui"))
	_eq(c.flavor, "salty", "볼락구이는 짠맛")
	_eq(is_equal_approx(c.target, 0.58), true, "볼락구이 목표 간")
	c.update(1.0, true)
	_eq(c.amount, 0.0, "누르기 전에는 간이 안 들어감")
	c.press()
	var t := 0.0
	while c.amount < c.target and t < 5.0:
		c.update(1.0 / 60.0, true)
		t += 1.0 / 60.0
	c.release()
	_eq(c.phase, P.GRILL, "간 맞추면 굽기로")
	_eq(c.seasoning, "good", "목표만큼 뿌리면 딱 맞음")
	_eq(c.flavor_review(), "간이 딱 맞아요", "손님 평")
	while c.doneness < 0.74:
		c.update(1.0 / 60.0, false)
	c.press()
	_eq(c.phase, P.DONE, "불에서 내리면 끝")
	_eq(c.cooking, "good", "노릇하게 구움")
	_eq(c.stars(), 3, "별 셋")

	var b := CookingLogic.new()
	b.press()
	for i in 600:
		b.update(1.0 / 60.0, true)
	_eq(b.seasoning, "strong", "계속 누르면 짬")
	for i in 1200:
		b.update(1.0 / 60.0, false)
	_eq(b.cooking, "burnt", "내버려 두면 탐")
	_eq(b.stars(), 1, "별 하나")


func _test_economy() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.money = 85000
	_eq(gs.buy_gear("rod", "rod_2"), "", "갯바위 찌낚싯대 구매")
	_eq(gs.money, 5000, "값만큼 빠짐")
	_eq("rod_2" in gs.owned_rods, true, "가진 낚싯대에 추가")
	_eq(gs.spent_today, 80000, "장부 지출")
	_eq(gs.buy_gear("rod", "rod_2"), "이미 가지고 있어요.", "중복 구매 막기")
	_eq(gs.buy_gear("reel", "reel_2"), "돈이 모자라요.", "돈 모자람")
	_eq(gs.buy_gear("reel", "없는것"), "없는 물건이에요.", "없는 물건")
	# 강화: 지금 쓰는 것의 바로 다음 단계만 (11-29)
	_eq(GearDB.next_id("rod", "rod_1"), "rod_2", "낚싯대 다음 단계")
	_eq(GearDB.next_id("rod", "rod_7"), "", "다음 바다 장비는 강화 안 됨")
	var ug = load("res://scripts/autoload/game_state.gd").new()
	ug.money = 2000000
	_eq(ug.upgrade_gear("rod"), "", "1 → 2단계 강화")
	_eq(ug.equipped_rod, "rod_2", "강화하면 바로 닮")
	_eq(ug.upgrade_gear("rod"), "", "2 → 3단계 강화")
	_eq(ug.equipped_rod, "rod_3", "한 단계씩")
	_eq(ug.upgrade_gear("rod"), "", "3 → 4")
	_eq(ug.upgrade_gear("rod").contains("열려요"), true, "이야기 단계는 잠김")
	_eq(ug.equipped_rod, "rod_4", "잠기면 그대로")
	ug.money = 0
	_eq(ug.upgrade_gear("reel"), "돈이 모자라요.", "돈 모자라면 강화 못 함")
	ug.free()
	gs.earn(7000)
	_eq(gs.money, 12000, "매출")
	gs.inventory = [{"id": "mangsang", "size": 20.0}, {"id": "bolak", "size": 16.0}]
	_eq(gs.take_fish("bolak").get("size", 0.0), 16.0, "볼락 꺼내기")
	_eq(gs.inventory.size(), 1, "아이스박스에서 빠짐")
	_eq(gs.take_fish("noraemi"), {}, "없는 어종")
	gs.caught_today = [{"id": "bolak", "size": 16.0}]
	gs.end_day(6 * 60)
	_eq(gs.day, 2, "다음 날")
	_eq(gs.time_minutes, 360, "아침 6시")
	_eq(gs.caught_today.size() + gs.sales_today + gs.spent_today, 0, "하루 기록 비움")
	gs.free()
	for id in GearDB.RODS:
		_eq(ArtSlot.has_art(GearDB.icon_art(GearDB.rod(id))), true, "%s 아이콘" % id)
	for id in GearDB.REELS:
		_eq(ArtSlot.has_art(GearDB.icon_art(GearDB.reel(id))), true, "%s 아이콘" % id)


func _test_sound() -> void:
	var SoundScript = load("res://scripts/autoload/sound.gd")
	for id in SoundScript.BGM:
		_eq(SoundScript.has_bgm(id), true, "배경음악 %s" % id)
	for id in ["whoosh", "plop", "nibble", "bite", "strike", "reel", "land", "catch", "newfish", "snap", "slip", "bad",
			"sizzle", "tap", "good", "okay", "door", "coin", "sold", "surge", "pop"]:
		_eq(SoundScript.has_sfx(id), true, "효과음 %s" % id)
	_eq(SoundScript.has_sfx("없는소리"), false, "없는 효과음")


## 공통 헤더와 메뉴의 글자, 가방 묶기
func _test_header() -> void:
	_eq(HudText.date_text(3), "3월 3일", "날짜")
	_eq(HudText.clock_text(5 * 60 + 7), "새벽 05:07", "새벽 시각")
	_eq(HudText.clock_text(9 * 60 + 30), "오전 09:30", "오전 시각")
	_eq(HudText.clock_text(13 * 60 + 5), "오후 13:05", "오후 시각")
	_eq(HudText.clock_text(19 * 60), "저녁 19:00", "저녁 시각")
	_eq(HudText.clock_text(22 * 60 + 40), "밤 22:40", "밤 시각")
	_eq(HudText.clock_text(24 * 60 + 10), "새벽 00:10", "자정 넘김")
	var info := SeaDay.of(1)
	_eq(HudText.sea_text(info), "맑음 · 7물 물때 좋음", "날씨와 물때")
	_eq(HudText.sea_text({"weather_name": "맑음", "tide": "무시", "tide_good": false}), "맑음 · 무시 물때", "무시는 물때 이름으로 읽히게")
	var g: Dictionary = HudText.group_inventory([{"id": "bolak", "size": 18.0}, {"id": "bolak", "size": 22.5}, {"id": "ureok", "size": 30.0}])
	_eq(g.size(), 2, "가방은 어종별로 묶음")
	_eq(g.bolak.count, 2, "볼락 두 마리")
	_eq(g.bolak.best, 22.5, "가장 큰 볼락")
	_eq(g.bolak.value, FishDB.value_of("bolak", 18.0) + FishDB.value_of("bolak", 22.5), "볼락 값 합")
	_eq(HudText.group_inventory([]), {}, "빈 가방")


func _test_day_flow() -> void:
	# 시간대 (11-19 저녁): 낮 낚시 06~17시 사이 하루 한 번 세 시간, 밤 21~23:30
	_eq(DayFlow.FISHING_SLOTS.size(), 2, "낚시 시간대는 낮과 밤 두 개")
	_eq(DayFlow.fishing_slot(6 * 60).get("id", ""), "day", "06:00 낮 낚시")
	_eq(DayFlow.can_fish(13 * 60), true, "한낮에도 낚시")
	_eq(DayFlow.can_fish(13 * 60, true), false, "낮 낚시는 하루 한 번")
	_eq(DayFlow.can_fish(22 * 60, true), true, "밤 낚시는 따로")
	_eq(DayFlow.can_fish(17 * 60), false, "17시부터는 영업 준비")
	_eq(DayFlow.can_fish(5 * 60), false, "새벽 5시는 아직")
	_eq(DayFlow.fishing_slot(22 * 60).get("id", ""), "night", "22:00 밤 낚시")
	_eq(DayFlow.fishing_end(6 * 60), 9 * 60, "낮 낚시는 세 시간")
	_eq(DayFlow.fishing_end(15 * 60), 17 * 60, "늦게 가면 17시에 끝")
	_eq(DayFlow.fishing_end(22 * 60), 23 * 60 + 30, "밤 낚시는 23:30까지")
	# 밤 낚시하면 늦잠
	_eq(DayFlow.wake_time(false), 6 * 60, "보통은 아침 6시 기상")
	_eq(DayFlow.wake_time(true), 8 * 60, "밤 낚시 뒤엔 8시 기상")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.night_fished = true
	gs.opened_today = true
	gs.end_day()
	_eq(gs.time_minutes, 8 * 60, "end_day: 밤 낚시 다음 날 늦잠")
	_eq(gs.night_fished or gs.opened_today, false, "end_day: 하루 표시 초기화")
	gs.end_day()
	_eq(gs.time_minutes, 6 * 60, "end_day: 그다음 날은 아침 6시")
	gs.free()
	# 가게
	_eq(DayFlow.can_open_shop(12 * 60, false), true, "낮에도 가게 열기(18시로 건너뜀)")
	_eq(DayFlow.can_open_shop(19 * 60, true), false, "이미 열었으면 못 엶")
	_eq(DayFlow.can_open_shop(22 * 60, false), false, "21시 넘으면 못 엶")
	# 값
	_eq(DayFlow.dish_price("bolak", 15.0) >= DayFlow.DISH_MIN, true, "구이 최소값")
	_eq(DayFlow.dish_price("gamseongdom", 40.0) > DayFlow.dish_price("bolak", 15.0), true, "감성돔 구이가 더 비쌈")
	_eq(DayFlow.special_tip(5000, 3) > DayFlow.special_tip(5000, 1), true, "별 많을수록 팁이 큼")
	var n := DayFlow.guest_count(5)
	_eq(n >= DayFlow.GUESTS_MIN and n <= DayFlow.GUESTS_MAX, true, "손님 수 범위")
	_eq(DayFlow.guest_count(5), n, "같은 날 같은 손님 수")
	# 보통 손님: 생선이 넉넉하면 모두 받고, 모자라면 돌아간다
	var many := []
	for i in 8:
		many.append({"id": "bolak", "size": 14.0 + i})
	var r := DayFlow.serve_regulars(5, many)
	_eq(r.served.size(), n, "생선 넉넉하면 다 받음")
	_eq(r.missed, 0, "돌아간 손님 없음")
	_eq(r.served[0].size, 21.0, "큰 생선부터 낸다")
	var sum := 0
	for g in r.served:
		sum += g.price
	_eq(r.sales, sum, "매출 합계")
	var few := DayFlow.serve_regulars(5, [{"id": "bolak", "size": 15.0}])
	_eq(few.served.size(), 1, "생선 하나면 한 명만")
	_eq(few.missed, n - 1, "나머지는 돌아감")
	_eq(DayFlow.serve_regulars(5, []).sales, 0, "생선 없으면 매출 0")
	# 특별 손님: 첫날은 없고 둘째 날부터 주문서 낸 사람
	_eq(DayFlow.special_guest(1).is_empty(), true, "첫날 특별 손님 없음")
	# 특별 손님 예약 (Vip, 12-03): 날마다가 아니라 사흘 전에 예고하고 온다
	var vg = load("res://scripts/autoload/game_state.gd").new()
	vg.flags["first_guest_done"] = true
	vg.flags["met_sundeok"] = true
	vg.flags["met_bokja"] = true
	vg.day = 2
	_eq(Vip.sync(vg), false, "둘째 날은 예고 없음")
	_eq(DayFlow.special_guest(2, vg.flags).is_empty(), true, "쪽지를 낸 날에도 VIP 예약이 없으면 특별 손님 없음")
	vg.day = Vip.FIRST_ANNOUNCE
	_eq(Vip.sync(vg), true, "첫 예고")
	var vp: Dictionary = Vip.plan(vg)
	_eq(int(vp.day), Vip.FIRST_ANNOUNCE + Vip.LEAD, "사흘 뒤 방문")
	_eq(Vip.LEAD >= 3, true, "최소 사흘 전 예고")
	_eq(vp.name in ["최순덕", "김복자"], true, "처음엔 만난 마을 사람")
	_eq(Vip.quest_row(vg).is_empty(), true, "예고 이야기를 보기 전엔 서랍에 없음")
	Vip.mark_told(vg)
	_eq(Vip.quest_row(vg).progress, "D-%d" % Vip.LEAD, "서랍에 D-n")
	_eq(Vip.announce_lines(vp).any(func(l): return str(l.text).contains(FishDB.get_fish(vp.fish).name)), true, "예고에 바라는 생선을 말함")
	_eq(vp.style in SpecialGuest.styles_ok(vg.flags, vp.fish), true, "메뉴에 있는 갈래만 바람")
	_eq(Vip.sync(vg), false, "예약이 있으면 새 예고 없음")
	var sgv := DayFlow.special_guest(int(vp.day), vg.flags)
	_eq(sgv.get("name", ""), vp.name, "그날 저녁 VIP가 온다")
	_eq(sgv.want.style == vp.style and sgv.want.trait == vp.trait, true, "미리 말한 바람으로 채점")
	_eq(DayFlow.special_guest(int(vp.day) - 1, vg.flags).is_empty(), true, "다른 날엔 오지 않음")
	vg.day = int(vp.day) + 1
	Vip.sync(vg)
	_eq(int(vg.flags.vip_served), 1, "방문을 셈")
	_eq(Vip.plan(vg).is_empty() and int(vg.flags.vip_next) > int(vp.day), true, "다음 예고 날을 잡음")
	# 평판이 오르고 마을 VIP를 여러 번 대접하면 외부 손님도 온다
	vg.flags["vip_served"] = Vip.OUTSIDER_AFTER
	vg.reputation = 0
	var outs := 0
	for dd in range(30, 60):
		vg.day = dd
		vg.flags.erase("vip_last")
		if Vip.is_outsider(Vip.pick(vg)):
			outs += 1
	_eq(outs, 0, "평판이 낮으면 외부 손님 없음")
	vg.reputation = 200
	for dd in range(30, 60):
		vg.day = dd
		if Vip.is_outsider(Vip.pick(vg)):
			outs += 1
	_eq(outs > 5, true, "평판이 오르면 외부 손님이 섞임")
	_eq(SpecialGuest.tone("도윤재"), "polite", "외부 손님은 존댓말")
	_eq(Orders.call_name("도윤재"), "윤재 사장님", "외부 손님 부르는 이름")
	# 안내
	_eq(DayFlow.next_hint(7 * 60, false).contains("낮 낚시"), true, "아침 안내: 낮 낚시 한 번")
	_eq(DayFlow.next_hint(13 * 60, false, true).contains("저녁 6시"), true, "낮 낚시를 했으면: 가게 여는 시각")
	_eq(DayFlow.next_hint(13 * 60, false, true).contains("마을"), true, "낮 안내: 마을 일")
	_eq(DayFlow.next_hint(7 * 60, false, false, 13 * 60).contains("13:00"), true, "물 좋은 때를 권함")
	# 시간 보내기
	var starts := {}
	for d in range(1, 30):
		var bs := Tide.best_start(d)
		starts[bs] = true
		_eq(bs >= 6 * 60 and bs + DayFlow.DAY_SESSION <= 17 * 60, true, "%d일 권하는 낚시 시각" % d)
		_eq(Flat.open_times(d).is_empty(), false, "%d일 갯벌에 들어갈 때가 있음" % d)
	_eq(starts.size() >= 5, true, "좋은 때가 날마다 다름")
	print("권하는 낚시 시작: ", range(1, 15).map(func(d): return Bus.clock(Tide.best_start(d))))
	var wgs = load("res://scripts/autoload/game_state.gd").new()
	wgs.day = 3
	_eq(WaitTime.options(wgs, 9 * 60), [], "첫 손님 전엔 없음")
	wgs.flags = {"first_guest_done": true, "met_bokja": true, "ev_bokja_diner": true, "flat_open": true, "ev_bokja_flat": true}
	wgs.day_fished = true
	var wo := WaitTime.options(wgs, 9 * 60)
	_eq(wo.any(func(o): return int(o.at) == 14 * 60 and str(o.text).contains("복자네")), true, "14시 밥집 이야기까지 쉬기")
	_eq(wo.any(func(o): return str(o.text).contains("갯벌")), true, "갯벌 물 빠질 때까지 쉬기")
	_eq(wo.all(func(o): return int(o.at) > 9 * 60 and int(o.at) < DayFlow.SHOP_OPEN), true, "지난 시각과 영업 시각은 없음")
	wgs.opened_today = true
	_eq(WaitTime.options(wgs, 9 * 60), [], "영업 뒤엔 없음")
	wgs.free()
	_eq(DayFlow.next_hint(21 * 60 + 30, true).contains("늦잠"), true, "밤 낚시 안내")


func _test_garden() -> void:
	_eq(CropDB.SLOTS, 4, "텃밭은 네 칸")
	for id in CropDB.CROPS:
		var c := CropDB.crop(id)
		_eq(c.price > 0 and c.days > 0 and c.amount > 0, true, "%s 값, 날, 양" % id)
	var g := CropDB.new_garden()
	_eq(g.size(), 4, "빈 칸 네 개")
	_eq(CropDB.stage(g[0], 1), CropDB.EMPTY, "처음엔 빈 칸")
	_eq(CropDB.plant_error(g, 4, "mu", {"mu": 1}), "없는 이랑이에요.", "다섯째 이랑은 없음")
	_eq(CropDB.plant_error(g, 0, "sugar", {"mu": 1}), "없는 씨앗이에요.", "없는 씨앗")
	_eq(CropDB.plant_error(g, 0, "mu", {}).contains("경자상회"), true, "씨앗이 없으면 못 심음")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.money = 50000
	gs.day = 3
	gs.seeds = {}
	for id in ["daepa", "mu", "baechu", "gochu", "kkaennip"]:
		_eq(Store.buy_seed(gs, id), "", "씨앗 사기 " + id)
	_eq(gs.money, 50000 - 1000 - 2000 - 3000 - 2000 - 1500, "씨앗 값이 나감")
	_eq(gs.plant_crop(0, "daepa"), "", "대파 심기")
	_eq(gs.plant_crop(1, "mu"), "", "무 심기")
	_eq(gs.plant_crop(2, "baechu"), "", "배추 심기")
	_eq(gs.plant_crop(3, "gochu"), "", "고추 심기")
	_eq(gs.seeds.has("daepa"), false, "뿌린 씨앗은 줄어듦")
	_eq(CropDB.kinds(gs.garden).size(), 4, "한 번에 네 종류")
	_eq(gs.plant_crop(0, "mu"), "이미 심은 이랑이에요.", "심은 이랑에는 못 심음")
	_eq(CropDB.stage(gs.garden[0], gs.day), CropDB.GROWING, "심은 날은 자라는 중")
	_eq(gs.harvest_crop(0), "", "덜 자라면 못 거둠")
	# 물을 안 주면 안 자란다
	gs.end_day()
	gs.end_day()
	_eq(CropDB.stage(gs.garden[0], gs.day), CropDB.GROWING, "물을 안 주면 안 자람")
	_eq(CropDB.thirsty(gs.garden, gs.day), 4, "물 줄 이랑 넷")
	# 날마다 물을 주면 days일 뒤에 다 자란다
	for i in 3:
		for k in 4:
			gs.water_crop(k)
		if i == 0:
			_eq(gs.water_crop(0), "오늘은 벌써 물을 줬어요.", "물은 하루 한 번")
		gs.end_day()
	_eq(CropDB.stage(gs.garden[0], gs.day), CropDB.READY, "대파는 물 이틀이면 다 자람")
	_eq(CropDB.stage(gs.garden[1], gs.day), CropDB.READY, "무는 물 사흘")
	_eq(CropDB.days_left(gs.garden[2], gs.day), 1, "배추는 하루 남음")
	_eq(gs.harvest_crop(0), "daepa", "대파 수확")
	_eq(int(gs.produce.get("daepa", 0)), 4, "대파 네 단")
	_eq(CropDB.stage(gs.garden[0], gs.day), CropDB.EMPTY, "거두면 빈 칸")
	_eq(gs.plant_crop(0, "kkaennip"), "", "빈 칸에 다시 심기")
	# 비료: 종류마다 효과 하나, 이랑마다 하나만
	for f in CropDB.FERT_ORDER:
		_eq(Store.buy_fert(gs, f), "", "비료 사기 " + f)
	_eq(Store.buy_fert(gs, "rich"), "", "풍년 비료 하나 더")
	_eq(gs.fertilize(0, "rich"), "", "풍년 비료 주기")
	_eq(gs.fertilize(0, "quick").contains("하나만"), true, "비료는 겹쳐 못 씀")
	_eq(CropDB.amount(gs.garden[0]), 9, "풍년 비료는 1.5배 (깻잎 6 → 9)")
	var q := CropDB.new_slot("maneul", 1)
	q.fert = "quick"
	_eq(CropDB.need(q), 4, "속성 비료는 물 줄 날 하루 덜 (마늘 5 → 4)")
	var m := CropDB.new_slot("baechu", 1)
	m.fert = "moist"
	m.water = [1, 3]
	_eq(CropDB.grown(m, 5), 4, "보습 비료는 물 준 다음 날도 자람")
	m.fert = ""
	_eq(CropDB.grown(m, 5), 2, "비료 없으면 물 준 날만")
	_eq(CropDB.stage({"crop": "mu", "day": 1}, 9), CropDB.READY, "예전 저장 칸은 날짜로 자람")
	_eq(load("res://scripts/autoload/game_state.gd").new().seeds.get("daepa", 0), 2, "처음엔 대파 씨앗 두 봉지")
	_eq(CropDB.row_art({}, 5, 0), "", "빈 이랑은 지도 조각 없음")
	for id in CropDB.CROPS:
		for st in [CropDB.GROWING, CropDB.READY]:
			for k in CropDB.SLOTS:
				var p := CropDB.ROW_ART_DIR + "%s_%s_%d.png" % [id, st, k]
				_eq(ResourceLoader.exists(p), true, "지도 조각 " + p.get_file())
	_eq(CropDB.row_art({"crop": "mu", "day": 1}, 1, 2).get_file(), "mu_growing_2.png", "자라는 무 조각")
	_eq(CropDB.row_art({"crop": "mu", "day": 1}, 9, 3).get_file(), "mu_ready_3.png", "다 자란 무 조각")
	gs.free()
	_eq(Locations.is_unlocked("garden", {}), true, "텃밭은 처음부터 열림")
	_eq(Locations.is_unlocked("coop", {}), false, "닭장은 처음엔 잠김")
	_eq(Locations.is_unlocked("coop", {"coop_open": true}), true, "이야기가 진행되면 닭장 열림")


func _test_save() -> void:
	var path := "user://test_save.dat"
	DirAccess.remove_absolute(path)
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(gs.has_save(path), false, "저장이 없으면 없다고")
	_eq(gs.load_game(path), false, "저장이 없으면 불러오기 실패")
	var names := SaveGame.fields(gs)
	_eq("money" in names and "garden" in names and "flags" in names, true, "돈, 텃밭, 진행 표시를 저장")
	_eq("vibration_on" in names or "_player_regex" in names, false, "설정과 안쪽 변수는 저장 안 함")
	gs.player_name = "하늘"
	gs.shop_name = "갯내음"
	gs.money = 123456
	gs.day = 7
	gs.time_minutes = 11 * 60 + 5
	gs.current_location = "breakwater"
	gs.inventory.append({"id": "ureok", "size": 31.4, "perfect": true})
	gs.dex["ureok"] = 31.4
	gs.owned_rods.append("rod_2")
	gs.equipped_rod = "rod_2"
	gs.baits["worm"] = 7
	gs.flags["first_guest_done"] = true
	gs.opened_today = true
	gs.reputation = 12
	gs.garden[1] = {"crop": "mu", "day": 6}
	gs.produce["daepa"] = 4
	gs.vibration_on = false
	_eq(gs.save_game(path), true, "저장")
	_eq(gs.has_save(path), true, "저장이 생김")

	var gs2 = load("res://scripts/autoload/game_state.gd").new()
	_eq(gs2.load_game(path), true, "불러오기")
	_eq(gs2.player_name, "하늘", "이름")
	_eq(gs2.shop_name, "갯내음", "가게 이름")
	_eq(gs2.money, 123456, "돈")
	_eq(typeof(gs2.money), TYPE_INT, "돈은 정수 그대로")
	_eq(gs2.day, 7, "날짜")
	_eq(gs2.time_minutes, 11 * 60 + 5, "시각")
	_eq(gs2.current_location, "breakwater", "있던 곳")
	_eq(gs2.inventory.size(), 1, "아이스박스")
	_eq(gs2.inventory[0].size, 31.4, "생선 크기")
	_eq(gs2.dex.get("ureok", 0.0), 31.4, "도감 기록")
	_eq(gs2.equipped_rod, "rod_2", "쓰던 낚싯대")
	_eq("rod_2" in gs2.owned_rods, true, "가진 낚싯대")
	_eq(gs2.bait_count("worm"), 7, "미끼 수")
	_eq(gs2.bait_count("krill") >= 0, true, "크릴 수 (예전 무제한은 창고 한 상자로)")
	_eq(gs2.has_flag("first_guest_done"), true, "진행 표시")
	_eq(gs2.opened_today, true, "오늘 가게를 열었는지")
	_eq(gs2.reputation, 12, "평판")
	_eq(CropDB.stage(gs2.garden[1], gs2.day), CropDB.GROWING, "텃밭에 심은 무")
	_eq(int(gs2.produce.get("daepa", 0)), 4, "거둔 채소")
	_eq(gs2.vibration_on, true, "설정은 진행 저장에 안 들어감")
	# 불러온 것은 복사본이라 저장한 쪽을 바꿔도 영향이 없다
	gs.inventory.clear()
	_eq(gs2.inventory.size(), 1, "불러온 값은 따로")

	# 새로 시작: 진행만 처음으로, 설정은 그대로
	gs2.vibration_on = false
	gs2.reset_game()
	_eq(gs2.money, 180000, "새로 시작하면 처음 돈")
	_eq(gs2.day, 1, "새로 시작하면 1일차")
	_eq(gs2.player_name, gs2.DEFAULT_PLAYER_NAME, "이름도 처음으로")
	_eq(gs2.inventory.is_empty() and gs2.flags.is_empty() and gs2.dex.is_empty(), true, "가방, 진행, 도감 비움")
	_eq(gs2.owned_rods, [GearDB.DEFAULT_ROD], "장비도 처음으로")
	_eq(CropDB.kinds(gs2.garden).size(), 0, "텃밭도 비움")
	_eq(gs2.vibration_on, false, "설정은 남음")

	# 형이 다른 값이나 모르는 항목이 섞여도 멀쩡한 것만 받는다
	var gs3 = load("res://scripts/autoload/game_state.gd").new()
	SaveGame.restore(gs3, {"money": "많음", "day": 4, "inventory": 3, "없는것": 1})
	_eq(gs3.money, 180000, "형이 다른 돈은 무시")
	_eq(gs3.day, 4, "멀쩡한 날짜는 받음")
	_eq(gs3.inventory.size(), 0, "형이 다른 가방은 무시")

	# 망가진 파일은 저장이 없는 것으로 본다
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("망가진 파일")
	f.close()
	_eq(gs3.has_save(path), false, "망가진 파일은 없는 셈")
	_eq(gs3.load_game(path), false, "망가진 파일은 불러오지 않음")
	DirAccess.remove_absolute(path)
	gs.free()
	gs2.free()
	gs3.free()
	_test_save_slots()


func _test_save_slots() -> void:
	var base := "user://test_slot"
	for n in range(1, SaveGame.SLOTS + 1):
		DirAccess.remove_absolute(SaveGame.slot_path(n, base))
	_eq(SaveGame.SLOTS >= 3, true, "저장 슬롯은 세 칸 이상")
	_eq(SaveGame.slot_path(1), SaveGame.PATH, "1번 슬롯은 예전 저장 파일 그대로")
	_eq(SaveGame.slot_path(2) != SaveGame.slot_path(3), true, "슬롯마다 다른 파일")
	_eq(SaveGame.latest_slot(base), 0, "저장이 없으면 최근 슬롯 없음")
	_eq(SaveGame.first_empty(base), 1, "빈 슬롯은 1번부터")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(SaveGame.fields(gs).has("save_slot"), false, "고른 슬롯 번호는 진행 저장에 안 들어감")
	gs.shop_name = "하나"
	gs.day = 3
	SaveGame.write(gs, SaveGame.slot_path(1, base))
	gs.shop_name = "셋"
	gs.day = 9
	SaveGame.write(gs, SaveGame.slot_path(3, base))
	var all := SaveGame.slots(base)
	_eq(all.size(), SaveGame.SLOTS, "슬롯 목록 길이")
	_eq(str(all[0].get("shop_name", "")), "하나", "1번 슬롯 내용")
	_eq(all[1].is_empty(), true, "2번 슬롯은 비어 있음")
	_eq(int(all[2].get("day", 0)), 9, "3번 슬롯 내용")
	_eq(SaveGame.latest_slot(base), 3, "가장 나중에 저장한 슬롯이 최근")
	_eq(SaveGame.first_empty(base), 2, "빈 슬롯 찾기")
	# 슬롯을 바꿔 불러오면 그 슬롯 내용
	var gs2 = load("res://scripts/autoload/game_state.gd").new()
	gs2.use_slot(9)
	_eq(gs2.save_slot, SaveGame.SLOTS, "슬롯 번호는 범위 안으로")
	gs2.use_slot(0)
	_eq(gs2.save_slot, 1, "슬롯 번호는 1부터")
	_eq(gs2.load_game(SaveGame.slot_path(1, base)), true, "1번 슬롯 불러오기")
	_eq(gs2.shop_name, "하나", "1번 슬롯 가게 이름")
	gs2.reset_game()
	gs2.use_slot(2)
	gs2.reset_game()
	_eq(gs2.save_slot, 2, "새로 시작해도 고른 슬롯은 그대로")
	# 지우기
	SaveGame.erase(SaveGame.slot_path(3, base))
	_eq(SaveGame.latest_slot(base), 1, "지운 슬롯은 빠짐")
	_eq(SaveGame.slots(base)[2].is_empty(), true, "지운 슬롯은 빈 칸")
	SaveGame.erase(SaveGame.slot_path(1, base))
	_eq(SaveGame.latest_slot(base), 0, "모두 지우면 최근 슬롯 없음")
	gs.free()
	gs2.free()



## 달력과 대출 상환
func _test_month() -> void:
	_eq(Calendar.text(1), "3월 1일 (월)", "1일차는 2027년 3월 1일 월요일")
	_eq(Calendar.short_text(31), "3월 31일", "3월은 31일까지")
	_eq(Calendar.short_text(32), "4월 1일", "32일차는 4월 1일")
	_eq(Calendar.short_text(62), "5월 1일", "4월은 30일까지")
	_eq(Calendar.season(1), "봄", "3월은 봄")
	_eq(Calendar.season(93), "여름", "6월은 여름")
	_eq(Calendar.is_month_start(32), true, "4월 1일은 달 첫날")
	_eq(Calendar.next_month_start(1), 32, "다음 상환일은 32일차")
	_eq(Loan.days_left(1), 7, "첫 고비는 8일차 월요일")
	_eq(Loan.days_left(8), 7, "낸 날부터 다시 이레")
	_eq(Loan.is_pay_day(1), false, "첫날은 안 냄")
	_eq(Loan.is_pay_day(8) and Loan.is_pay_day(15), true, "월요일마다")
	_eq(Calendar.date(8).weekday, 1, "8일차는 월요일")
	_eq(Loan.settle(1, 0, 100, 10, 0), {}, "첫날은 상환 없음")
	_eq(Loan.settle(20, 999999, 100, 10, 0), {}, "주 중간엔 상환 없음")
	var wk := Loan.weekly(550000)
	_eq(wk, 127000, "한 달 55만은 한 주 12만 7천")
	var ok := Loan.settle(8, 900000, 30000000, 550000, 0)
	_eq(ok.paid, wk + Loan.RENT + 12000, "통장이 넉넉하면 대출, 월세, 봄 공과금을 냄")
	_eq(ok.debt, 30000000 - wk, "갚은 만큼 대출이 줄어듦")
	_eq(ok.streak, 1, "제때 낸 주")
	var bad := Loan.settle(8, 100000, 30000000, 550000, 0, 3)
	_eq(bad.paid, 0, "모자라면 못 갚음")
	_eq(bad.arrears, 185000, "못 낸 돈은 밀림")
	_eq(bad.streak, 0, "밀리면 이어지던 주가 끊김")
	var catch_up := Loan.settle(15, 2000000, 30000000, 550000, 185000)
	_eq(catch_up.paid, 370000, "다음 주엔 밀린 돈까지 냄")
	_eq(catch_up.arrears, 0, "밀린 돈 정리")
	_eq(catch_up.debt, 30000000 - wk * 2, "밀린 대출 몫도 잔액에서 줄어듦")
	var cr := Loan.settle(29, 2000000, 30000000, 550000, 0, 3)
	_eq(cr.credit, Loan.CREDIT, "네 주 이어서 내면 깎아 줌")
	_eq(cr.debt, 30000000 - wk - Loan.CREDIT, "깎은 만큼 대출이 줄어듦")
	_eq(Loan.settle(8, 999999, 30000, 550000, 0).loan, 30000, "남은 대출보다 더 내지 않음")
	_eq(Loan.settle(8, 999999, 0, 550000, 0).paid, 58000, "대출을 다 갚아도 월세와 공과금은 나감")
	_eq(Loan.bills(Calendar.next_month_start(150)) > Loan.bills(8), true, "여름 공과금이 더 비쌈")
	_eq(Loan.header_text(9, 550000, 0, 30000000), "", "상환일이 멀면 헤더에 안 보임")
	_eq(Loan.header_text(12, 550000, 0, 30000000), "고정비 D-3 · 19만", "월요일이 가까우면 보임")
	_eq(Loan.notice(ok).contains("냈어요"), true, "고정비 알림")
	_eq(Loan.notice(bad).contains("못 냈어요"), true, "연체 알림")
	_eq(Loan.extra_amount(50000, 1000000), 0, "돈이 모자라면 더 못 갚음")
	_eq(Loan.extra_amount(500000, 30000), 30000, "남은 빚만큼만 더 갚음")

	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.day = 7
	gs.money = 900000
	gs.end_day()
	_eq(gs.day, 8, "월요일 아침")
	_eq(gs.money, 900000 - 185000, "고정비가 빠짐")
	_eq(gs.debt, 30000000 - wk, "대출 잔액")
	_eq(gs.pay_streak, 1, "제때 낸 주")
	_eq(gs.notices.size(), 1, "상환 알림이 쌓임")
	_eq(gs.pop_notices().size(), 1, "알림 꺼내기")
	_eq(gs.notices.size(), 0, "꺼내면 비움")
	gs.day = 14
	gs.money = 100000
	gs.end_day()
	_eq(gs.money, 100000, "모자라면 그대로")
	_eq(gs.arrears, 185000, "연체")
	_eq(gs.missed_payments, 1, "연체한 주 수")
	gs.money = 150000
	_eq(gs.pay_extra(), 100000, "집에서 더 갚기")
	_eq(gs.money, 50000, "더 갚은 돈이 빠짐")
	gs.free()


## 아이스박스 칸 수, 신선도, 주문 생선 보내기, 보통 손님 값 끝
func _test_icebox() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.day = 4
	gs.icebox_size = 3
	_eq(gs.store_catch({"id": "bolak", "size": 20.0}), {}, "자리가 있으면 들어감")
	_eq(gs.inventory[0].day, 4, "잡은 날을 적음")
	gs.store_catch({"id": "noraemi", "size": 25.0})
	gs.store_catch({"id": "ureok", "size": 30.0})
	_eq(gs.icebox_free(), 0, "꽉 참")
	var out: Dictionary = gs.store_catch({"id": "mangsang", "size": 13.0})
	_eq(out.id, "mangsang", "방금 잡은 게 제일 싸면 그걸 놓아줌")
	out = gs.store_catch({"id": "gamseongdom", "size": 40.0})
	_eq(out.id, "noraemi", "비싼 걸 잡으면 제일 싼 걸 놓아줌 (노래미가 볼락보다 쌈)")
	_eq(gs.inventory.size(), 3, "칸 수를 넘지 않음")
	# 신선도: 잡은 날 밤은 괜찮고, 다음 날 밤에 상한다
	gs.inventory = [{"id": "bolak", "size": 20.0, "day": 3}, {"id": "bolak", "size": 18.0, "day": 4}]
	_eq(gs.spoiling_tonight().size(), 1, "어제 잡은 건 오늘 밤 상함")
	gs.end_day()
	_eq(gs.inventory.size(), 1, "상한 생선은 버림")
	_eq(gs.inventory[0].day, 4, "오늘 잡은 건 남음")
	_eq(gs.notices.size(), 1, "상한 생선 알림")
	gs.free()

	# 주문을 다 채우면 그 생선을 보낸다 (저녁에 또 팔지 않게)
	var o := Orders.of(3)
	var g2 = load("res://scripts/autoload/game_state.gd").new()
	g2.flags = {"met_sundeok": true, "met_mansu": true, "met_junho": true, "met_kyungja": true, "met_bokja": true, "met_yongpal": true, "met_taesik": true}.duplicate()
	g2.day = 3
	for i in o.count:
		g2.store_catch({"id": o.fish, "size": o.min_cm + 1.0 + i})
	g2.store_catch({"id": o.fish, "size": o.min_cm - 2.0})
	for i in o.count:
		g2.offer_to_order(o.fish, o.min_cm + 1.0 + i)
	_eq(g2.order_done, true, "주문 완료")
	_eq(g2.inventory.size(), 1, "주문한 생선은 아이스박스에서 빠짐")
	_eq(g2.inventory[0].size, o.min_cm - 2.0, "조건에 안 맞는 건 남음")
	g2.free()

	# 비싼 고기도 구이로 팔 수 있지만 값 끝까지만 받는다. 제값은 회로
	_eq(DayFlow.too_pricey("gamseongdom", 40.0), true, "감성돔은 구이로는 제값을 못 받음")
	_eq(DayFlow.too_pricey("bolak", 20.0), false, "볼락은 괜찮음")
	for id in FishDB.FISH:
		_eq(DayFlow.grill_price(id, FishDB.FISH[id].max_cm) <= DayFlow.REGULAR_MAX, true, "%s 구이로 팔 수 있음" % id)
	_eq(DiningLogic.dish_price_of("gamseongdom", 40.0, "grill"), DayFlow.REGULAR_MAX, "감성돔 구이는 값 끝")
	_eq(DiningLogic.dish_price_of("gamseongdom", 40.0, "hoe"), DayFlow.dish_price("gamseongdom", 40.0), "감성돔 회는 제값")
	var r := DayFlow.serve_regulars(5, [{"id": "gamseongdom", "size": 40.0}, {"id": "bolak", "size": 20.0}])
	_eq(r.served.size(), 2, "감성돔도 팔림")
	_eq(r.served[0].price, DayFlow.REGULAR_MAX, "구이 값 끝")
	_eq(DayFlow.special_tip(90000, 3), DayFlow.SPECIAL_TIP_MAX, "특별 손님 팁에도 끝이 있음")
	_eq(DayFlow.DISH_MIN > DayFlow.DISH_COST, true, "가장 싼 접시도 재료비보다 비싸다")
	_eq(Orders.call_name("최순덕"), "순덕 할머니", "부르는 이름")
	for c in Orders.CUSTOMERS:
		_eq(c.react.size(), 3, "%s 반응 세 가지" % c.name)


func _test_market() -> void:
	_eq(Market.is_open(5 * 60), true, "새벽 5시 엶")
	_eq(Market.is_open(16 * 60 + 59), true, "오후 5시 전까지")
	_eq(Market.is_open(17 * 60), false, "오후 5시 닫음")
	_eq(Market.is_open(22 * 60), false, "밤엔 닫음")
	_eq(Market.price("bolak", 20.0) < DayFlow.dish_price("bolak", 20.0) - DayFlow.DISH_COST, true, "흔한 고기는 재료비를 빼도 식당이 더 남음")
	_eq(Market.price("gamseongdom", 45.0) > DayFlow.grill_price("gamseongdom", 45.0), true, "감성돔은 구이보다 시장이 더 남음")
	_eq(Market.better_here("gamseongdom", 45.0), true, "시장이 나은 고기 표시")
	_eq(Locations.get_loc("market").scene.is_empty(), false, "지도에서 시장으로 감")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.money = 0
	var e := {"id": "ureok", "size": 30.0, "day": 1}
	gs.inventory = [e, {"id": "bolak", "size": 15.0, "day": 1}]
	var got: int = gs.sell_fish(gs.inventory[0])
	_eq(got, Market.price("ureok", 30.0, gs.day), "판 값")
	_eq(gs.money, got, "돈이 들어옴")
	_eq(gs.sales_today, got, "장부 매출")
	_eq(gs.inventory.size(), 1, "판 생선은 빠짐")
	_eq(gs.sell_fish({"id": "ureok", "size": 99.0}), 0, "없는 생선은 못 팜")
	gs.free()


## 하루 서랍 내용
func _test_brief() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.flags["first_guest_done"] = true
	gs.day = 30
	gs.sales_today = 50000
	gs.spent_today = 8000
	gs.money = 700000
	gs.inventory = [{"id": "bolak", "size": 20.0, "day": 29}, {"id": "bolak", "size": 18.0, "day": 30}]
	gs.end_day()
	_eq(gs.yesterday_sales - gs.yesterday_spent, 42000, "어제 번 돈")
	_eq(gs.news_today.size(), 1, "상한 생선 소식이 서랍에 남음")
	gs.pop_notices()
	_eq(gs.news_today.size(), 1, "토스트를 띄워도 서랍 소식은 남음")
	gs.time_minutes = 6 * 60
	var b := DayBrief.build(gs)
	_eq(b.title, "3월 31일 (수) 오늘", "서랍 제목")
	_eq(b.stats[0].value, "42,000원", "맨 위 어제 번 돈")
	_eq(b.stats[2].name, "고정비 D-5", "다음 월요일 고정비")
	var names: Array = b.sections.map(func(s): return s.name)
	_eq(names, ["지금 할 일", "메인 이야기", "이번 주 도전", "오늘의 바다", "아침 소식"], "서랍 분류 (만난 사람이 없으면 오늘 부탁 없음)")
	var todo: Array = b.sections[0].rows
	_eq(todo[0].target, "breakwater", "아침 6시엔 먼저 낚시")
	_eq(todo[0].state, "~17:00", "낮 낚시 마감 시각")
	_eq(todo.any(func(r): return r.target == "market"), true, "시장 열려 있으면 팔기")
	_eq(todo.any(func(r): return r.target == "shop"), true, "저녁 장사")
	_eq(todo.any(func(r): return r.target == "home"), false, "아침엔 자러 가지 않음")
	gs.time_minutes = 21 * 60 + 30
	gs.opened_today = true
	todo = DayBrief.build(gs).sections[0].rows
	_eq(todo.map(func(r): return r.target), ["breakwater", "home"], "밤엔 밤 낚시나 잠")
	# 텃밭에 다 자란 줄
	gs.time_minutes = 13 * 60
	gs.garden[0] = {"crop": "daepa", "day": gs.day - 5}
	todo = DayBrief.build(gs).sections[0].rows
	_eq(todo.any(func(r): return r.target == "garden"), true, "다 자라면 거두기")
	# 돈이 모자란 채 상환일이 가까우면 빨강
	gs.money = 1000
	gs.day = 34
	_eq(DayBrief.build(gs).stats[2].tone, "bad", "상환 못 할 것 같으면 빨강")
	# 지도 아래 큰 단추 (12-01)
	gs.time_minutes = 7 * 60
	gs.day_fished = false
	gs.opened_today = false
	_eq(DayBrief.next_step(gs).target, "breakwater", "아침엔 큰 단추가 낚시")
	_eq(DayBrief.next_step(gs).label, "낚시 가기", "낚시 단추 이름")
	gs.opened_today = true
	gs.time_minutes = 22 * 60 + 30
	var late := DayBrief.next_step(gs)
	_eq(Locations.LIST.has(late.target) and not str(late.label).is_empty(), true, "장사 뒤에도 큰 단추가 갈 곳이 있음")
	_eq(DayBrief.gold_count(gs) >= 0, true, "챙길 것 수")
	gs.free()
	_eq(FishLine.stage({"day": 5}, 5).name, "활어", "오늘 잡은 생선")
	_eq(FishLine.stage({"day": 4}, 5).name, "선어 · 오늘 밤까지", "어제 잡은 생선")


func _test_coop() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.day = 4
	gs.money = 10000
	_eq(Locations.is_unlocked("coop", gs.flags), false, "닭장은 처음엔 잠김")
	_eq(Coop.current_quest(gs), 0, "첫 부탁")
	_eq(Coop.give(gs), "아직 모자라요.", "생선이 없으면 못 드림")
	gs.inventory.append({"id": "mangsang", "size": 20.0, "day": 4})
	_eq(Coop.have_count(gs, Coop.QUESTS[0].need), 1, "아무 생선 한 마리")
	_eq(Coop.give(gs), "", "첫 부탁 들어줌")
	_eq(gs.inventory.size(), 0, "생선을 드림")
	_eq(Coop.current_quest(gs), -1, "하루에 하나만")
	gs.end_day()
	_eq(Coop.current_quest(gs), 1, "다음 날 둘째 부탁")
	gs.produce["daepa"] = 3
	_eq(Coop.give(gs), "", "대파 드림")
	_eq(int(gs.produce["daepa"]), 1, "대파 두 단 빠짐")
	gs.end_day()
	gs.inventory.append({"id": "bolak", "size": 18.0, "day": gs.day})
	gs.inventory.append({"id": "noraemi", "size": 25.0, "day": gs.day})
	_eq(Coop.give(gs), "아직 모자라요.", "볼락 한 마리로는 모자람")
	gs.inventory.append({"id": "bolak", "size": 16.0, "day": gs.day})
	_eq(Coop.give(gs), "", "볼락 두 마리 드림")
	_eq(gs.inventory.size(), 1, "볼락만 빠지고 노래미는 남음")
	_eq(Locations.is_unlocked("coop", gs.flags), true, "부탁 셋을 들어주면 닭장 열림")
	_eq(gs.hens, 2, "병아리 두 마리")
	_eq(Coop.current_quest(gs), -1, "부탁 끝")
	_eq(Coop.collect(gs), 0, "처음엔 달걀 없음")
	_eq(Coop.feed(gs), "", "모이 주기")
	_eq(Coop.feed(gs), "오늘은 벌써 모이를 줬어요.", "하루 한 번")
	gs.end_day()
	_eq(gs.coop_eggs, 2, "모이 먹은 닭은 알을 하나씩")
	gs.end_day()
	_eq(gs.coop_eggs, 2, "모이를 안 준 날은 알이 없음")
	_eq(Coop.collect(gs), 2, "달걀 두 개 줍기")
	_eq(int(gs.produce["egg"]), 2, "주운 달걀은 모아 둠")
	for i in 5:
		Coop.feed(gs)
		gs.end_day()
	_eq(gs.coop_eggs, Coop.EGG_MAX, "안 주우면 여섯 개까지만")
	gs.chicken_feed = 0
	_eq(Coop.feed(gs), "모이가 다 떨어졌어요.", "모이 없음")
	gs.money = 10000
	_eq(Coop.buy_feed(gs), "", "모이 한 포대 사기")
	_eq(gs.chicken_feed, Coop.FEED_PACK, "열 번 분")
	gs.free()



## 봄 첫 주 이야기 사건과 잡담
func _test_story() -> void:
	var f := {"first_guest_done": true}
	_eq(Story.pending("breakwater", 1, 6 * 60, f).is_empty(), true, "첫날엔 만수 사건 없음")
	_eq(Story.pending("breakwater", 2, 6 * 60, f).get("id", ""), "mansu_mend", "둘째 날 아침 방파제에서 만수")
	_eq(Story.pending("breakwater", 2, 22 * 60, f).is_empty(), true, "밤엔 만수가 없음")
	_eq(Story.pending("breakwater", 5, 6 * 60, f).get("id", ""), "mansu_mend", "앞 사건을 먼저 봄")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.flags = f.duplicate()
	Story.finish(Story.pending("breakwater", 2, 6 * 60, gs.flags), gs)
	_eq(gs.has_flag("met_mansu"), true, "만수를 만남")
	_eq(gs.has_flag("ev_mansu_mend"), true, "본 사건 표시")
	_eq(Story.pending("breakwater", 3, 6 * 60, gs.flags).is_empty(), true, "같은 사건은 한 번만")
	_eq(Story.pending("breakwater", 5, 6 * 60, gs.flags).get("id", ""), "mansu_tide", "닷새째 물때 이야기")
	_eq(Story.pending("market", 2, 9 * 60, {}).get("id", ""), "yongpal_first", "시장 첫 방문에 용팔")
	gs.free()
	var ids := {}
	for ev in Story.all():
		_eq(ids.has(ev.id), false, "사건 이름 겹침 없음 %s" % ev.id)
		ids[ev.id] = true
		_eq(Locations.LIST.has(ev.place), true, "%s 장소가 있음" % ev.id)
		_eq(ev.lines.size() + ev.get("yes_lines", []).size() >= 3, true, "%s 대사" % ev.id)
		if ev.has("offer"):
			for k in ["title", "need", "reward"]:
				_eq(str(ev.offer.get(k, "")).is_empty(), false, "%s 부탁 창 %s" % [ev.id, k])
			_eq(ev.yes_lines.size() >= 2, true, "%s 받은 뒤 대사" % ev.id)
			_eq(ev.lines.any(func(l): return Errands.DECLINE.has(l.speaker)), true, "%s 부탁하는 사람" % ev.id)
		for l in ev.lines + ev.get("yes_lines", []) + ev.get("after_lines", []):
			_eq(str(l.speaker) in ["", "{player}", "은행 직원", "최세라"] or Friends.PEOPLE.has(l.speaker), true, "%s 말하는 사람 이름 통일 %s" % [ev.id, l.speaker])
			_eq(l.text.contains("—") or l.text.contains("ㅡ"), false, "줄표 없음 %s" % ev.id)
	# 개인 이야기는 모두 받을지 고른다. 거절하면 오늘은 안 묻고 내일 다시 묻는다 (12-22)
	for oid in ["haesol_hw_start", "mansu_tide", "junho_app_ask", "kyungja_ledger_ask", "taesik_excel_ask"]:
		_eq(Story.all().filter(func(e): return e.id == oid)[0].has("offer"), true, "%s 받을지 고름" % oid)
	var og = load("res://scripts/autoload/game_state.gd").new()
	og.day = 5
	og.flags = {"met_haesol": true}
	var oe: Dictionary = Story.pending("school", 5, 15 * 60, og.flags)
	Story.decline(oe, og)
	_eq(og.flags.get("hw_haesol", false), false, "거절하면 시작 안 함")
	_eq(Story.pending("school", 5, 15 * 60, og.flags), {}, "오늘은 다시 안 물음")
	_eq(Story.pending("school", 6, 15 * 60, og.flags).get("id", ""), "haesol_hw_start", "내일 다시 물음")
	og.free()
	for eid in Errands.LIST:
		_eq(Errands.DECLINE.has(Errands.LIST[eid].who), true, "%s 거절 대답" % eid)
	for q in Coop.QUESTS:
		for l in q.ask + q.thanks:
			_eq(l.speaker, "최순덕", "순덕 할머니 이름 통일")
	for place in Story.SMALL_TALK:
		_eq(Locations.LIST.has(place), true, "잡담 장소 %s" % place)
		_eq(Story.small_talk(place, 3).is_empty(), false, "%s 잡담" % place)
	_eq(Story.small_talk("없는곳", 1), [], "잡담 없는 곳")
	# 해솔: 복자를 만난 뒤 사흘째 오후 밥집에서 처음 만나고, 분교가 열리고, 지도에 걷기 시작한다
	var hf := {"met_bokja": true, "ev_bokja_diner": true}
	_eq(Story.pending("diner", 6, 15 * 60, {}).get("id", ""), "bokja_diner", "복자를 먼저 만남")
	_eq(Story.pending("diner", 3, 10 * 60, hf).get("id", ""), "bokja_flat", "사흘째 오전엔 해솔 대신 복자가 갯벌 얘기")
	_eq(Story.pending("diner", 6, 10 * 60, hf).get("id", "") != "haesol_first", true, "오전엔 학교 가서 없음")
	_eq(Story.pending("diner", 6, 15 * 60, hf).get("id", ""), "haesol_first", "사흘째부터 오후 밥집에서 해솔")
	_eq(Locations.is_unlocked("school", hf), false, "만나기 전엔 분교 잠김")
	_eq(Walkers.active(15 * 60, hf).any(func(w): return w.id == "haesol"), false, "만나기 전엔 지도에 없음")
	var hgs = load("res://scripts/autoload/game_state.gd").new()
	hgs.flags = hf.duplicate()
	Story.finish(Story.pending("diner", 6, 15 * 60, hf), hgs)
	_eq(Locations.is_unlocked("school", hgs.flags), true, "만나면 분교 열림")
	_eq(Walkers.active(15 * 60, hgs.flags).any(func(w): return w.id == "haesol"), true, "만난 뒤 오후엔 지도에서 걷기")
	_eq(Walkers.active(10 * 60, hgs.flags).any(func(w): return w.id == "haesol"), false, "오전엔 학교")
	_eq(Story.small_talk("school", 3).is_empty(), false, "분교 잡담")
	_eq(Portraits.path("김해솔") != "", true, "해솔 얼굴 그림")
	# 〈해솔이의 숙제〉: 분교 → 자랑 세 곳 → 방파제 첫 볼락 → 다음 날 분교 발표 → 밥집 복자
	hgs.flags["met_yongpal"] = true
	hgs.flags["met_kyungja"] = true
	hgs.flags["ev_yongpal_first"] = true
	hgs.flags["ev_kyungja_store"] = true
	hgs.day = 7
	_eq(Story.pending("lookout", 7, 15 * 60, hgs.flags).is_empty(), true, "숙제 받기 전엔 전망대 사건 없음")
	_eq(Story.pending("school", 3, 15 * 60, hgs.flags).is_empty(), true, "사흘째엔 숙제 안 받음")
	_eq(Story.pending("school", 7, 10 * 60, hgs.flags).is_empty(), true, "오전엔 수업 중")
	var hw: Dictionary = Story.pending("school", 7, 15 * 60, hgs.flags)
	_eq(hw.get("id", ""), "haesol_hw_start", "이레째 오후 분교에서 숙제")
	Story.finish(hw, hgs)
	_eq(Story.pending("breakwater", 7, 15 * 60, hgs.flags).get("id", "") == "hw_fishing", false, "자랑 셋 모으기 전엔 낚시 안 함")
	_eq(Story.pending("market", 7, 18 * 60, hgs.flags).is_empty(), true, "시장 닫은 뒤엔 없음")
	for p in [["lookout", "hw_lookout"], ["market", "hw_market"], ["store", "hw_store"]]:
		var e: Dictionary = Story.pending(p[0], 7, 15 * 60, hgs.flags)
		_eq(e.get("id", ""), p[1], "자랑 %s" % p[0])
		Story.finish(e, hgs)
	var fe: Dictionary = Story.pending("breakwater", 7, 15 * 60, hgs.flags)
	_eq(fe.get("id", ""), "hw_fishing", "자랑 셋 뒤 방파제에서 해솔 첫 볼락")
	Story.finish(fe, hgs)
	_eq(Story.pending("school", 7, 16 * 60, hgs.flags).is_empty(), true, "발표는 다음 날")
	hgs.day = 8
	var de: Dictionary = Story.pending("school", 8, 15 * 60, hgs.flags)
	_eq(de.get("id", ""), "haesol_hw_done", "다음 날 분교에서 발표")
	Story.finish(de, hgs)
	var be: Dictionary = Story.pending("diner", 8, 12 * 60, hgs.flags)
	_eq(be.get("id", ""), "haesol_bokja_thanks", "밥집에서 복자가 고마워함")
	Story.finish(be, hgs)
	_eq(hgs.has_flag("recipe_fish_fry"), true, "생선튀김 비법")
	_eq(Story.pending("school", 9, 15 * 60, hgs.flags).is_empty(), true, "숙제는 한 번만")
	hgs.free()


## 견제의 이득과 손해, 회수, 거리별 어종, 어종 버릇
func _test_fishing_depth() -> void:
	var S := FishingLogic.State
	# 흘러가면 포인트에서 벗어나 판정이 내려간다
	var a := _new_logic(41)
	a.forgiving = false
	a.catch_count = 1
	a.point_depth = 0.5
	a.state = S.CHARGING
	a.power = 0.5 / a.cast_mult
	a.release()
	_eq(a.cast_grade, "nice", "포인트에 떨어짐")
	_run_until(a, [S.WAITING], func(_x): return false, 2.0)
	a._timer = 999.0
	for i in 60 * 8:
		a.update(1.0 / 60.0, false, false)
	_eq(a.cast_grade != "nice", true, "흘러가면 NICE가 사라짐 (%s)" % a.cast_grade)
	_eq(a.slipped(), true, "벗어났다고 알림")
	# 견제를 짧게 끊어 잡으면 그대로, 오래 잡으면 찌가 끌려온다
	var b := _new_logic(42)
	b.point_depth = 0.5
	b.state = S.CHARGING
	b.power = 0.5 / b.cast_mult
	b.release()
	_run_until(b, [S.WAITING], func(_x): return false, 2.0)
	b._timer = 999.0
	var p0 := b.cast_power
	for i in 60:
		b.update(1.0 / 60.0, false, true)
	_eq(is_equal_approx(b.cast_power, p0), true, "1초 견제는 괜찮음")
	_eq(b.over_mend, false, "아직 안 당김")
	for i in 60 * 2:
		b.update(1.0 / 60.0, false, true)
	_eq(b.over_mend, true, "오래 잡으면 너무 당김")
	_eq(b.cast_power < p0, true, "찌가 발밑 쪽으로 끌려옴")
	# 조용할 때 누르면 회수: 연속 PERFECT를 깨지 않는다
	var c := _new_logic(43)
	c.perfect_streak = 2
	_cast(c)
	c.nibble = 0.0
	c.press()
	_eq(c.fail_reason, "retrieved", "회수")
	_eq(c.perfect_streak, 2, "회수는 실패로 치지 않음")
	_eq(FishingLogic.fail_message("retrieved").is_empty(), false, "회수 안내")
	# 거리별 대표 어종
	var night := {"brightness": 0.0, "bait": "krill", "weather": "sunny"}
	var day := {"brightness": 1.0, "bait": "krill", "weather": "sunny"}
	_eq(FishDB.top_at(night, 0.1), "bolak", "어두운 발밑은 볼락")
	_eq(FishDB.top_at(day, 0.95) != "bolak", true, "밝은 먼 물은 볼락이 아님 (%s)" % FishDB.top_at(day, 0.95))
	# 어종 버릇
	for id in FishDB.FISH:
		_eq(FishDB.habit_text(id).is_empty(), false, "%s 버릇 설명" % id)
	_eq(FishDB.get_fish("bolak").beat > FishDB.get_fish("mangsang").beat, true, "볼락 박자가 망상어보다 잘다")
	# 박자: 볼락은 같은 시간에 망상어보다 박자가 더 많이 돈다
	var beats := {}
	for id in ["bolak", "mangsang"]:
		var bl := _new_logic(90)
		bl.forgiving = false
		bl.force_first_fish = id
		_cast(bl)
		_run_until(bl, [S.BITE], func(_x): return false, 20.0)
		bl.press()
		for i in 180:
			if bl.state == S.REELING:
				bl.update(1.0 / 60.0, bl.tension < 0.5)
		beats[id] = bl.beat_ticks
	_eq(beats.bolak > beats.mangsang, true, "볼락 박자 %d > 망상어 %d" % [beats.bolak, beats.mangsang])
	# 쏨뱅이: 힘이 다 빠지기 전에 한 번 바위틈으로 처박고, 한번 지치면 체력이 되살아나지 않는다 (12-22)
	var sb := _new_logic(91)
	sb.forgiving = false
	sb.force_first_fish = "ssombaengi"
	_cast(sb)
	_run_until(sb, [S.BITE], func(_x): return false, 20.0)
	sb.press()
	sb.move = ""
	sb.fish_hp = FishingLogic.HOLE_HP
	sb.update(1.0 / 60.0, true)
	_eq(sb.move_incoming(), "dive", "쏨뱅이 마지막 처박기 예고")
	for i in 40:
		if sb.move != "dive":
			sb.update(1.0 / 60.0, true)
	_eq(sb.hole_dived and not sb.exhausted and sb.move == "dive", true, "쏨뱅이 마지막 처박기")
	var runs := sb.run_count
	sb._end_move()
	sb.moves_left = 0
	sb.update(1.0 / 60.0, true)
	_eq(sb.run_count, runs, "처박기는 한 번만")
	# 어느 고기든 싸우는 동안 체력은 줄기만 한다 (손을 떼도, 발밑까지 와도)
	for id in FishDB.FISH:
		var hpl := _new_logic(700 + hash(id) % 50)
		hpl.forgiving = false
		hpl.force_first_fish = id
		_cast(hpl)
		_run_until(hpl, [S.BITE], func(_x): return false, 20.0)
		hpl.press()
		var hp_last := hpl.fish_hp
		var grew := false
		var revived := false
		var was_tired := false
		for i in 1800:
			if hpl.state != S.REELING:
				break
			hpl.steer = -hpl.run_dir
			hpl.steer_y = 1.0 if hpl.move == "dive" else 0.0
			hpl.update(1.0 / 60.0, hpl.move != "run" and hpl.tension < 0.7)
			grew = grew or hpl.fish_hp > hp_last
			revived = revived or (was_tired and hpl.state == S.REELING and not hpl.exhausted)
			was_tired = hpl.exhausted
			hp_last = hpl.fish_hp
		_eq(grew or revived, false, "%s 체력은 다시 차지 않는다" % id)
	# 망상어: 거의 늘 같은 쪽으로 차고 나간다
	var same := 0
	var total := 0
	for sd in 6:
		var m := _new_logic(120 + sd)
		m.forgiving = false
		m.force_first_fish = "mangsang"
		_cast(m)
		_run_until(m, [S.BITE], func(_x): return false, 20.0)
		m.press()
		m.moves_left = 9
		m.fish_hp = 1.0
		var prev := 0
		var last_count := 0
		for i in 1200:
			if m.state != S.REELING:
				break
			m.update(1.0 / 60.0, m.tension < 0.5)
			if m.run_count != last_count and m.run_dir != 0:
				if prev != 0:
					total += 1
					if m.run_dir == prev:
						same += 1
				prev = m.run_dir
				last_count = m.run_count
	_eq(total > 0 and same * 10 >= total * 6, true, "망상어는 같은 쪽으로 (%d/%d)" % [same, total])
	# 우럭은 물자마자 파고든다
	var u := _new_logic(44)
	u.forgiving = false
	u.force_first_fish = "ureok"
	_cast(u)
	_run_until(u, [S.BITE], func(_x): return false, 20.0)
	u.press()
	_eq(u.fish_id, "ureok", "우럭")
	for i in 65: # 챔질 판정 글자를 읽을 틈(1초)과 예고(WARN_TIME)를 준 뒤 곧바로
		u.update(1.0 / 60.0, true)
	_eq(u.run_count >= 1, true, "우럭은 물자마자 차고 나감")
	# 학공치는 가볍고 바늘털이를 하지 않는다 (실제 습성)
	var jumped := 0
	for sd in 6:
		var h := _new_logic(60 + sd)
		h.force_first_fish = "hakgongchi"
		_cast(h)
		_run_until(h, [S.BITE], func(_x): return false, 20.0)
		h.press()
		var t := 0.0
		while h.state == S.REELING and t < 20.0:
			h.update(1.0 / 60.0, h.tension < 0.6)
			t += 1.0 / 60.0
		jumped += h.jumps
	_eq(jumped, 0, "학공치는 바늘털이를 안 함")
	# 농어는 바늘털이를 한다. 뛰는 동안 손을 떼고 있으면 빠진다
	var nj := 0
	var nlost := 0
	for sd in 12:
		var hn := _new_logic(90 + sd)
		hn.forgiving = false
		hn.force_first_fish = "nongeo"
		_cast(hn)
		_run_until(hn, [S.BITE], func(_x): return false, 20.0)
		hn.press()
		var tn := 0.0
		while hn.state == S.REELING and tn < 25.0:
			hn.update(1.0 / 60.0, hn.jump_t <= 0.0 and hn.tension < 0.6)
			tn += 1.0 / 60.0
		nj += hn.jumps
		if hn.fail_reason == "jumped":
			nlost += 1
	_eq(nj > 0, true, "농어 바늘털이 (%d번)" % nj)
	_eq(nlost > 0, true, "바늘털이 때 손을 떼면 놓침 (%d번)" % nlost)
	_eq(FishDB.must_release("nongeo", 30.0), true, "농어 30cm 이하는 놓아줌")
	_eq(FishDB.season_mult("nongeo", 1) < FishDB.season_mult("nongeo", 6), true, "농어는 겨울보다 여름")
	_eq(FishDB.FISH.hakgongchi.strength < FishDB.FISH.bolak.strength, true, "학공치는 볼락보다 힘이 약함")
	# 철: 학공치는 겨울 고기라 여름엔 거의 없다. 여름에도 노래미는 남는다
	_eq(FishDB.weight_of("hakgongchi", {"month": 1}) > FishDB.weight_of("hakgongchi", {"month": 7}) * 10.0, true, "학공치는 겨울에 많고 여름엔 거의 없음")
	_eq(FishDB.season_mult("noraemi", 7) >= 0.3, true, "여름에도 노래미는 나옴")
	_eq(FishDB.weight_of("bolak", {}) == FishDB.weight_of("bolak", {"month": 0}), true, "달을 안 주면 철을 안 따짐")
	_eq(DexInfo.season_text([1, 2, 3, 11, 12]), "11월~3월", "제철 구간 (해를 넘김)")
	_eq(DexInfo.season_text([3, 4, 5, 10, 11]), "3월~5월, 10월~11월", "제철 구간 둘")
	_eq(DexInfo.season_text(range(1, 13)), "사계절", "사계절")
	var summer_hak := 0
	for dd in range(120, 200):
		if Orders.of(dd).get("fish", "") == "hakgongchi" and Calendar.date(dd).month in [6, 7, 8]:
			summer_hak += 1
		for po in Board.posted_on(dd):
			if po.get("item", "") == "hakgongchi" and Calendar.date(dd).month in [6, 7, 8]:
				summer_hak += 1
	_eq(summer_hak, 0, "여름엔 학공치 주문과 의뢰가 없음")
	# 낚시 화면 마감: 낮은 시작하고 세 시간 (11시에 시작하면 14시)
	_eq(DayFlow.session_end(11 * 60), 14 * 60, "11시 낮 낚시는 14시까지")
	_eq(DayFlow.session_end(15 * 60 + 30), 17 * 60, "늦게 시작하면 17시까지")
	_eq(DayFlow.session_end(21 * 60), 23 * 60 + 30, "밤 낚시는 23:30까지")
	# 통발에 든 작은 고기는 아이스박스에 넣지 않고 놓아준다
	var gs_trap = load("res://scripts/autoload/game_state.gd").new()
	gs_trap.trap_fish = [{"id": "bolak", "size": 13.0, "day": 3}, {"id": "bolak", "size": 20.0, "day": 3}]
	var hauled: Array = gs_trap.haul_traps()
	_eq(gs_trap.inventory.size(), 1, "통발 작은 볼락은 놓아줌")
	_eq(hauled[0].get("released", false), true, "놓아준 통발 고기 표시")
	_eq(gs_trap.reputation, 1, "놓아주면 평판 +1")
	_eq(gs_trap.flags.get("first_release", false), true, "처음 놓아준 날 일지")
	for k in 5:
		var rel := {"id": "mangsang", "size": 14.0, "released": true}
		gs_trap.caught_today.append(rel)
		gs_trap.reward_release(rel)
	_eq(gs_trap.reputation, GameState.RELEASE_REP_MAX, "놓아주기 평판은 하루 %d까지" % GameState.RELEASE_REP_MAX)
	gs_trap.free()
	# 활어 수조: 경자상회에서 한 단계씩, 넣은 고기는 상하지 않고 꺼내면 싱싱하다
	var gt = load("res://scripts/autoload/game_state.gd").new()
	gt.money = 0
	_eq(gt.buy_tank(), "돈이 모자라요.", "수조 돈 모자람")
	gt.money = 1000000
	_eq(gt.tank_level, 0, "처음엔 수조 없음")
	_eq(gt.buy_tank(), "", "1단계 수조")
	_eq(gt.tank_level, 1, "건너뛰지 않고 1단계")
	_eq(Tank.slots(gt.tank_level), 2, "1단계는 두 마리")
	gt.buy_tank()
	gt.buy_tank()
	_eq(gt.tank_level, 3, "차례로 3단계")
	_eq(gt.buy_tank(), "더 좋은 수조는 없어요.", "끝 단계")
	gt.tank_level = 1
	gt.day = 5
	gt.inventory = [{"id": "bolak", "size": 20.0, "day": 4}, {"id": "ureok", "size": 30.0, "day": 5}, {"id": "noraemi", "size": 18.0, "day": 5}, {"id": "gamseongdom", "size": 30.0, "day": 5}]
	_eq(gt.tank_put(gt.inventory[0]), false, "어제 잡은 선어는 수조에 못 넣음")
	gt.end_day()
	_eq(gt.tank.size(), 2, "밤에 오늘 잡은 활어 중 두 마리를 수조로")
	_eq(gt.tank.any(func(e): return e.id == "gamseongdom") and gt.tank.any(func(e): return e.id == "ureok"), true, "값진 고기부터 살림")
	_eq(gt.inventory.size(), 1, "선어 볼락은 상해서 버리고 노래미는 남음")
	_eq(Freshness.name_of(gt.inventory[0], gt.day), "선어", "밤을 넘긴 노래미는 선어")
	gt.end_day()
	_eq(gt.tank.size(), 2, "수조 고기는 다음 날에도 살아 있음")
	_eq(Freshness.of(gt.tank[0], gt.day), Freshness.LIVE, "수조 고기는 활어")
	_eq(gt.tank_take(gt.tank[0]), true, "꺼내기")
	_eq(Freshness.of(gt.inventory[0], gt.day), Freshness.LIVE, "꺼낸 날은 활어")
	_eq(gt.tank_put(gt.inventory[0]), true, "꺼낸 날은 다시 넣을 수 있음")
	gt.free()
	# 포획금지체장: 이하는 놓아줘야 한다 (수산자원관리법 시행령 별표 2)
	_eq(FishDB.must_release("bolak", 15.0), true, "볼락 15cm는 놓아줌")
	_eq(FishDB.must_release("bolak", 15.1), false, "볼락 15.1cm는 가져감")
	_eq(FishDB.must_release("ureok", 23.0), true, "우럭 23cm는 놓아줌")
	_eq(FishDB.must_release("gamseongdom", 24.0), true, "감성돔 24cm는 놓아줌")
	_eq(FishDB.must_release("hakgongchi", 15.0), false, "학공치는 금지체장 없음")
	# 망상어는 보통 먹지 않는 고기: 싸고, 주문과 의뢰, 선물로 찾지 않는다
	_eq(FishDB.is_bycatch("mangsang"), true, "망상어는 잡어")
	_eq(FishDB.value_of("mangsang", 25.0) < FishDB.value_of("bolak", 15.5), true, "큰 망상어도 작은 볼락보다 쌈")
	var mang_ask := 0
	for dd in range(2, 120):
		if Orders.of(dd).get("fish", "") == "mangsang":
			mang_ask += 1
		for po in Board.posted_on(dd):
			if po.get("item", "") == "mangsang":
				mang_ask += 1
	_eq(mang_ask, 0, "망상어 주문과 의뢰는 없음")
	var dl_m := DiningLogic.new()
	dl_m.inventory = [{"id": "mangsang", "size": 22.0}, {"id": "bolak", "size": 16.0}]
	_eq(dl_m.pick_fish(), 1, "손님상엔 볼락부터")
	dl_m.inventory = [{"id": "mangsang", "size": 22.0}]
	_eq(dl_m.pick_fish(), 0, "망상어도 굳이 내려면 낼 수 있음")
	for who_f in Friends.PEOPLE:
		_eq("fish:mangsang" in Friends.person(who_f).get("like", []) + Friends.person(who_f).get("love", []), false, "%s는 망상어 선물을 반기지 않음" % who_f)
	_eq(Portraits.path("???"), "", "??? 이름표만으로는 그림 없음")
	_eq(Portraits.path("mansu").is_empty(), false, "그림 id로도 찾음 (who)")
	_eq(FishDB.legal_text("bolak"), "볼락 15cm 이하는 법으로 놓아줘야 해요", "금지체장 안내")
	for id in FishDB.FISH:
		var fo: Dictionary = FishDB.FISH[id]
		if fo.has("legal_cm"):
			_eq(snappedf(lerpf(fo.min_cm, fo.max_cm, 0.25), 1.0) > fo.legal_cm, true, "%s 주문 최소 크기는 금지체장보다 큼" % id)
	# 지친 물고기는 감아도 장력이 오르지 않는다
	var e := _new_logic(80)
	e.forgiving = false
	_cast(e)
	_run_until(e, [S.BITE], func(_x): return false, 20.0)
	e.press()
	e.fish_hp = 0.0
	e.tension = 0.8
	e.update(1.0 / 60.0, true)
	_eq(e.exhausted, true, "지침")
	var start := e.tension
	var top := start
	for i in 120:
		e.update(1.0 / 60.0, true)
		top = maxf(top, e.tension) if e.state == S.REELING else top
	_eq(top <= start + 0.0001, true, "지친 뒤 감아도 장력이 오르지 않음 (%.3f → %.3f)" % [start, top])
	_eq(e.state == S.CAUGHT or e.tension < start, true, "알맞은 장력으로 돌아옴")


## 장부 일지와 도감 자세히
func _test_journal() -> void:
	_eq(Journal.line([], 0, 0, 0).contains("못 잡고"), true, "아무것도 안 한 날")
	_eq(Journal.line([], 5, 40000, 4000), "5마리 잡고 36,000원 남겼다.", "숫자로 짓는 한 줄")
	_eq(Journal.line([{"p": 1, "text": "a"}, {"p": 3, "text": "b"}, {"p": 2, "text": "c"}], 5, 0, 0), "b", "가장 중요한 메모")
	_eq(Journal.caught_text({"mangsang": 2, "bolak": 4}), "볼락 4, 망상어 2", "잡은 고기 한 줄 (도감 순서)")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.day = 12
	gs.caught_today = [{"id": "bolak", "size": 15.0}, {"id": "bolak", "size": 17.0}]
	gs.sales_today = 30000
	gs.note("처음으로 볼락을 잡았다.", 3)
	gs.note("그냥 메모", 1)
	gs.end_day()
	_eq(gs.journal.size(), 1, "하루가 끝나면 한 장")
	_eq(gs.journal[0].day, 12, "그날 날짜")
	_eq(gs.journal[0].caught, {"bolak": 2}, "잡은 고기 셈")
	_eq(gs.journal[0].line, "처음으로 볼락을 잡았다.", "오늘의 한 줄")
	_eq(gs.notes_today.size(), 0, "다음 날 메모 비움")
	# 주문을 채우면 메모가 남는다
	gs.flags["met_sundeok"] = true
	var o: Dictionary = gs.today_order()
	for i in o.count:
		gs.offer_to_order(o.fish, o.min_cm + 1.0)
	_eq(gs.notes_today.size(), 1, "주문 메모")
	gs.free()
	# 도감 자세히
	for id in FishDB.FISH:
		_eq(DexInfo.facts(id).size() >= 5, true, "%s 낚는 요령" % id)
	_eq(DexInfo.facts("bolak")[1][1], "어두운 새벽과 밤", "볼락은 어두울 때")
	_eq(DexInfo.facts("hakgongchi")[0][1], "중간", "학공치는 방파제 앞 중간 거리")
	_eq(DexInfo.facts("ureok").back()[0], "버릇", "우럭 버릇")
	_eq(Locations.is_unlocked("hall", {"chapter2_done": true}), false, "마을회관은 할 일이 생길 때까지 잠김")


## 줄다리기 화면 T2: 장력을 낚싯대 휨, 대 끝 빛, 줄 처짐으로 바꾸는 규칙 (FightView)
func _test_fight_view() -> void:
	var slack := FishingLogic.TENSION_SLACK
	var danger := FishingLogic.TENSION_DANGER
	# 휨은 장력을 따라 끊김 없이 커진다
	var prev := -1.0
	var smooth := true
	var rising := true
	for i in 101:
		var b := FightView.rod_bend(i / 100.0)
		if b < prev:
			rising = false
		if prev >= 0.0 and b - prev > 0.05:
			smooth = false
		prev = b
	_eq(rising, true, "휨은 장력이 오를수록 커짐")
	_eq(smooth, true, "휨은 단계 없이 부드럽게 바뀜")
	_eq(FightView.rod_bend(0.0) < 0.1, true, "느슨하면 거의 곧음")
	_eq(FightView.rod_bend(0.5) > 0.3 and FightView.rod_bend(0.5) < 0.68, true, "알맞으면 활처럼")
	_eq(FightView.rod_bend(danger) >= 0.68, true, "위험하면 크게 꺾임")
	_eq(FightView.rod_bend(1.0), 1.0, "끝까지 당기면 최대 휨")
	_eq(FightView.rod_bend(1.7), 1.0, "범위를 넘어도 최대 휨")
	# 장력 게이지 구간: 아래부터 느슨, 알맞음, 드랙, 위험 (대 끝 빛과 붉은 줄은 2026-11-12 뺐다)
	_eq(FightView.gauge_zone(slack * 0.5), "slack", "느슨 구간")
	_eq(FightView.gauge_zone(0.4), "good", "알맞음 구간")
	_eq(FightView.gauge_zone(FishingLogic.TENSION_WARN + 0.01), "drag", "드랙 구간")
	_eq(FightView.gauge_zone(danger + 0.01), "danger", "위험 구간")
	_eq(FightView.gauge_zone(1.0), "danger", "끝까지 차면 위험")
	_eq(FightView.gauge_zones().size(), 4, "게이지는 네 구간")
	# 줄: 느슨할 때만 처진다
	_eq(FightView.line_sag(0.0), FightView.SAG_MAX, "장력 없으면 줄이 가장 처짐")
	_eq(FightView.line_sag(slack), 0.0, "알맞음부터 줄이 곧음")
	_eq(FightView.line_sag(0.9), 0.0, "위험해도 줄은 곧음")
	# 드랙: 위험 구간에서는 릴이 줄을 내줘 물고기가 멀어진다
	var dl := FishingLogic.new()
	dl.rng.seed = 7
	dl.force_first_fish = "bolak"
	dl.state = FishingLogic.State.BITE
	dl.bite_depth = 0.5
	dl._timer = 1.0
	dl.press()
	dl.run_dir = 0
	dl._rest_time = 99.0
	dl.distance = 0.5
	dl.tension = 0.95
	dl.update(0.1, false)
	_eq(dl.drag_slip, true, "위험 구간이면 드랙이 줄을 내줌")
	_eq(dl.distance > 0.5, true, "드랙이 미끄러지면 물고기가 멀어짐 (%.3f)" % dl.distance)
	dl.tension = 0.4
	dl.update(0.1, false)
	_eq(dl.drag_slip, false, "알맞으면 드랙 멈춤")
	# 남은 줄 숫자
	_eq(FightView.line_meters(1.0, 1.0), 30, "가장 멀리 던지면 30m")
	_eq(FightView.line_meters(0.5, 0.6), 9, "절반 감으면 9m")
	_eq(FightView.line_meters(0.0, 0.6), 0, "다 감으면 0m")
	# 누른 채 끈 거리 → 버티기. 물고기가 오른쪽으로 가면 왼쪽으로 끌어야 버틴다
	_eq(FightView.steer_from_drag(0.0, 110.0), 0.0, "제자리면 버티기 없음")
	_eq(FightView.steer_from_drag(-400.0, 110.0), -1.0, "많이 끌어도 -1까지")
	var st := FightView.steer_from_drag(-60.0, 110.0)
	_eq(st * 1.0 <= -FishingLogic.COUNTER_STEER, true, "왼쪽으로 60px 끌면 오른쪽으로 가는 물고기를 버팀")
	_eq(FightView.steer_from_drag(-20.0, 110.0) <= -FishingLogic.COUNTER_STEER, false, "살짝 끈 건 버티기가 아님")


## 손님 SD: 반응 시트 세 칸 자르기, 별 수에 따른 몸짓
func _test_guest_sd() -> void:
	# 빈 열이 1/3, 2/3 근처에 있으면 그 자리에서 자른다
	var cols := PackedFloat32Array()
	cols.resize(300)
	for x in 300:
		cols[x] = 5.0
	cols[95] = 0.0
	cols[210] = 1.0
	_eq(GuestSD.find_cuts(cols), [0, 95, 210, 300], "가장 빈 열에서 자름")
	# 빈 열이 범위 밖이면 3등분 자리 그대로
	cols.fill(5.0)
	cols[10] = 0.0
	_eq(GuestSD.find_cuts(cols), [0, 100, 200, 300], "빈 열이 멀면 3등분")
	_eq(GuestSD.id_for("김복자"), "bokja", "주문 손님 이름으로 그림 id")
	_eq(GuestSD.id_for("모르는 사람"), "", "모르는 사람은 그림 없음")
	_eq(GuestSD.has_sheet(""), false, "id 없으면 시트 없음")
	_eq(GuestSD.pose_for_stars(3), "happy", "별 셋이면 만족")
	_eq(GuestSD.pose_for_stars(2), "stand", "별 둘이면 그냥 서 있음")
	_eq(GuestSD.pose_for_stars(1), "sad", "별 하나면 아쉬움")


func _fish_box(n: int) -> Array:
	var box := []
	for i in n:
		box.append({"id": "bolak", "size": 18.0 + i, "day": 1})
	return box


## 영업 한 판을 돌린다. good이면 사람처럼 잘하는 자동 플레이(주문 받기, 나르기, 치우기), 아니면 아무것도 누르지 않는다
func _run_dining(d: DiningLogic, good: bool) -> void:
	var t := 0.0
	while not d.is_over() and t < 400.0:
		if good:
			d.autoplay(1.0 / 30.0, 0.2, true)
		d.update(1.0 / 30.0)
		t += 1.0 / 30.0


## 저녁 영업: 손님이 앉아 주문, 자동 조리, 들고 가서 서빙 (DiningLogic)
func _test_dining() -> void:
	var names := ["동네 아저씨", "민박 손님"]
	var a := DiningLogic.new()
	a.setup(4, _fish_box(DiningLogic.GUESTS_MAX + 1), names)
	var b := DiningLogic.new()
	b.setup(4, _fish_box(DiningLogic.GUESTS_MAX + 1), names)
	_eq(a.schedule.size(), b.schedule.size(), "같은 날은 손님 수가 같음")
	_eq(a.schedule.size() >= DiningLogic.GUESTS_MIN and a.schedule.size() <= DiningLogic.GUESTS_MAX, true, "손님 수 범위 (%d)" % a.schedule.size())
	_eq(a.schedule[a.schedule.size() - 1].t <= DiningLogic.OPEN_SECONDS * DiningLogic.LAST_ARRIVAL, true, "마지막 손님은 문 닫기 전에")
	# 잘하면 다 받고 화난 손님 없음
	var n := a.schedule.size()
	_run_dining(a, true)
	_eq(a.served.size(), n, "잘 나르면 손님 다 받음 (%d/%d)" % [a.served.size(), n])
	_eq(a.angry, 0, "잘 나르면 화난 손님 없음")
	_eq(a.missed, 0, "생선 넉넉하면 돌아간 손님 없음")
	_eq(a.inventory.size(), DiningLogic.GUESTS_MAX + 1 - n, "쓴 만큼 아이스박스에서 빠짐")
	# 손님은 무리 지어 온다: 2초 안에 잇달아 들어오는 손님이 있다
	var bunched := 0
	for i in range(1, b.schedule.size()):
		if b.schedule[i].t - b.schedule[i - 1].t < 2.0:
			bunched += 1
	_eq(bunched > 0, true, "손님이 무리 지어 옴 (%d)" % bunched)
	var hearts := a.served.filter(func(e): return e.heart).size()
	_eq(hearts > 0, true, "빨리 받으면 하트 (%d)" % hearts)
	var sum := 0
	for e in a.served:
		sum += e.price + e.tip
	_eq(a.sales, sum, "매출 = 받은 값 합")
	_eq(a.is_over(), true, "영업이 끝남")
	_eq(a.time < DiningLogic.OPEN_SECONDS, true, "손님을 다 받으면 문 닫기 전에 끝남 (%.0f초)" % a.time)
	# 손님은 문에서 걸어 들어와 자리에 닿아야 주문한다
	for i in DiningLogic.SEATS.size():
		var path := DiningLogic.entry_path(i)
		_eq(path[path.size() - 1], DiningLogic.SEATS[i], "%d번 자리까지 가는 길 끝은 자리" % i)
		_eq(path[0], DiningLogic.LANE[DiningLogic.ENTRY_LANE], "%d번 길은 문 앞 길에서 시작" % i)
		_eq(path[path.size() - 2], DiningLogic.SPOTS[i], "%d번 손님은 서빙 자리를 거쳐 앉음" % i)
	var wk := DiningLogic.new()
	wk.setup(4, _fish_box(12), names)
	while wk.guests.is_empty():
		wk.update(1.0 / 30.0)
	_eq(wk.guests[0].state, DiningLogic.GuestState.WALKING, "들어온 손님은 먼저 걷는다")
	_eq(wk.queue.is_empty(), true, "걷는 동안은 주문 없음")
	for k in 300:
		wk.update(1.0 / 30.0)
	_eq(wk.guests[0].state, DiningLogic.GuestState.SEATED, "10초 안에 자리에 앉음")
	_eq([wk.wants_order(0), wk.queue.has(0)], [true, false], "앉으면 주문을 기다림 (받기 전엔 굽지 않음)")
	_eq(wk.guests[0].pos, DiningLogic.SEATS[wk.guests[0].seat], "앉은 자리에 서 있음")
	# 빈자리를 고루 쓴다 (한쪽부터 채우지 않는다)
	var sides := {}
	for g in a.guests:
		sides["L" if DiningLogic.SEATS[g.seat].x < 0.5 else "R"] = true
	_eq(sides.size(), 2, "손님이 홀 양쪽에 고루 앉음")
	# 이름 없는 손님 그림: 이름마다 정해진 그림, 모르는 이름도 다섯 중 하나
	_eq(GuestSD.face_for("물질 마친 해녀"), "guest_haenyeo" if GuestSD.has_sheet("guest_haenyeo") else GuestSD.face_for("물질 마친 해녀"), "해녀 손님 그림")
	for gname in DayFlow.GUESTS:
		_eq(GuestSD.has_sheet(GuestSD.face_for(gname)), true, "%s 그림 있음" % gname)
	_eq(GuestSD.has_sheet(GuestSD.face_for("처음 보는 사람")), true, "모르는 이름도 그림 있음")
	# 걷기 칸: 옆 4~7, 위로 뒤 2·3, 아래로 앞 0·1
	_eq(GuestSD.walk_cell(Vector2.RIGHT, 0.0) >= 4, true, "옆으로 걸으면 옆모습 칸")
	_eq(GuestSD.walk_cell(Vector2.UP, 0.0) in [2, 3], true, "위로 걸으면 뒷모습 칸")
	_eq(GuestSD.walk_cell(Vector2.DOWN, 0.0) in [0, 1], true, "아래로 걸으면 앞모습 칸")
	# 가만히 있으면 손님이 화나서 가고, 굽지 않은 생선은 돌아온다
	var c := DiningLogic.new()
	c.setup(4, _fish_box(12), names)
	_run_dining(c, false)
	_eq(c.served.size(), 0, "안 나르면 아무도 못 받음")
	_eq(c.angry, c.guests.size(), "안 나르면 다 화나서 감")
	_eq(c.pass_dishes.size() <= DiningLogic.PASS_MAX, true, "내놓는 자리는 세 접시까지")
	_eq(c.pass_dishes.is_empty(), true, "간 손님 접시는 내놓는 자리에서 치움")
	var q := DiningLogic.new()
	q.setup(4, _fish_box(3), names)
	q.guests = [{"name": "x", "seat": 0, "fish": "bolak", "size": 20.0, "entry": {"id": "bolak", "size": 20.0}, "price": 9000, "state": DiningLogic.GuestState.SEATED, "wait": 0.0, "eat": 0.0, "cooked": false}]
	q.queue = [0]
	q._leave_angry(0)
	_eq([q.inventory.size(), q.queue.size()], [4, 0], "굽기 전에 간 손님 생선은 아이스박스로")
	_eq(c.cooking.is_empty(), true, "간 손님 생선은 화구에서 내림")
	# 생선튀김: 비법을 모르면 다 구이, 배우면 손님 일부가 튀김을 시키고 값을 더 낸다
	_eq(a.served.filter(func(x): return x.dish == "fry").size(), 0, "비법 없으면 튀김 주문 없음")
	var fr := DiningLogic.new()
	fr.fry = true
	fr.setup(4, _fish_box(DiningLogic.GUESTS_MAX + 1), names)
	var fr_n := fr.schedule.size()
	_run_dining(fr, true)
	var fried := fr.served.filter(func(x): return x.dish == "fry")
	_eq(fried.size() > 0 and fried.size() < fr_n, true, "비법을 배우면 일부만 튀김 (%d/%d)" % [fried.size(), fr_n])
	_eq(fr.served.size(), fr_n, "튀김이 섞여도 잘 나르면 다 받음")
	_eq(DiningLogic.dish_price_of("bolak", 20.0, "fry") > DiningLogic.dish_price_of("bolak", 20.0, "grill"), true, "튀김이 구이보다 비쌈")
	_eq(DiningLogic.dish_price_of("bolak", 20.0, "grill"), DayFlow.dish_price("bolak", 20.0), "구이 값은 그대로")
	_eq(ResourceLoader.exists("res://assets/art/" + Catalog.dish_art(DiningLogic.dish_art_id("bolak", "fry")) + ".png"), true, "튀김 그림 있음")
	var fs := DiningLogic.new()
	fs.guests = [{"fish": "bolak", "dish": "fry"}, {"fish": "bolak", "dish": "grill"}, {"fish": "bolak"}]
	_eq([fs.same_order(0, 1), fs.same_order(1, 2)], [false, true], "튀김 접시는 구이 손님에게 못 냄")
	# 생선이 없으면 재료 소진으로 문을 닫는다 (평판 깎이는 돌아간 손님 없음)
	var e0 := DiningLogic.new()
	e0.setup(4, [], names)
	var e0_n := e0.schedule.size()
	_run_dining(e0, true)
	_eq([e0.sold_out, e0.missed, e0.sales], [true, 0, 0], "생선 없으면 바로 재료 소진")
	_eq(e0.turned_away, e0_n, "못 받은 손님 수 (%d)" % e0_n)
	_eq(e0.is_over(), true, "재료 소진이면 영업 끝")
	# 두 마리뿐이면 둘만 받고 닫는다
	var f := DiningLogic.new()
	f.setup(4, _fish_box(2), names)
	var f_n := f.schedule.size()
	_run_dining(f, true)
	_eq(f.served.size(), 2, "생선 두 마리면 둘만")
	_eq([f.missed, f.turned_away, f.sold_out], [0, f_n - 2, true], "나머지는 재료 소진으로 못 받음")
	# 비싼 생선도 낸다. 회 손님이 없으면 싱싱한 것은 아낀다
	var g := DiningLogic.new()
	g.setup(4, [{"id": "gamseongdom", "size": 40.0}], names)
	_eq(g.pick_fish(), 0, "감성돔은 회로 나감")
	g.raw_left = 0
	_eq(g.pick_fish(), -1, "회 손님이 없으면 아껴 둠")
	# 값: 빨리 받으면 더, 아슬아슬하면 덜
	var fine := ServicePlan.settle("normal", 10000, "perfect", true)
	_eq([fine.price, fine.tip, fine.level], [10000, 2500, 2], "노릇하고 빠르면 음식값 그대로에 팁")
	_eq(ServicePlan.settle("normal", 10000, "good", false).tip, 0, "보통이면 팁 없음")
	_eq([ServicePlan.settle("normal", 10000, "perfect", false, true).price, ServicePlan.settle("normal", 10000, "perfect", false, true).tip], [10000, 0], "너무 늦으면 팁 없음")
	_eq(ServicePlan.settle("normal", 10000, "perfect", true, false, 3).tip, 3100, "하트를 이으면 팁이 늘어남")
	_eq(DiningLogic.cook_time(30.0) > DiningLogic.cook_time(15.0), true, "큰 고기는 더 오래 구움")
	# 고르고 갖다주기: 같은 생선을 시킨 손님이면 누구에게 줘도 되고 다른 요리는 안 받는다
	var h := DiningLogic.new()
	h.guests = [
		{"name": "a", "seat": 0, "fish": "bolak", "size": 18.0, "entry": {}, "price": 6000, "state": DiningLogic.GuestState.SEATED, "wait": 0.0, "eat": 0.0, "cooked": true, "quality": "perfect"},
		{"name": "b", "seat": 4, "fish": "bolak", "size": 19.0, "entry": {}, "price": 6000, "state": DiningLogic.GuestState.SEATED, "wait": 0.0, "eat": 0.0, "cooked": false, "quality": ""},
		{"name": "c", "seat": 8, "fish": "noraemi", "size": 20.0, "entry": {}, "price": 7000, "state": DiningLogic.GuestState.SEATED, "wait": 0.0, "eat": 0.0, "cooked": false, "quality": ""},
	]
	h.pass_dishes = [0]
	h.queue = [1, 2]
	_eq(h.deliver_to(0), "none", "고른 접시가 없으면 못 냄")
	_eq(h.select(0), true, "접시 고르기")
	_eq(h.selected, 0, "고른 접시")
	_eq(h.deliver_to(2), "wrong", "다른 요리를 시킨 손님은 안 받음")
	_eq(h.deliver_to(1), "ok", "같은 볼락을 시킨 다른 손님에게 줌")
	_eq([h.pass_dishes, h.queue, h.guests[1].quality, h.guests[0].quality], [[1], [0, 2], "perfect", ""], "두 손님 주문을 맞바꿈")
	_eq(h.tasks.size(), 1, "할 일 하나")
	for i in 120:
		h.update(1.0 / 30.0)
	_eq(h.guests[1].state, DiningLogic.GuestState.EATING, "걸어가서 냄")
	_eq(h.served[0].quality, "perfect", "노릇한 접시 값")
	_eq(h.select(0), false, "내놓는 자리에 없는 접시는 못 고름")
	# 다 먹고 간 자리는 치워야 손님이 앉는다
	var dz := DiningLogic.new()
	dz.dirty = {3: true}
	_eq(dz.free_seats().has(3), false, "빈 그릇 자리엔 못 앉음")
	_eq(dz.clear_seat(5), false, "깨끗한 자리는 치울 것 없음")
	_eq(dz.clear_seat(3), true, "빈 그릇 치우러 감")
	_eq(dz.clear_seat(3), false, "같은 자리를 두 번 맡지 않음")
	for i in 200:
		dz.update(1.0 / 30.0)
	_eq([dz.dirty.is_empty(), dz.free_seats().has(3), dz.task.is_empty()], [true, true, true], "치우고 홀 자리로 돌아옴")
	_eq(dz.player.distance_to(DiningLogic.HALL_HOME) < 0.001, true, "주인공은 홀 자리에서 기다림")
	# 손님 앞까지 가는 길은 길(LANE)을 따라 서빙 자리로, 돌아올 때도 길로 홀 자리까지
	_eq([DiningLogic.SEATS.size(), DiningLogic.SEAT_VIEW.size(), DiningLogic.SEAT_FLIP.size(), DiningLogic.SPOTS.size(),
		DiningLogic.PLATE_SPOTS.size(), DiningLogic.SEAT_ACCESS.size()], [16, 16, 16, 16, 16, 16], "홀 16석 자리표 길이가 맞음")
	for i in DiningLogic.SEATS.size():
		var go := DiningLogic._path_to_guest(DiningLogic.HALL_HOME, i)
		_eq(go[go.size() - 1], DiningLogic.serve_spot(i), "%d번 손님에게 가는 길 끝은 서빙 자리" % i)
		_eq(DiningLogic.LANE.has(go[0]), true, "%d번 손님에게 갈 때 길로 먼저 감" % i)
		var back := DiningLogic._path_home(i, DiningLogic.HALL_HOME)
		_eq(back[back.size() - 1], DiningLogic.HALL_HOME, "%d번 자리에서 홀 자리로 돌아옴" % i)
		if DiningLogic.SEAT_VIEW[i] == "back":
			_eq(Shop4.SEAT_STOOL[i] >= 0, true, "%d번 뒷모습 손님은 스툴 덮개가 있음" % i)
			var st: Array = Shop4.STOOLS[Shop4.SEAT_STOOL[i]]
			_eq(absf(DiningLogic.SEATS[i].x * DiningLogic.W - float(st[1])) < 1.0, true, "%d번 자리는 그 스툴 가운데" % i)
		_eq(Shop4.SEAT_KEY[i] > 0.0, true, "%d번 자리 그리는 순서" % i)
	var kp := DiningLogic._path_to_guest(DiningLogic.COOK_SPOT, 0)
	_eq(kp[0], DiningLogic.KITCHEN_EXIT, "주방에서 나갈 땐 주방 출구로")
	# 알바가 서빙을 맡으면 알아서 갖다준다
	var al := DiningLogic.new()
	al.setup(4, _fish_box(12), names)
	al.apply_staff({"serve": {"id": "yeoul", "level": 3}, "order": {"id": "taemin", "level": 3}, "clean": {"id": "bonghui", "level": 3}})
	al.place_staff()
	_run_dining(al, false)
	_eq(al.served.size() > 0, true, "주인공이 가만히 있어도 알바 셋이 손님을 받음 (%d)" % al.served.size())
	_eq(al.angry <= 1, true, "알바 셋이면 화난 손님이 거의 없음 (%d)" % al.angry)
	# 조이스틱: 가운데는 멈춤, 미는 쪽으로, 원판 끝까지 밀면 세기 1
	_eq(Joystick.dir_from(Vector2(3, 2), 100.0), Vector2.ZERO, "조이스틱 가운데는 멈춤")
	_eq(Joystick.dir_from(Vector2(0, -100), 100.0), Vector2.UP, "끝까지 위로 밀면 위로 세기 1")
	_eq(Joystick.dir_from(Vector2(300, 0), 100.0), Vector2.RIGHT, "원판 밖이어도 세기 1까지")
	var half := Joystick.dir_from(Vector2(-50, 0), 100.0)
	_eq(half.x < 0.0 and half.length() < 1.0 and half.length() > 0.3, true, "반만 밀면 반쯤 (%.2f)" % half.length())


## 식당 가구 슬롯: 상점에서 산 의자, 장식을 자리마다 갈아 끼운다 (ShopDecor)
func _test_shop_decor() -> void:
	var decor := {}
	var owned := []
	_eq(DiningLogic.SEATS.size(), 16, "손님 자리 16석 (식당 4안)")
	var chairs := ShopDecor.slots().filter(func(s): return s.kind == "chair").size()
	_eq(chairs, 16, "의자 슬롯은 자리마다")
	_eq(ShopDecor.item_in(decor, "chair_3"), "chair_basic", "안 놓으면 기본 의자")
	_eq(ShopDecor.item_in(decor, "bar_0"), "bar_none", "바 위는 기본 빈 자리")
	_eq(ShopDecor.art_of("bar_none"), "", "빈 자리는 그리지 않음")
	_eq(ShopDecor.art_of("chair_wood"), "decor/chair_wood", "그림 경로")
	_eq(ShopDecor.place(decor, owned, "chair_0", "chair_wood"), false, "안 산 의자는 못 놓음")
	owned.append("chair_wood")
	_eq(ShopDecor.place(decor, owned, "chair_0", "chair_wood"), true, "산 의자 놓기")
	_eq(ShopDecor.place(decor, owned, "bar_0", "chair_wood"), false, "의자를 바 위에 놓을 순 없음")
	_eq(ShopDecor.place(decor, owned, "nope", "chair_wood"), false, "없는 슬롯")
	_eq(ShopDecor.place_all(decor, owned, "chair", "chair_wood"), 16, "의자 한 번에 바꾸기")
	_eq(ShopDecor.place(decor, owned, "wall_0", "wall_none"), true, "기본 물건은 사지 않아도 놓음")
	decor["bar_1"] = "chair_wood" # 망가진 저장값
	_eq(ShopDecor.item_in(decor, "bar_1"), "bar_none", "종류가 틀린 값은 기본으로")
	# 편한 의자는 손님이 더 오래 기다려 준다
	var comfort := ShopDecor.seat_comfort(decor)
	_eq(comfort[0], 5.0, "나무 의자 편안함")
	var d := DiningLogic.new()
	d.seat_bonus = comfort
	_eq(d.patience_of(0), DiningLogic.PATIENCE + 5.0, "편한 의자 자리는 더 참음")
	_eq(d.patience_of(99), DiningLogic.PATIENCE, "모르는 자리는 기본")
	_eq(ShopDecor.item_in(decor, "table"), "", "4안은 바 슬롯 없음 (Shop4 낱장)")
	_eq(ShopDecor.slots().filter(func(s): return s.kind == "lamp").size(), 0, "4안은 천장 등을 Shop4가 그림")
	for sl in ShopDecor.slots():
		_eq(sl.pos.x >= 0.0 and sl.pos.x <= 1.0 and sl.pos.y >= 0.0 and sl.pos.y <= 1.0, true, "%s 자리는 배경 안" % sl.id)
	for k in ShopDecor.SHOP_KINDS:
		_eq(ShopDecor.slots().any(func(s): return s.kind == k), true, "상점 종류 %s는 자리가 있음" % k)
	for k in ShopDecor.DRAWN_KINDS:
		_eq(ShopDecor.SHOP_KINDS.has(k), true, "그리는 종류 %s는 상점에 있음" % k)
	# 4안 자리: 그리는 종류는 모두 순서(key)가 있고, 손님 서빙 자리와 겹치지 않는다
	for sl in ShopDecor.EXTRA_SLOTS:
		_eq(sl.has("key"), true, "%s 그리는 순서" % sl.id)
		var big := ""
		for id in ShopDecor.items_of(sl.kind):
			if not ShopDecor.art_of(id).is_empty() and ArtSlot.has_art(ShopDecor.art_of(id)):
				big = ShopDecor.art_of(id)
		if big.is_empty():
			continue
		var r := ShopDecor.draw_rect(sl, (load(ArtSlot.art_path(big)) as Texture2D).get_size())
		for i in DiningLogic.SPOTS.size():
			var sp: Vector2 = DiningLogic.SPOTS[i] * Shop4.SIZE
			_eq(r.has_point(sp), false, "%s 자리가 %d번 서빙 자리를 막지 않음" % [sl.id, i])
	var wr := ShopDecor.draw_rect({"kind": "wall", "pos": Vector2(0.5, 0.5)}, Vector2(100, 200))
	_eq(wr.get_center().y, 0.5 * Shop4.SIZE.y, "벽 장식은 가운데 기준")
	var pr := ShopDecor.draw_rect({"kind": "plant", "pos": Vector2(0.5, 0.5)}, Vector2(100, 200))
	_eq([pr.end.y, pr.size.y], [0.5 * Shop4.SIZE.y, 112.0], "화분은 아래 가운데 기준, 높이 112")
	# 저장된다
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(SaveGame.fields(gs).has("shop_decor") and SaveGame.fields(gs).has("owned_decor"), true, "가구는 저장됨")
	gs.free()


## 감성돔은 장비 덕을 덜 본다: 단계가 오를수록 장력이 덜 오르지만, 보통 고기보다 덜 준다
func _test_gear_help() -> void:
	var prev := 2.0
	var mono := true
	for tier in range(1, 11):
		var l := FishingLogic.new()
		GearDB.apply(l, "rod_%d" % tier, "reel_%d" % tier)
		l.fish_id = "gamseongdom"
		var g := l.gear_tension()
		if g > prev:
			mono = false
		prev = g
		if tier == 1:
			_eq(g, l.tension_mult, "1단계는 감성돔도 장비 그대로")
		if tier == 4:
			_eq(g > l.tension_mult, true, "감성돔은 장비 덕을 덜 봄")
			l.fish_id = "bolak"
			_eq(l.gear_tension(), l.tension_mult, "보통 고기는 장비 그대로")
	_eq(mono, true, "장비 단계가 오를수록 감성돔 장력도 덜 오름")


## 비싼 생선 회, 채소 요리, 세라와 연구, 주방 장비, 경자상회, 주간 도전 (11-24)
func _test_sides() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.day = 4
	gs.sundeok_quest = 1 # 둘째 부탁: 대파 2단
	_eq(Pantry.reserve_for(gs), {"daepa": 2}, "대파 부탁이면 남겨 둠")
	_eq(Menu.can_make("pajjim", {"daepa": 2}, {}, {"daepa": 2}), false, "부탁 몫은 요리에 안 씀")
	_eq(Menu.can_make("pajjim", {"daepa": 3}, {}, {"daepa": 2}), true, "남는 대파는 씀")
	_eq(Menu.plates("jiri", {}, {"bajirak": 5}), 2, "바지락 다섯이면 두 접시")
	gs.sundeok_quest = 3
	# 모든 채소가 요리에 쓰인다
	for id in CropDB.CROPS:
		_eq(Store.used_in(id).is_empty(), false, "%s 요리 재료" % id)
	# 연구: 생선과 재료를 쓰고 바로 메뉴판에
	_eq(Menu.can_research(gs, "jorim"), false, "재료가 없으면 못 함")
	for lab_id in Menu.unknown(gs.flags):
		_eq(Menu.lab_block(gs, lab_id, 600, 1080).is_empty(), Menu.can_research(gs, lab_id), "못 하면 까닭이 있음 " + lab_id)
	_eq(Menu.lab_block(gs, Menu.unknown(gs.flags)[0], 1070, 1080).is_empty(), false, "문 열기 직전엔 연구 못 함")
	gs.inventory = [{"id": "bolak", "size": 20.0, "day": 4}, {"id": "noraemi", "size": 25.0, "day": 4}]
	gs.produce = {"mu": 1, "daepa": 1}
	_eq(Menu.research(gs, "jorim"), true, "무와 생선으로 조림")
	_eq(Menu.on_menu(gs.flags, "jorim"), true, "바로 메뉴판에")
	_eq(gs.inventory.size(), 1, "생선 한 마리 씀")
	_eq(gs.produce, {"daepa": 1}, "무를 씀")
	_eq(Menu.research(gs, "pajjim"), false, "하루에 하나")
	gs.day = 5
	_eq(Menu.can_research(gs, "pajjim"), true, "다음 날은 됨")
	# 회: 싱싱한 감성돔은 회 손님에게 제값, 묵은 것은 구이
	var a := DiningLogic.new()
	a.today = 4
	a.plan = {"dishes": {}}
	a.setup(4, [{"id": "gamseongdom", "size": 40.0, "day": 4}], ["손님"])
	_run_dining(a, true)
	_eq(a.served[0].dish, "hoe", "싱싱한 감성돔은 회")
	_eq(a.served[0].price > 50000, true, "회는 제값")
	var b := DiningLogic.new()
	b.today = 4
	b.plan = {"dishes": {}}
	b.setup(4, [{"id": "gamseongdom", "size": 40.0, "day": 3}], ["손님"])
	_run_dining(b, true)
	_eq(b.served[0].dish, "grill", "하루 지난 감성돔은 구이")
	var many := []
	for i in 5:
		many.append({"id": "gamseongdom", "size": 40.0, "day": 4})
	var c := DiningLogic.new()
	c.today = 4
	c.plan = {"dishes": {}}
	c.setup(4, many, ["손님"])
	_run_dining(c, true)
	_eq(c.served.size(), DayFlow.raw_guests(4), "회 손님만큼만 팔고 남김")
	_eq(c.inventory.size(), 5 - DayFlow.raw_guests(4), "나머지는 아이스박스에")
	# 알아서 고르기: 값이 가장 나가는 요리
	gs.inventory = [{"id": "bolak", "size": 20.0, "day": 5}]
	gs.produce = {"mu": 1}
	var plan := {"dishes": {}}
	ServicePlan.auto_plan(gs, plan)
	_eq(plan.dishes.bolak, "jorim", "무가 있으면 조림")
	_eq(gs.produce, {"mu": 1}, "고르기만 하고 재료는 안 씀")
	# 주방 장비
	gs.money = 100000
	_eq(Store.buy_gear(gs, "stove"), "", "가스레인지 2단계")
	_eq(KitchenDB.level(gs.kitchen, "stove"), 2, "단계가 오름")
	KitchenDB.apply(a, gs.kitchen)
	_eq(a.cook_mult < 1.0, true, "굽는 시간이 짧아짐")
	for id in KitchenDB.ORDER:
		for lv in range(1, KitchenDB.MAX + 1):
			_eq(ArtSlot.has_art(KitchenDB.art(id, lv)), true, "장비 그림 %s %d" % [id, lv])
	# 냉장고: 상할 생선을 하루 더 (한 마리에 한 번)
	gs.kitchen = {"fridge": 2}
	gs.inventory = [{"id": "bolak", "size": 20.0, "day": 4}]
	gs.day = 5
	gs.end_day()
	_eq(gs.inventory.size(), 1, "냉장고가 하루 더 살림")
	gs.end_day()
	_eq(gs.inventory.size(), 0, "두 번은 안 됨")
	# 경자상회
	gs.money = 100000
	for i in Store.STOCK:
		_eq(Store.buy_ingredient(gs, "mu"), "", "무 사기")
	_eq(Store.buy_ingredient(gs, "mu").is_empty(), false, "하루 물건 수 끝")
	gs.day += 1
	_eq(Store.stock(gs, "mu"), Store.STOCK, "다음 날 다시 들어옴")
	for id in CropDB.CROPS:
		var unit := float(CropDB.crop(id).price) / float(CropDB.crop(id).amount)
		_eq(float(Store.INGREDIENTS[id]) >= unit * Store.FARM_RATIO, true, "상회 %s은 텃밭보다 훨씬 비쌈" % id)
	_eq(Store.buy_goods(gs, "makgeolli"), "", "막걸리 사기")
	_eq(Friends.taste("박만수", "goods:makgeolli"), "love", "만수는 막걸리를 좋아함")
	var g: Dictionary = Friends.giftables(gs).filter(func(x): return x.thing == "goods:makgeolli")[0]
	_eq(Friends.give(gs, "박만수", g).taste, "love", "선물하기")
	_eq(gs.goods.is_empty(), true, "선물이 빠짐")
	_eq(int(gs.week.gifts), 1, "이번 주 선물 셈")
	# 주간 도전
	_eq(WeekGoals.goals(3), WeekGoals.goals(7), "같은 주는 같은 도전")
	_eq(WeekGoals.goals(5).size(), 3, "세 가지")
	_eq([WeekGoals._comma(900), WeekGoals._comma(12000), WeekGoals._comma(1250050)], ["900", "12,000", "1,250,050"], "도전 돈에 쉼표")
	gs.week = {}
	gs.day = 14
	var goal: Dictionary = WeekGoals.goals(14)[0]
	gs.week[goal.id] = int(goal.goal)
	var before: int = gs.money
	_eq(WeekGoals.close_day(gs).size() >= 1, true, "이루면 소식")
	_eq(gs.money > before, true, "상금")
	_eq(gs.week, {}, "일요일이 끝나면 새로 셈")
	# 자판이 입력 칸을 가리면 그만큼 밀기, 뒤로가기 한 번에 꺼지지 않기
	_eq(KeyboardLift.lift(600.0, 1280.0, 0.0), 0.0, "자판이 없으면 그대로")
	_eq(KeyboardLift.lift(1000.0, 1280.0, 500.0), 1000.0 + KeyboardLift.GAP - 780.0, "자판 위로 올림")
	_eq(KeyboardLift.lift(300.0, 1280.0, 500.0), 0.0, "안 가리면 그대로")
	_eq(bool(ProjectSettings.get_setting("application/config/quit_on_go_back")), false, "뒤로가기 한 번에 꺼지지 않음")
	# 고기 떼
	_eq(SeaDay.school(1), "", "첫날은 떼 없음")
	_eq(range(3, 60).any(func(d): return SeaDay.school(d) != ""), true, "가끔 떼가 들어옴")
	gs.free()


## 해루질 (Flat, 12-22)
func _test_flat() -> void:
	# 짧은 화면에서도 묻힌 것이 다 들어가고 서로 떨어져 있다
	var area := Rect2(60, 190, 600, 640)
	var nakji := 0
	for d in range(1, 201):
		var bd := Flat.board(d, 0, area)
		_eq([bd.size(), bd.filter(func(b): return b.stone != "").size()], [Flat.COUNT + Flat.STONES, Flat.STONES], "%d일 묻힌 것과 돌 수" % d)
		nakji += bd.filter(func(b): return b.item == "nakji").size()
		for i in bd.size():
			_eq(area.has_point(bd[i].pos), true, "%d일 %d번이 화면 안" % [d, i])
			for k in i:
				_eq(bd[i].pos.distance_to(bd[k].pos) >= Flat.GAP, true, "%d일 %d, %d번이 겹치지 않음" % [d, i, k])
	_eq(nakji / 200.0 > 0.3 and nakji / 200.0 < 1.3, true, "낙지는 가끔 (%.2f)" % (nakji / 200.0))
	_eq(Flat.board(3, 1, area), Flat.board(3, 1, area), "같은 날 같은 번째는 같은 갯벌")
	for b in Flat.board(5, 0, area).filter(func(x): return x.stone == ""):
		var on := 0
		for k in 60:
			on += 1 if Flat.tell_on(b, k * 0.1) else 0
		_eq(on > 0 and on < 30, true, "물총은 6초 안에 가끔 솟음")
		b.gone = true
		_eq(range(60).any(func(k): return Flat.tell_on(b, k * 0.1)), false, "캔 자리는 조용")
	# 긁기: 두세 번 오가면 드러나고, 떨어진 곳은 그대로, 다시 덮으면 가려진다
	var patch := Flat.Patch.new(Vector2(720, 1061))
	var at := Vector2(300, 400)
	var used := 0.0
	while patch.exposed(at) < Flat.READY and used < 3000.0:
		var y: float = at.y + [-22.0, 0.0, 22.0][int(used / 100.0) % 3]
		patch.scrape(Vector2(at.x - 50, y), Vector2(at.x + 50, y))
		used += 100.0
	_eq(used >= 200.0 and used <= 700.0, true, "하나 드러내는 데 드는 길이 (%d)" % used)
	_eq(Flat.VISIT * Flat.PX_PER_MIN / used >= 9.0, true, "한 자리 물때에 다는 못 캐도 넉넉히 (%.1f)" % (Flat.VISIT * Flat.PX_PER_MIN / used))
	_eq(patch.exposed(at + Vector2(Flat.GAP + 60, 0)), 0.0, "옆자리는 그대로")
	patch.scrape(Vector2(-30, -30), Vector2(740, 1090)) # 화면 밖까지 긁어도 멈추지 않는다
	patch.refill(at, 90.0)
	_eq(patch.exposed(at) < Flat.SEEN, true, "놀라면 다시 덮임")
	patch.scrape(at - Vector2(60, 0), at + Vector2(60, 0))
	for k in 75: # 캔 자리는 2.5초에 걸쳐 조금씩 메워진다
		patch.refill(at, 130.0, 900.0 / 75.0)
	_eq(patch.exposed(at), 0.0, "캔 자리는 남지 않음")
	# 놀라기: 살살은 괜찮고 세게 긁으면 하나씩 숨다가 다 사라진다
	var sh := {"item": "bajirak", "n": 2, "pos": at, "phase": 0.0, "alarm": 0.0, "gone": false}
	_eq([Flat.startle(sh, 5000.0, Flat.FAST - 1.0), sh.n], ["", 2], "살살 긁으면 안 놀람")
	_eq([Flat.startle(sh, Flat.ALARM_LEN * 0.6, 3000.0), Flat.startle(sh, Flat.ALARM_LEN * 0.6, 3000.0), sh.n], ["", "hide", 1], "세게 긁으면 하나 숨음")
	_eq([Flat.startle(sh, 400.0, 3000.0), sh.gone], ["gone", true], "다 숨으면 사라짐")
	# 물총 읽기: 많을수록 크고 낙지가 가장 크다. 칠게는 한 번에 두 번 솟는다
	var sizes := range(1, 4).map(func(n): return Flat.tell_size({"item": "bajirak", "n": n}))
	_eq(sizes[0] < sizes[1] and sizes[1] < sizes[2] and sizes[2] < Flat.tell_size({"item": "nakji", "n": 1}), true, "물총 크기 순서")
	var ups := {"ge": 0, "bajirak": 0}
	for id in ups:
		var one := {"item": id, "n": 1, "phase": 0.0, "gone": false}
		var was := false
		for k in int(Flat.TELL_SEC * 100): # 한 바퀴
			var on := Flat.tell_on(one, k * 0.01)
			ups[id] += 1 if on and not was else 0
			was = on
	_eq(ups, {"ge": 2, "bajirak": 1}, "칠게 물총은 두 번")
	for d in [1, 2, 3]:
		var bd := Flat.board(d, 0, area)
		_eq(range(64).all(func(k): return bd.any(func(b): return Flat.tell_on(b, k * 0.05))), true, "처음엔 물총이 하나는 늘 보임")
	var piles := {}
	for d in range(1, 101):
		for b in Flat.board(d, 0, area):
			_eq(b.n >= 1 and b.n <= (3 if Flat.kind_of(b.item) == "shell" else 1), true, "무더기 개수")
			piles[b.n] = true
	_eq(piles.size(), 3, "조개는 1~3개씩")
	# 밀물: 내려오기만 하고 다 차면 바닥까지
	_eq([Flat.rise(Flat.VISIT), Flat.rise(0.0), Flat.rise(999.0)], [0.0, 1.0, 0.0], "물이 찬 정도")
	_eq([Flat.edge(0.0, 100.0, 900.0), Flat.edge(1.0, 100.0, 900.0)], [100.0, 900.0], "물 끝 높이")
	_eq(range(20).all(func(k): return Flat.edge(k / 20.0, 0.0, 1.0) < Flat.edge((k + 1) / 20.0, 0.0, 1.0)), true, "물은 내려오기만")
	# 들어가는 때: 물이 들어오기 직전에는 막는다
	var win: Array = Flat.open_times(3)[0]
	_eq([Flat.open_until(3, win[0]), Flat.open_until(3, win[1] - Flat.LAST_IN), Flat.open_until(3, win[1] - Flat.LAST_IN + 1)], [win[1], win[1], -1], "물 들어오기 직전엔 못 들어감")
	# 동죽은 바지락 대신 쓴다. 바지락부터
	var sea := {"bajirak": 1, "dongjuk": 4}
	_eq(Menu.plates("jiri", {}, sea), 2, "동죽으로도 맑은탕")
	Menu.take("jiri", {}, sea)
	_eq(sea, {"dongjuk": 3}, "바지락부터 쓰고 모자라면 동죽")
	_eq(Menu.needs_text("haemultang"), "낙지·박하지 1, 조개·고둥 2", "대신 쓸 것도 보여 줌")
	sea = {"bakhaji": 1, "godung": 1, "gul": 1}
	_eq(Menu.plates("haemultang", {}, sea), 1, "돌 밑에서 나온 것으로 해물탕")
	Menu.take("haemultang", {}, sea)
	_eq(sea, {}, "다 씀")
	# 돌: 물총이 없고, 밑에는 네 가지가 고루 나온다. 불가사리는 담기지 않는다
	var under := {}
	for d in range(1, 101):
		for b in Flat.board(d, 0, area):
			if b.stone != "":
				under[b.item] = int(under.get(b.item, 0)) + 1
				_eq(range(40).any(func(k): return Flat.tell_on(b, k * 0.1)), false, "돌에는 물총이 없음")
			else:
				_eq(Flat.UNDER_STONE.has(b.item), false, "돌 밑 것은 펄에 안 묻힘")
	_eq(under.size(), Flat.UNDER_STONE.size(), "돌 밑 네 가지 %s" % under)
	var bag: Node = load("res://scripts/autoload/game_state.gd").new()
	Flat.keep(bag, "bulgasari")
	Flat.keep(bag, "haesam")
	_eq(bag.seafood, {"haesam": 1}, "불가사리는 안 담김")
	bag.free()
	var liked := []
	for f in Friends.PEOPLE.values():
		liked += f.love + f.like
	for id in Flat.ITEMS:
		_eq("sea:" + id in liked, true, "%s 좋아하는 사람이 있음" % id)
	# 낙지: 버틸 때 놓으면 잡고, 내내 누르고 있으면 놓치고, 손을 안 대면 안 잡힌다
	var caught := 0
	var greedy := 0
	for k in 30:
		for smart in [true, false]:
			var pull := Flat.Pull.new()
			pull.rng.seed = k
			var r := ""
			var n := 0
			while r == "" and n < 900:
				r = pull.step(1.0 / 30.0, not pull.tense if smart else true)
				n += 1
			caught += 1 if smart and r == "catch" else 0
			greedy += 1 if not smart and r == "catch" else 0
	_eq(caught, 30, "버틸 때 놓으면 낙지를 잡음")
	_eq(greedy < 15, true, "내내 당기면 자주 놓침 (%d/30)" % greedy)
	for art in ["bg_mud_top", "bg_mud_under", "flat/nakji_baby", "flat/squirt", "flat/homi", "flat/splash", "flat/stone_a", "flat/stone_b", "flat/bulgasari"]:
		_eq(ArtSlot.has_art(art), true, "갯벌 그림 " + art)
	for id in Flat.ITEMS:
		_eq(ArtSlot.has_art("flat/" + id), true, "캔 것 그림 " + id)


## 지도 위 걷는 주민 (Walkers)
func _test_walkers() -> void:
	var path := [Vector2(0.0, 0.0), Vector2(0.06, 0.0)]
	_eq(is_equal_approx(Walkers.path_length(path), 0.06), true, "길 길이")
	var walk := 0.06 / Walkers.SPEED
	var p0 := Walkers.pose(path, 0.0)
	_eq([p0.pos, p0.dir], [Vector2(0, 0), Vector2.RIGHT], "처음엔 시작점에서 오른쪽으로")
	var mid := Walkers.pose(path, walk / 2.0)
	_eq(is_equal_approx(mid.pos.x, 0.03), true, "반쯤 가면 가운데")
	_eq(Walkers.pose(path, walk + 0.5).dir, Vector2.ZERO, "끝에서 잠깐 섬")
	var back := Walkers.pose(path, walk + Walkers.PAUSE + walk / 2.0)
	_eq(back.dir, Vector2.LEFT, "되돌아올 땐 왼쪽으로")
	_eq(Walkers.frame(Vector2.ZERO, 3.0), [0, false], "서 있으면 앞모습")
	_eq(Walkers.frame(Vector2.LEFT, 0.0), [4, true], "왼쪽은 옆모습 뒤집기")
	_eq(Walkers.frame(Vector2.UP, 0.0)[0] in [2, 3], true, "위로 가면 뒷모습")
	_eq(Walkers.active(5 * 60).map(func(w): return w.id), ["mansu"], "이른 새벽엔 만수만")
	# 12-22: 가게 주인은 문 연 동안 안에, 거리는 늘 북적이고 멀리까지 다닌다
	var wf := {"first_guest_done": true, "met_haesol": true}
	for m in range(8 * 60, 19 * 60, 30):
		_eq(Walkers.active(m, wf).any(func(w): return w.id in ["junho", "gyeongja", "bokja"]), false, "%s 가게 주인은 가게 안" % Bus.clock(m))
	for m in range(7 * 60, 20 * 60, 30):
		_eq(Walkers.active(m, wf).size() >= 4, true, "%s 길에 네 명 넘게" % Bus.clock(m))
	for w in Walkers.LIST:
		for tr in w.trips:
			_eq((tr.nodes as Array).all(func(n): return Locations.ROAD_NODES.has(n)), true, "%s 들르는 곳은 길 갈림점" % w.id)
			_eq(Walkers.path_length(Walkers.trip_path(tr)) > 0.2, true, "%s 걷는 반경이 넓음 %s" % [w.id, tr.nodes])
	var dp := Walkers.pose(path, walk + Walkers.INDOOR_PAUSE / 2.0, 0.0, [false, true])
	_eq(dp.alpha, 0.0, "문 앞이 끝이면 안에 들어가 안 보임")
	_eq(Walkers.pose(path, walk + Walkers.INDOOR_PAUSE + 0.1, 0.0, [false, true]).alpha, 1.0, "다시 나와 걷는다")
	_eq(Walkers.active(23 * 60).is_empty(), true, "깊은 밤엔 아무도 없음")
	# 영업 뒤 밤 산책 (12-22): 길에 이웃이 나와 있고 하룻밤에 한 번 정이 쌓인다
	for m in range(21 * 60, 23 * 60, 30):
		_eq(Walkers.active(m, wf).size() >= 4, true, "%s 밤 산책하는 이웃" % Bus.clock(m))
	var ngs = load("res://scripts/autoload/game_state.gd").new()
	ngs.time_minutes = 21 * 60
	_eq(Walkers.night_greet(ngs, "bokja", "김복자"), true, "밤에 만나면 정이 쌓임")
	_eq(int(ngs.friendship.get("김복자", 0)), 1, "정 1")
	_eq(Walkers.night_greet(ngs, "bokja", "김복자"), false, "하룻밤에 한 번만")
	ngs.time_minutes = 12 * 60
	ngs.day += 1
	_eq(Walkers.night_greet(ngs, "mansu", "박만수"), false, "낮에는 그냥 인사")
	ngs.free()
	# 밤에 잡은 고기는 다음 날 저녁까지 활어, 수조는 오늘 낮 고기부터 (12-22)
	var fgs = load("res://scripts/autoload/game_state.gd").new()
	fgs.day = 5
	fgs.tank_level = 1
	for k in 2:
		fgs.inventory.append({"id": "bolak", "size": 18.0 + k, "day": DayFlow.catch_day(5, false)})
	fgs.inventory.append({"id": "gamseongdom", "size": 45.0, "day": DayFlow.catch_day(5, true)})
	fgs.end_day()
	_eq(fgs.tank.map(func(e): return e.id), ["bolak", "bolak"], "수조는 낮에 잡은 활어부터")
	_eq(Freshness.of(fgs.inventory[0], fgs.day), Freshness.LIVE, "밤 고기는 다음 날도 활어")
	fgs.tank_level = 0
	fgs.end_day()
	_eq(Freshness.of(fgs.inventory[0], fgs.day), Freshness.FRESH, "하루 더 지나면 선어")
	fgs.free()
	# 이름 없는 손님은 가게에 없는 얼굴부터, 마을 사람은 자기 얼굴 (12-22)
	var faces_in: Array = []
	for i in 5:
		faces_in.append(GuestSD.fresh_face("물질 마친 해녀", "guest_haenyeo", faces_in))
	_eq(GuestSD.NAMELESS.all(func(id): return faces_in.count(id) == 1), true, "다섯 손님이 모두 다른 얼굴")
	_eq(GuestSD.fresh_face("최순덕", "sundeok", ["sundeok"]), "sundeok", "마을 사람은 자기 얼굴")
	# 손님 몸집 (12-22): 앉은 그림과 걷는 그림마다 배율이 다 있다
	for kind in GuestSD.FIT:
		for gid in ["bokja", "gyeongja", "junho", "mansu", "sundeok", "haesol"] + GuestSD.NAMELESS:
			_eq((GuestSD.FIT[kind] as Dictionary).has(gid), true, "%s %s 몸집 배율" % [gid, kind])
	var all_have := true
	for w in Walkers.LIST:
		if not ResourceLoader.exists("res://assets/art/sd_guest/%s_walk.png" % w.id):
			all_have = false
	_eq(all_have, true, "걷는 주민 모두 걷기 그림 있음")
	# 여덟 칸 자르기
	var cols := PackedFloat32Array()
	cols.resize(800)
	cols.fill(5.0)
	for k in range(1, 8):
		cols[k * 100 + 7] = 0.0
	_eq(GuestSD.find_cuts_n(cols, 8), [0, 107, 207, 307, 407, 507, 607, 707, 800], "여덟 칸 경계")


## 주방: 세라가 늘 굽고 노릇할 때 담는다 (12-01 사용자: 주인공은 요리하지 않는다)
func _test_kitchen() -> void:
	var g0 := {"name": "x", "seat": 0, "fish": "bolak", "size": 15.0, "entry": {}, "price": 6000, "state": DiningLogic.GuestState.SEATED, "wait": 0.0, "eat": 0.0, "cooked": false, "quality": ""}
	var e := DiningLogic.new()
	e.guests = [g0.duplicate()]
	e.queue = [0]
	for i in 120:
		e.update(1.0 / 10.0)
	_eq([e.pass_dishes, e.guests[0].quality], [[0], "perfect"], "세라는 노릇할 때 담음")
	_eq(e.has_method("plate"), false, "주인공이 화구를 누르는 규칙은 없음")
	# 픽업대가 꽉 차 있으면 세라가 못 담아서 탄다
	var b := DiningLogic.new()
	b.guests = [g0.duplicate(), g0.duplicate(), g0.duplicate(), g0.duplicate()]
	b.pass_dishes = [1, 2, 3]
	b.queue = [0]
	for i in int((DiningLogic.COOK_TIME + DiningLogic.BURN) * 10.0) + 3:
		b.update(0.1)
	_eq([b.cooking.size(), b.burnt], [1, 0], "자리가 없으면 화구 위에서 기다림")
	b.pass_dishes = []
	b.update(0.1)
	_eq([b.sera_dish, b.guests[0].quality, b.burnt], [0, "burnt", 1], "너무 두면 타서 내려옴 (세라가 들고 감)")
	for i in 30:
		b.update(0.1)
	_eq(b.pass_dishes, [0], "탄 접시도 픽업대에 놓임")
	_eq([ServicePlan.settle("normal", 10000, "burnt", true).price, ServicePlan.settle("normal", 10000, "burnt", true).tip], [6000, 0], "탄 건 싸고 팁 없음")
	# 서빙 알바는 픽업대에 놓인 지 wait초가 지난 접시만 나른다 (주인공이 놓친 접시)
	var a := DiningLogic.new()
	a.add_walker("serve", 2.0, "yeoul")
	a.place_staff()
	a.guests = [g0.duplicate()]
	a.guests[0].cooked = true
	a._to_pass({"guest": 0, "t": 6.0, "total": 5.0, "burner": 0}, "perfect")
	for i in 20:
		a.update(0.1)
	_eq([a.pass_dishes, a.walker("serve").dish], [[0], -1], "막 나온 접시는 주인공 몫")
	for i in 40:
		a.update(0.1)
		if a.walker("serve").task.get("dish", -1) == 0:
			break
	_eq([a.walker("serve").task.get("dish", -1), a.pass_dishes], [0, [0]], "놓친 접시는 서빙 알바가 맡고 픽업대로 걸어감")
	var held_at := Vector2(-1, -1)
	for i in 80:
		a.update(0.1)
		if a.walker("serve").dish == 0 and held_at.x < 0.0:
			held_at = a.walker("serve").pos
		if a.served.size() > 0:
			break
	_eq(held_at.distance_to(DiningLogic.PASS_PICK) < 0.02, true, "픽업대 앞에 닿아야 접시를 듦")
	_eq([a.guests[0].state, a.served.size()], [DiningLogic.GuestState.EATING, 1], "서빙 알바가 갖다줌")
	# 혼자 잘하면 다 받는다
	var s := DiningLogic.new()
	s.setup(4, _fish_box(12), ["손님"])
	_run_dining(s, true)
	_eq(s.angry, 0, "혼자서도 잘하면 화난 손님 없음")


## 알바 (StaffDB): 한 번 뽑으면 계속, 역할마다 한 명, 일당
func _test_staff() -> void:
	var staff := {}
	_eq(StaffDB.wages(staff), 0, "알바 없으면 일당 0")
	_eq(StaffDB.hire(staff, "yeoul"), true, "여울 뽑기")
	_eq(StaffDB.in_role(staff, "serve"), "yeoul", "여울은 서빙")
	_eq(StaffDB.wages(staff), int(StaffDB.LIST.yeoul.wage), "여울 일당")
	_eq(StaffDB.hire(staff, "sera"), false, "세라는 알바가 아니라 요리사 (뽑지 않음)")
	_eq(StaffDB.wages({"kitchen": "sera"}), 0, "예전 저장의 주방 알바는 일당 없음")
	_eq(ArtSlot.has_art(StaffDB.COOK.sd_cook), true, "요리사 세라 조리 그림")
	_eq(ArtSlot.has_art(StaffDB.COOK.sd_walk), true, "요리사 세라 걷기 그림")
	_eq(ArtSlot.has_art(StaffDB.COOK.sd_react), true, "요리사 세라 반응 그림")
	StaffDB.fire(staff, "yeoul")
	_eq([StaffDB.is_hired(staff, "yeoul"), StaffDB.wages(staff)], [false, 0], "그만두면 일당도 빠짐")
	_eq(Story.SERA_FIRST_SHIFT.size() > 3, true, "세라와 첫 저녁 장사 이야기")
	_eq(StaffDB.hire(staff, "없는사람"), false, "없는 알바는 못 뽑음")
	_eq(ArtSlot.has_art(StaffDB.LIST.yeoul.art), true, "여울 그림")
	# 12-01 알바 다섯 명: 역할마다 한 명, 역할이 모두 다르고, 효과는 세 단계
	_eq(StaffDB.LIST.size(), 5, "알바 다섯 명")
	var roles := {}
	for id in StaffDB.LIST:
		var st: Dictionary = StaffDB.LIST[id]
		roles[st.role] = true
		_eq(StaffDB.ROLES.has(st.role), true, "%s 역할 이름" % id)
		_eq(st.effect.size(), 3, "%s 효과 세 단계" % id)
		_eq(StaffDB.effect_text(id, 1).is_empty(), false, "%s 하는 일 한 줄" % id)
		for k in ["sd_walk", "sd_react", "portrait"]:
			_eq(str(st.get(k, "")).is_empty(), false, "%s %s 그림 자리" % [id, k])
	_eq(roles.size(), 5, "역할이 겹치지 않음")
	# 알바 자리: 평판에 따라 1~3
	_eq([StaffDB.slots(0), StaffDB.slots(StaffDB.SLOT_REP[1]), StaffDB.slots(9999)], [1, 2, 2], "알바 자리 1~2 (최대 두 명)")
	_eq(StaffDB.next_slot_rep(9999), -1, "자리가 다 열리면 다음 없음")
	_eq(StaffDB.next_slot_rep(0), StaffDB.SLOT_REP[1], "다음 자리가 열리는 평판")
	var sl := {}
	_eq(StaffDB.hire(sl, "yeoul", 1), true, "자리 하나면 한 명")
	_eq(StaffDB.hire(sl, "bonghui", 1), false, "자리가 꽉 차면 못 뽑음")
	_eq(StaffDB.hire(sl, "bonghui", 2), true, "자리가 늘면 뽑음")
	_eq(StaffDB.count({"kitchen": "sera", "serve": "yeoul"}), 1, "예전 저장의 세라는 자리를 차지하지 않음")
	_eq(StaffDB.in_role({"kitchen": "sera"}, "kitchen"), "", "예전 저장의 세라는 주방 보조가 아님")
	# 솜씨: 일한 날이 쌓이면 오르고 효과가 좋아진다
	_eq([StaffDB.level(0), StaffDB.level(StaffDB.LEVEL_DAYS[1]), StaffDB.level(StaffDB.LEVEL_DAYS[2])], [1, 2, 3], "솜씨 세 단계")
	_eq(StaffDB.effect("yeoul", 3) < StaffDB.effect("yeoul", 1), true, "솜씨가 오르면 여울이 더 빨리 나섬")
	_eq(StaffDB.effect("eunbi", 3) < StaffDB.effect("eunbi", 1), true, "솜씨가 오르면 굽기가 더 빨라짐")
	_eq(StaffDB.effect("jiwoo", 3) > StaffDB.effect("jiwoo", 1), true, "솜씨가 오르면 손님이 더 오래 기다림")
	_eq(StaffDB.days_to_next(0), StaffDB.LEVEL_DAYS[1], "다음 솜씨까지 남은 날")
	_eq(StaffDB.crew({"serve": "yeoul", "kitchen": "sera"}, {"yeoul": 20}), {"serve": {"id": "yeoul", "level": 3}}, "오늘 나온 알바와 솜씨")
	# 뽑을 수 있는 조건
	var lg = load("res://scripts/autoload/game_state.gd").new()
	lg.day = 1
	lg.reputation = 0
	lg.flags = {}
	lg.friendship = {}
	_eq(StaffDB.unlocked(lg, "yeoul"), true, "여울은 처음부터")
	_eq(StaffDB.lock_reason(lg, "bonghui").is_empty(), false, "봉희 이모는 며칠 뒤부터")
	_eq(StaffDB.unlocked(lg, "taemin"), false, "태민은 평판이 오르면")
	lg.reputation = 200
	lg.day = 10
	_eq([StaffDB.unlocked(lg, "taemin"), StaffDB.unlocked(lg, "eunbi"), StaffDB.unlocked(lg, "bonghui")], [true, true, true], "평판과 날이 차면 뽑음")
	_eq(StaffDB.unlocked(lg, "jiwoo"), false, "지우는 만나서 친해져야")
	lg.free()
	# 알바 효과가 판에 들어간다
	var ad := DiningLogic.new()
	ad.apply_staff({"host": {"id": "jiwoo", "level": 1}, "kitchen": {"id": "eunbi", "level": 1}, "serve": {"id": "yeoul", "level": 1}})
	_eq(is_equal_approx(ad.patience_mult, StaffDB.effect("jiwoo", 1)), true, "안내 알바면 손님이 더 오래 참음")
	_eq(is_equal_approx(ad.cook_mult, StaffDB.effect("eunbi", 1)), true, "주방 보조면 굽기가 빨라짐")
	_eq(ad.walkers.map(func(w): return w.role), ["serve"], "걷는 알바는 서빙만")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(SaveGame.fields(gs).has("staff"), true, "알바는 저장됨")
	_eq(SaveGame.fields(gs).has("staff_days"), true, "알바 일한 날도 저장됨")
	gs.free()


## 앉은 손님 그림: 앉은 시트가 있으면 앉고, 없으면 서 있는 그림
func _test_seated() -> void:
	_eq(GuestSD.has_seat("mansu", "back") and GuestSD.has_seat("mansu", "side"), true, "만수 앉은 그림 두 장")
	_eq(GuestSD.has_seat("mansu", ""), false, "앉는 방향이 없으면 앉은 그림 아님")
	var sd := GuestSD.new()
	sd.guest_id = "mansu"
	sd.seat = "side"
	_eq(sd.seated(), true, "옆모습 앉기")
	sd.guest_id = "없는사람"
	_eq(sd.seated(), false, "그림 없으면 서 있는 그림으로")
	sd.free()
	_eq(GuestSD.SEAT_POSES.size(), 4, "앉은 자세 네 가지 (기다림, 먹는 중, 만족, 화남)")
	var views := {}
	for v in DiningLogic.SEAT_VIEW:
		views[v] = int(views.get(v, 0)) + 1
	_eq(views, {"back": 8, "side": 4, "front": 4}, "홀 자리 방향: 등 8, 옆 4, 얼굴 4")
	# 앞모습 시트가 없는 손님은 옆모습으로 대신 앉는다
	var fr := GuestSD.new()
	fr.guest_id = "mansu"
	fr.seat = "front"
	_eq(fr.seat_kind(), "front", "만수는 앞모습 시트 있음")
	fr.guest_id = "guest_fisher"
	_eq(fr.seat_kind(), "front" if GuestSD.has_seat("guest_fisher", "front") else "side", "앞모습 없으면 옆모습")
	fr.free()
	# 엉덩이 자리 맞추기: 칸마다 그림 사각형과 엉덩이 비율
	var cells := GuestSD.seat_cells("mansu", "side")
	_eq(cells.cells.size(), 4, "앉은 시트 네 칸")
	_eq(is_equal_approx(float(cells.hip), 0.20), true, "만수 옆모습 엉덩이 비율")
	_eq(float(cells.butt[0]) >= 0.0 and float(cells.butt[0]) < cells.cells[0].size.x * 0.5, true, "엉덩이 뒤쪽 끝은 칸 왼쪽 절반 안 (%.0f)" % float(cells.butt[0]))


## 순덕 할머니 집 그림: 부탁에 맞는 동작
func _test_sundeok_art() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	var arts := []
	for q in [0, 1, 2, 3]:
		gs.sundeok_quest = q
		arts.append(Coop.sundeok_art(gs))
	_eq(arts, ["npc_sundeok_pot", "npc_sundeok_pot", "npc_sundeok_photo", "npc_sundeok"], "부탁마다 할머니 동작")
	for a in arts:
		_eq(ArtSlot.has_art(a), true, "%s 그림 있음" % a)
	gs.free()


## 가게 꾸미기: 사기, 종류 전체 놓기, 그림
func _test_decor_shop() -> void:
	var owned := []
	var decor := {}
	_eq(ShopDecor.buy(owned, "chair_wood", 10000), -1, "돈 모자라면 못 삼")
	_eq(ShopDecor.buy(owned, "chair_wood", 50000), 30000, "나무 의자 3만")
	_eq(ShopDecor.buy(owned, "chair_wood", 50000), -1, "이미 있으면 또 안 삼")
	_eq(ShopDecor.buy(owned, "chair_basic", 50000), -1, "기본 물건은 안 삼")
	ShopDecor.place_all(decor, owned, "chair", "chair_wood")
	_eq(ShopDecor.kind_item(decor, "chair"), "chair_wood", "의자 한 번에 바뀜")
	_eq(ShopDecor.kind_item(decor, "wall"), "wall_none", "벽은 그대로 빈 벽")
	_eq(ShopDecor.items_of("chair"), ["chair_basic", "chair_wood", "chair_cushion"], "의자 값 싼 순")
	for id in ShopDecor.ITEMS:
		var art := ShopDecor.art_of(id)
		if not art.is_empty():
			_eq(ArtSlot.has_art(art), true, "%s 그림" % id)


## 버스와 읍내 장터, 옆마을 손님 (2026-11-18)
func _test_bus() -> void:
	_eq(Bus.next_departure(7 * 60), 8 * 60, "아침 7시면 8시 첫차")
	_eq(Bus.next_departure(8 * 60), 8 * 60, "딱 8시면 그 차를 탄다")
	_eq(Bus.next_departure(8 * 60 + 1), 11 * 60, "8시를 놓치면 11시")
	_eq(Bus.next_departure(17 * 60 + 5), -1, "막차 뒤엔 없음")
	_eq(Bus.returns_after(8 * 60 + Bus.RIDE), [10 * 60, 13 * 60, 16 * 60, 19 * 60], "첫차로 오면 네 대 다 남음")
	_eq(Bus.returns_after(17 * 60 + Bus.RIDE), [19 * 60], "막차로 오면 돌아갈 버스 하나")
	for t in Bus.TO_TOWN:
		_eq(Bus.returns_after(int(t) + Bus.RIDE).is_empty(), false, "읍내에 갇히지 않음 %d" % t)
	_eq(Bus.TO_VILLAGE[-1] + Bus.RIDE < DayFlow.SHOP_CLOSE, true, "막차로 와도 가게 닫기 전")
	_eq(Bus.clock(8 * 60 + 5), "08:05", "시각 글자")
	_eq(Bus.fish_price("bolak", 20.0) > Market.price("bolak", 20.0), true, "읍내 도매상이 시장보다 조금 비쌈")
	_eq(Bus.fish_price("bolak", 20.0) < DayFlow.dish_price("bolak", 20.0) - DayFlow.DISH_COST + Bus.FARE, true, "흔한 고기는 여전히 식당이 나음 (차비 감안)")
	_eq(Bus.bait_price("worm") < int(BaitDB.bait("worm").price), true, "읍내 미끼가 쌈")
	_eq(Bus.visitors(0, 5), 0, "평판 0이면 외지 손님 없음")
	_eq(Bus.visitors(Bus.VISIT_STEP - 1, 5), 0, "평판이 모자라면 없음")
	var most := 0
	for d in 30:
		var v := Bus.visitors(9999, d)
		_eq(v >= Bus.VISIT_MAX - 1 and v <= Bus.VISIT_MAX, true, "평판 높으면 %d~%d명" % [Bus.VISIT_MAX - 1, Bus.VISIT_MAX])
		most = maxi(most, v)
	_eq(most, Bus.VISIT_MAX, "가끔 꽉 차게 옴")
	# GameState 값 바꿔 사고팔기
	var gs = load("res://scripts/autoload/game_state.gd").new()
	var money0: int = gs.money
	gs.money = 50000
	var before: int = gs.bait_count("worm")
	_eq(gs.buy_bait("worm", Bus.bait_price("worm")), "", "도매값으로 미끼 삼")
	_eq(gs.money, 50000 - Bus.bait_price("worm"), "도매값만큼 나감")
	_eq(gs.bait_count("worm"), before + int(BaitDB.bait("worm").amount), "묶음 수만큼 늘어남")
	var e := {"id": "bolak", "size": 20.0, "day": gs.day}
	gs.inventory.append(e)
	var m1: int = gs.money
	_eq(gs.sell_fish(e, Bus.fish_price("bolak", 20.0)), Bus.fish_price("bolak", 20.0), "읍내 값으로 팖")
	_eq(gs.money, m1 + Bus.fish_price("bolak", 20.0), "돈이 들어옴")
	gs.money = money0
	gs.free()
	# 영업: 외지 손님은 명단 끝에 붙고 버스 손님 이름이다
	var a := DiningLogic.new()
	a.setup(7, [], DayFlow.GUESTS)
	var b := DiningLogic.new()
	b.setup(7, [], DayFlow.GUESTS, 2)
	_eq(b.schedule.size(), a.schedule.size() + 2, "외지 손님 두 명 더")
	var names_a := a.schedule.map(func(x): return x.name)
	var c := DiningLogic.new()
	c.setup(7, [], DayFlow.GUESTS, 0)
	_eq(c.schedule.map(func(x): return x.name), names_a, "외지 손님 0이면 예전 명단 그대로")
	var bus_guests := b.schedule.filter(func(x): return x.name in Bus.VISITOR_NAMES)
	_eq(bus_guests.size(), 2, "버스 손님 이름 둘")
	var last_local := 0.0
	for x in b.schedule:
		if not x.name in Bus.VISITOR_NAMES:
			last_local = maxf(last_local, x.t)
	_eq(bus_guests.all(func(x): return x.t >= last_local - 8.0), true, "버스 손님은 늦게 온다")


## 마을회관 의뢰 게시판 (2026-11-18)
func _test_board() -> void:
	_eq(Board.posted_on(10), Board.posted_on(10), "같은 날은 같은 의뢰")
	var total := 0
	var eggs_before := 0
	for d in range(2, 60):
		var ps := Board.posted_on(d)
		_eq(ps.size() >= 1 and ps.size() <= 2, true, "하루 1~2장 %d" % d)
		total += ps.size()
		for p in ps:
			_eq(p.reward >= Board.MIN_REWARD, true, "사례금 최소 %s" % p.id)
			_eq(p.item != "egg", true, "닭장 전엔 달걀 의뢰 없음 %s" % p.id)
			_eq(Board.item_name(p.kind, p.item).is_empty(), false, "물건 이름 %s" % p.id)
			_eq(p.text.contains("%"), false, "쪽지 글 완성 %s" % p.id)
			_eq(p.text.contains("—") or p.text.contains("ㅡ"), false, "줄표 없음 %s" % p.id)
	var with_egg := 0
	for d in range(2, 60):
		for p in Board.posted_on(d, true):
			if p.item == "egg":
				with_egg += 1
	_eq(with_egg > 0, true, "닭장 열리면 달걀 의뢰도 나옴")
	_eq(Board.thing_text("fish", "bolak", 2), "볼락 두 마리", "생선 세는 말")
	_eq(Board.thing_text("produce", "egg", 3), "달걀 세 알", "달걀 세는 말")
	_eq(Board.thing_text("produce", "daepa", 3), "대파 세 단", "대파 세는 말")
	# 붙어 있는 기간 (모두 만난 뒤)
	var flags := {"met_sundeok": true, "met_mansu": true, "met_junho": true, "met_kyungja": true, "met_bokja": true, "met_yongpal": true, "met_taesik": true}.duplicate()
	var p0: Dictionary = Board.posted_on(10)[0]
	_eq(Board.open_on(10, flags).has(p0), true, "붙은 날 보임")
	_eq(Board.open_on(12, flags).has(p0), true, "사흘째까지 보임")
	_eq(Board.open_on(13, flags).has(p0), false, "나흘째엔 떨어짐")
	_eq(Board.days_left(p0, 12), 0, "사흘째가 마지막 날")
	_eq(Board.open_on(1, flags).is_empty(), true, "첫날엔 의뢰 없음")
	# 갖다주기
	var gs = load("res://scripts/autoload/game_state.gd").new()
	var fp := {"id": "t-0", "day": 10, "who": "박만수", "kind": "fish", "item": "bolak", "count": 2, "text": "", "reward": 9000}
	gs.inventory = [{"id": "bolak", "size": 20.0, "day": 10}, {"id": "noraemi", "size": 25.0, "day": 10}]
	_eq(Board.can_deliver(fp, gs.inventory, gs.produce), false, "볼락 한 마리로는 못 줌")
	_eq(Board.deliver(fp, gs), 0, "모자라면 안 줌")
	gs.inventory.append({"id": "bolak", "size": 25.0, "day": 9})
	var m0: int = gs.money
	var r0: int = gs.reputation
	_eq(Board.deliver(fp, gs), 9000, "볼락 두 마리 갖다줌")
	_eq(gs.money, m0 + 9000, "사례금 받음")
	_eq(gs.reputation, r0 + Board.REP, "평판 오름")
	_eq(gs.inventory.size(), 1, "볼락 두 마리 빠짐")
	_eq(gs.inventory[0].id, "noraemi", "다른 생선은 그대로")
	_eq(Board.deliver(fp, gs), 0, "한 번만 들어줌")
	var pp := {"id": "t-1", "day": 10, "who": "복자네 밥집", "kind": "produce", "item": "daepa", "count": 3, "text": "", "reward": 4000}
	gs.produce = {"daepa": 3}
	_eq(Board.deliver(pp, gs), 4000, "대파 세 단 갖다줌")
	_eq(gs.produce.has("daepa"), false, "다 쓰면 목록에서 빠짐")
	gs.flags["bd_" + p0.id] = true
	_eq(Board.open_on(10, gs.flags).has(p0), false, "들어준 의뢰는 떨어짐")
	gs.free()
	# 이장 첫 만남이 회관을 연다
	var ev: Array = Story.EVENTS.filter(func(e): return e.id == "taesik_first")
	_eq(ev.size(), 1, "이장 첫 만남 사건")
	_eq("hall_open" in ev[0].set, true, "회관이 열림")
	_eq(Locations.get_loc("hall").scene, "res://scenes/village/hall.tscn", "회관 화면 연결")


## 식당 4안 물건 배치 (Shop4)
func _test_shop4() -> void:
	_eq(Shop4.SEAT_KEY.size(), 16, "자리마다 그리는 순서")
	_eq(Shop4.SEAT_STOOL.size(), 16, "자리마다 스툴 덮개 표")
	for it in Shop4.ITEMS:
		_eq(ArtSlot.has_art(Shop4.path(it[0], true, it[7])), true, "4안 그림 있음 %s" % it[0])
		_eq(ArtSlot.has_art(Shop4.path(it[0], false, it[7])), true, "4안 낮 그림 있음 %s" % it[0])
	_eq(ArtSlot.has_art(Shop4.bg_id(true)) and ArtSlot.has_art(Shop4.bg_id(false)), true, "빈 바탕 낮밤")
	var r := Shop4.rect_of(["x", 366, 598, 134, 0.0, "bc", false, false], Vector2(1748, 751))
	_eq(r.end.y, 598.0, "아래 가운데 기준이면 바닥이 y")
	_eq(r.get_center().x, 366.0, "아래 가운데 기준이면 가운데가 x")
	var sr := Shop4.stool_rect(Shop4.STOOLS[0])
	_eq([sr.end.y, sr.size.y], [724.0, 111.0], "바 스툴 높이 111, 바닥 724")
	# 뒷모습 손님 엉덩이는 스툴 방석 안에 (방석 윗면과 앞 테두리 사이)
	for i in 16:
		var si: int = Shop4.SEAT_STOOL[i]
		if si < 0:
			continue
		var st: Array = Shop4.STOOLS[si]
		var rr := Shop4.stool_rect(st)
		var y: float = DiningLogic.SEATS[i].y * DiningLogic.H
		_eq(y > rr.position.y and y < rr.position.y + float(Shop4.STOOL_FRONT[st[0]]) * rr.size.y, true, "%d번 엉덩이가 방석 위" % i)
		_eq(Shop4.SEAT_KEY[i] > float(st[3]), true, "%d번 손님은 스툴 다음에 그림" % i)
	# 위쪽 줄 테이블 손님은 테이블보다 먼저 그려 다리가 가린다
	_eq(Shop4.SEAT_KEY[6] < 794.0 and Shop4.SEAT_KEY[10] < 1046.0, true, "테이블 위쪽 줄은 테이블 뒤")
	_eq(Shop4.SEAT_KEY[4] < 1300.0, true, "창가 손님 다리는 창가 바가 덮음")
	# 첫날 정지 화면 (Shop4View): 낮 판 그림이 있고, 덮기는 영업 판과 같다
	_eq(Shop4View.has_art(false), true, "4안 낮 판 그림 있음")
	var v := Shop4View.new()
	v.size = Vector2(720, 1280)
	_eq(v.floor_rect().size.y, 1280.0, "세로 화면은 높이를 맞춰 덮음")
	_eq(v.floor_rect().position.x < 0.0, true, "넘치는 가로는 가운데 기준으로 잘림")
	v.free()


## 낚시터: 북쪽 방파제와 검은여 갯바위 (2026-11-18)
func _test_spots() -> void:
	_eq(Spots.of_location("rocks"), "rocks", "갯바위에서 오면 갯바위")
	_eq(Spots.of_location("home"), "breakwater", "모르는 곳은 방파제")
	_eq(Spots.fish_mult("breakwater", "ureok"), 1.0, "방파제는 배율 그대로")
	var ctx := {"brightness": 0.3, "depth": 0.6, "weather": "sunny"}
	var rc := ctx.duplicate()
	rc["spot"] = "rocks"
	_eq(FishDB.weight_of("ureok", rc) > FishDB.weight_of("ureok", ctx) * 2.0, true, "갯바위는 우럭이 잘 나옴")
	_eq(FishDB.weight_of("mangsang", rc) < FishDB.weight_of("mangsang", ctx), true, "갯바위엔 망상어가 드묾")
	# 감성돔 비율: 방파제보다 갯바위에서 몇 배
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var g := {"breakwater": 0, "rocks": 0}
	for sp in g:
		var c := ctx.duplicate()
		c["spot"] = sp
		for i in 4000:
			if FishDB.pick_ctx(rng, c) == "gamseongdom":
				g[sp] += 1
	_eq(g.rocks > g.breakwater * 2, true, "갯바위 감성돔이 방파제보다 두 배 넘게 (%d / %d)" % [g.rocks, g.breakwater])
	# 물때: 하루 두 번 간조, 날마다 늦어짐
	_eq(Spots.low_tides(1)[0], Spots.FIRST_LOW, "첫날 첫 간조")
	_eq(Spots.low_tides(2)[0], Spots.FIRST_LOW + Spots.TIDE_SHIFT, "다음 날 50분 늦게")
	_eq(Spots.low_tides(1).size(), 2, "하루 두 번")
	var low: int = Spots.low_tides(1)[0]
	_eq(Spots.rocks_until(1, low), low + Spots.LOW_SPAN, "간조 때 열려 있고 한 시간 반 뒤 물이 듦")
	_eq(Spots.rocks_until(1, low + Spots.LOW_SPAN + 10), -1, "물이 들면 닫힘")
	var some := 0
	for d in range(1, 31):
		var times := Spots.rocks_fishing_times(d)
		if not times.is_empty():
			some += 1
		for t in times:
			_eq(Spots.can_fish_rocks(d, int(t[0])), true, "%d일 %s 갯바위 낚시 가능" % [d, Bus.clock(int(t[0]))])
			_eq(Spots.rocks_end(d, int(t[0])) <= int(t[1]), true, "%d일 끝나는 시각은 물이 들거나 시간대가 끝날 때" % d)
	_eq(some >= 20, true, "한 달 중 3분의 2 넘는 날은 갯바위 낚시 시간이 있음 (%d일)" % some)
	_eq(Spots.times_text([[6 * 60, 7 * 60 + 30]]), "06:00~07:30", "시간 글자")
	_eq(Spots.schedule("breakwater", SeaBackdrop.FISHING_SCHEDULE), SeaBackdrop.FISHING_SCHEDULE, "방파제 배경표 그대로")
	_eq(Spots.schedule("rocks", SeaBackdrop.FISHING_SCHEDULE)[0][1], "bg_fishing_rocks_night_v", "갯바위 그림 네 장이 다 있으면 갯바위 배경표 (11-19)")
	# 만수 이야기가 갯바위를 연다
	var ev: Array = Story.EVENTS.filter(func(e): return e.id == "mansu_rocks")
	_eq(ev.size(), 1, "만수 갯바위 사건")
	_eq("learned_tide" in ev[0].set and "caught_gamseongdom" in ev[0].needs, true, "감성돔을 잡아야 열림")
	_eq(Locations.get_loc("rocks").scene, "res://scenes/fishing/fishing.tscn", "갯바위는 낚시 화면")
	_eq(Locations.get_loc("rocks").unlock, "learned_tide", "물때를 배워야 열림")
	# 낚시 규칙: 갯바위 고기는 조금 더 크다
	var a := FishingLogic.new()
	a.spot = "rocks"
	_eq(a.spot, "rocks", "낚시 규칙에 낚시터")


## 이야기 목록: 메인, 서브, 오늘 부탁과 맥락 (11-19)
func _test_quests() -> void:
	# 주문과 게시판은 만난 사람만
	_eq(Orders.of(5, {}), {}, "아무도 안 만났으면 주문 없음")
	for d in range(2, 30):
		_eq(Orders.of(d, {"met_sundeok": true}).get("customer", ""), "최순덕", "%d일: 순덕 할머니만 만났으면 순덕 할머니 주문" % d)
	_eq(Orders.of(7).is_empty(), false, "flags 없이 부르면 예전처럼 아무나")
	for d in range(9, 30):
		for p in Board.posted_on(d, false, {"met_taesik": true}):
			_eq(p.who, "이장님", "%d일: 모르는 사람 자리는 이장이 붙임" % d)
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.day = 1
	_eq(Quests.main_quest(gs).id, "main_first_guest", "첫날 메인: 첫 번째 손님")
	gs.flags["first_guest_done"] = true
	gs.flags["met_sundeok"] = true
	gs.day = 2
	var m: Dictionary = Quests.main_quest(gs)
	_eq(m.id, "main_greet", "둘째 날 메인: 마을에 인사하기")
	_eq(m.progress, "0/4", "인사 0/4")
	_eq(m.target, "breakwater", "먼저 방파제 노인")
	_eq(m.who, "순덕 할머니", "인사하라고 한 사람")
	for f in ["met_mansu", "met_yongpal", "met_kyungja", "met_bokja"]:
		gs.flags[f] = true
	_eq(Quests.main_quest(gs).id, "main_first_month", "다 만나면 첫 달 버티기")
	gs.day = 40
	_eq(Quests.main_quest(gs).id, "main_ch3_act1_done", "네 주를 버티면 챕터 3")
	gs.flags["act1_done"] = true
	gs.arrears = 10000
	_eq(Quests.main_quest(gs).id, "main_ch3_mansu_month", "챕터 3 시작 뒤엔 밀린 돈이 있어도 이야기가 보임")
	gs.arrears = 0
	gs.flags.erase("act1_done")
	var keep: Dictionary = gs.flags.duplicate()
	for s in StoryCh3.STEPS:
		gs.flags[s.done] = true
	for k in StoryCh3.INVITES:
		gs.flags[k] = true
	_eq(Quests.main_quest(gs).id, "main_debt", "챕터 3을 마치면 대출 줄이기")
	gs.flags = keep
	gs.arrears = 10000
	_eq(Quests.main_quest(gs).goal.contains("밀린 돈"), true, "밀린 돈이 있으면 갚기")
	gs.arrears = 0
	# 서브: 부탁을 들은 뒤에만
	var subs: Array = Quests.sub_quests(gs).map(func(q): return q.id)
	_eq(subs, [], "아직 받은 부탁 없음 (12-22: 모두 듣고 받은 뒤에만 보인다)")
	_eq(Errands.mark_at(gs, "grandma", 10 * 60), "?", "순덕 할머니 부탁도 핀에 ?")
	Coop.take(gs)
	var sq: Dictionary = Quests.sub_quests(gs)[0]
	_eq(sq.id, "sub_sundeok", "받으면 목록에 생김")
	_eq(sq.progress, "0/1", "가진 것/필요한 것")
	_eq(Errands.mark_at(gs, "grandma", 10 * 60), "", "받고 물건이 없으면 표시 없음")
	gs.inventory = [{"id": "bolak", "size": 20.0, "day": gs.day}]
	_eq(Errands.mark_at(gs, "grandma", 10 * 60), "✓", "생선이 있으면 ✓")
	gs.inventory = []
	gs.flags["learned_tide_talk"] = true
	gs.flags["hw_haesol"] = true
	gs.flags["hw_lookout"] = true
	subs = Quests.sub_quests(gs).map(func(q): return q.id)
	_eq(subs, ["sub_sundeok", "sub_mansu", "sub_haesol"], "부탁을 들으면 생김")
	var hs: Dictionary = Quests.sub_quests(gs)[2]
	_eq(hs.progress, "1/3", "해솔 숙제 1/3")
	_eq(hs.target, "market", "다음 자랑거리는 시장")
	gs.flags["coop_open"] = true
	gs.flags["learned_tide"] = true
	_eq(Quests.sub_quests(gs).map(func(q): return q.id), ["sub_haesol"], "끝난 이야기는 사라짐")
	# 오늘 부탁: 모든 줄에 누가와 왜
	gs.flags["hall_open"] = true
	gs.flags["met_taesik"] = true
	gs.day = 12
	var daily: Array = Quests.daily_quests(gs)
	_eq(daily.size() >= 2, true, "주문 쪽지와 게시판 의뢰")
	for q in Quests.active(gs):
		_eq(q.who.is_empty() and q.kind != "main", false, "%s: 누가 부탁했는지 있음" % q.id)
		_eq(q.why.is_empty(), false, "%s: 왜 하는지 있음" % q.id)
	var names: Array = DayBrief.build(gs).sections.map(func(s): return s.name)
	_eq(names.has("메인 이야기") and names.has("마을 사람 이야기") and names.has("오늘 부탁"), true, "서랍에 이야기 세 칸")
	# 요약 (QuestTracker, 12-07): 지금 있는 곳 이야기가 먼저, 개수 제한
	var all_q := Quests.active(gs)
	var sm := Quests.summary(gs)
	_eq(sm.size(), all_q.size(), "요약은 이야기 수만큼")
	_eq(Quests.summary(gs, "", 2).size(), 2, "요약 줄 수 제한")
	var hall := Quests.summary(gs, "hall")
	_eq(hall[0].here and hall[0].target == "hall", true, "여기서 할 줄은 here, 갈 곳은 그 장소 (12-08 줄을 누르면 그리로)")
	_eq(hall[0].here, true, "마을회관에서는 게시판 의뢰가 먼저")
	_eq(hall.filter(func(r): return r.here).size(), all_q.filter(func(q): return q.target == "hall").size(), "여기서 할 수 있는 것은 모두 here")
	var first_not_here := hall.map(func(r): return r.here).find(false)
	_eq(first_not_here < 0 or hall.slice(first_not_here).all(func(r): return not r.here), true, "here 줄은 모두 앞에")
	_eq(sm.all(func(r): return not r.goal.contains("{")), true, "요약 글에 이름 틀이 남지 않음")
	gs.free()


## 아이스박스 골라 놓아주기, 쿨러, 낚시방 도구, 통발 (11-19, 여울 참고)
func _test_kits() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.day = 5
	gs.icebox_size = 2
	gs.store_catch({"id": "bolak", "size": 20.0})
	gs.store_catch({"id": "bolak", "size": 15.0})
	_eq(gs.store_catch({"id": "ureok", "size": 30.0}, false), {}, "골라 놓아주기: 바로 놓아주지 않음")
	_eq(gs.is_overfull(), true, "넘친 채로 둠")
	_eq(gs.release_fish(gs.inventory[0]), true, "고른 고기 놓아주기")
	_eq(gs.is_overfull(), false, "한 마리 놓아주면 들어감")
	_eq(gs.release_fish({"id": "x", "size": 1.0}), false, "없는 고기는 못 놓아줌")
	_eq(gs.store_catch({"id": "bolak", "size": 10.0}).is_empty(), false, "기본은 예전처럼 가장 싼 것을 놓아줌")
	# 쿨러
	gs.money = 1_000_000
	gs.cooler = 0
	gs.icebox_size = 10
	_eq(gs.buy_cooler(), "", "쿨러 사기")
	_eq(gs.icebox_size, KitDB.COOLERS[1].size, "칸 수가 늘어남")
	gs.cooler = KitDB.COOLERS.size() - 1
	_eq(gs.buy_cooler().is_empty(), false, "끝 단계면 더 못 삼")
	# 도구
	_eq(KitDB.level(gs.kits, "line"), 0, "처음엔 줄 없음")
	_eq(gs.buy_kit("line"), "", "줄 사기")
	_eq(gs.buy_kit("line"), "", "다음 단계 줄")
	_eq(KitDB.level(gs.kits, "line"), 2, "줄 2단계")
	_eq(KitDB.effect_text("line", 2), "장력이 5% 덜 오른다", "효과 글")
	_eq(KitDB.effect_text("hook", 1), "줄이 느슨해도 0.15초 더 버틴다", "소수 효과 글")
	for i in 4:
		gs.buy_kit("chair")
	_eq(gs.buy_kit("chair").is_empty(), false, "4단계 넘으면 못 삼")
	var l := FishingLogic.new()
	GearDB.apply(l, "rod_1", "reel_1")
	var base_t := l.tension_mult
	l.bite_mult = 1.0
	KitDB.apply(l, {"line": 4, "net": 2, "chair": 1, "lamp": 1, "boots": 1}, false, "sunny")
	_eq(l.tension_mult < base_t, true, "줄: 장력 덜 오름")
	_eq(is_equal_approx(l.land_at, 0.07), true, "뜰채: 7%에서 떠 올림")
	_eq(is_equal_approx(l.bite_mult, 1.04), true, "낮 맑은 날은 의자만")
	l.bite_mult = 1.0
	KitDB.apply(l, {"chair": 1, "lamp": 1, "boots": 1}, true, "rain")
	_eq(is_equal_approx(l.bite_mult, 1.13), true, "밤 비 오는 날은 의자, 랜턴, 장화")
	# 태클박스: 미끼 묶음이 더 들어감
	gs.kits["tacklebox"] = 2
	var before: int = maxi(gs.bait_count("worm"), 0)
	gs.buy_bait("worm")
	_eq(gs.bait_count("worm") - before, int(BaitDB.bait("worm").amount) + 4, "태클박스 2단계: 4개 더")
	# 통발
	_eq(KitDB.trap_night({}, 0, 3), [], "통발 없으면 빈손")
	var total := 0
	for d in range(1, 40):
		var got := KitDB.trap_night({"trap": 3}, 0, d)
		_eq(got.size() <= 2, true, "%d일: 통발 3단계는 두 마리까지" % d)
		total += got.size()
		for e in got:
			_eq(KitDB.TRAP_POOL.has(e.id), true, "통발엔 바위 고기")
	_eq(total > 20, true, "통발에 꾸준히 든다 (%d)" % total)
	_eq(KitDB.trap_night({"trap": 3}, 2, 5), [], "이미 차 있으면 더 안 듦")
	gs.kits = {"trap": 4}
	gs.inventory = []
	gs.icebox_size = 10
	for i in 10:
		gs.end_day()
	_eq(gs.trap_fish.size() <= 2, true, "걷지 않으면 통발 자리만큼만 쌓임")
	var had: int = gs.trap_fish.size()
	_eq(gs.haul_traps().size(), had, "방파제에서 걷기")
	_eq(gs.inventory.size(), had, "걷은 고기는 아이스박스로")
	_eq(gs.trap_fish.size(), 0, "통발 비움")
	gs.free()


## 영업 개편: 메뉴판, 값 수준, 손님 종류, 정산 줄 (11-19)
func _test_service_plan() -> void:
	_eq(ServicePlan.dish_options("bolak", {}), ["grill"], "배운 게 없으면 구이뿐")
	var fl := {"recipe_fish_fry": true, "menu_maeuntang": true, "menu_jorim": true}
	_eq(ServicePlan.dish_options("ureok", fl), ["grill", "fry", "hoe", "jorim", "maeuntang"], "우럭은 매운탕까지")
	_eq(ServicePlan.dish_options("bolak", fl).has("maeuntang"), false, "볼락은 매운탕 안 됨")
	var plan := {"dishes": {}}
	_eq(ServicePlan.next_dish(plan, "ureok", fl), "jorim", "누르면 다음 요리 (우럭은 회부터)")
	_eq(ServicePlan.dish_for(plan, "ureok", {}), "grill", "못 내는 요리면 구이")
	_eq(ServicePlan.dish_for({"dishes": {}}, "gamseongdom", {}), "hoe", "감성돔은 처음부터 회")
	var st := ServicePlan.settle("gourmet", 10000, "good", true)
	_eq(st.heart, false, "미식가는 노릇노릇해야 하트")
	_eq(ServicePlan.settle("gourmet", 10000, "perfect", true).tip, 4000, "미식가는 노릇하면 팁을 더")
	_eq(ServicePlan.settle("normal", 10000, "good", false).tip, 0, "늦으면 팁 없음")
	_eq(ServicePlan.KINDS.has("hurry"), false, "급한 손님은 없앰 (12-07)")
	# 손님 종류: 단골 이름이 들어간다
	var sch := []
	for i in 10:
		sch.append({"t": float(i), "name": "손님"})
	ServicePlan.assign_kinds(sch, ["최순덕"], 5)
	_eq(sch.filter(func(x): return x.kind == "regular").size(), 1, "단골 한 명")
	_eq(sch.filter(func(x): return x.name == "최순덕").size(), 1, "단골 이름")
	var any_hurry := false
	for dd in range(1, 40):
		var s2 := []
		for i in 10:
			s2.append({"t": float(i), "name": "손님"})
		ServicePlan.assign_kinds(s2, [], dd)
		any_hurry = any_hurry or s2.any(func(x): return x.kind == "hurry")
	_eq(any_hurry, false, "급한 손님은 오지 않음")
	# 영업 규칙에 넣기
	var l := DiningLogic.new()
	l.plan = {"dishes": {"bolak": "fry"}}
	l.flags = {"recipe_fish_fry": true}
	l.patience_mult = 0.85
	var inv := []
	for i in 12:
		inv.append({"id": "bolak", "size": 20.0, "day": 5})
	l.setup(5, inv, ["손님"])
	_eq(l.schedule.all(func(x): return x.has("kind")), true, "모든 손님에 종류")
	l.time = 999.0
	l._arrive()
	var g: Dictionary = l.guests[0]
	_eq(g.dish, "fry", "메뉴판대로 튀김")
	_eq(int(g.price) >= DiningLogic.dish_price_of("bolak", 20.0, "fry"), true, "메뉴판 값")
	_eq(float(g.patience) < l.patience_of(g.seat) * 1.4, true, "참는 시간이 정해짐")
	# 화난 이유
	l.guests[0].state = DiningLogic.GuestState.SEATED
	l.guests[0].ordered = true
	l._leave_angry(0)
	_eq(l.angry_list[0].reason, "kitchen", "주문을 받았는데 굽는 중에 가면 주방 탓")
	var lines := ServicePlan.ledger_lines({"served": [{"heart": true, "dish": "fry", "kind": "normal", "guest": "손님"}], "angry_list": l.angry_list})
	_eq(lines[0].contains("하트 1"), true, "정산: 하트")
	_eq(lines.any(func(x): return x.contains("튀김")), true, "정산: 인기 요리")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.inventory = []
	for i in 12:
		gs.inventory.append({"id": "bolak", "size": 20.0, "day": 5})
	gs.service_plan = {}
	_eq(ServicePlan.plan_of(gs).dishes, {}, "처음 메뉴판은 비어 있음")
	_eq(ServicePlan.forecast(gs).fish, 12, "낼 생선 수")
	gs.friendship = {"최순덕": 25}
	gs.day = 3
	_eq(ServicePlan.regulars(gs).size() <= 1, true, "하트 있는 사람만 단골")
	gs.free()


## 하루 서랍의 간조·만조 시각 (11-19)
func _test_tide_times() -> void:
	for d in range(1, 30):
		var t := Tide.today_times(d)
		_eq(t.low.size() >= 1 and t.low.size() <= 2, true, "%d일 간조 한두 번" % d)
		_eq(t.high.size() >= 1 and t.high.size() <= 2, true, "%d일 만조 한두 번" % d)
		for m in t.low:
			_eq(Spots.rocks_until(d, int(m)) >= 0, true, "%d일 간조엔 갯바위 물이 빠져 있음" % d)
	_eq(Tide.times_text(1).begins_with("간조 03:00"), true, "첫날 간조 03:00")


## 특별 손님 알아맞히기 대접 (11-19)
func _test_special_guest() -> void:
	_eq(SpecialGuest.styles_ok({}), ["grill", "raw"], "배운 게 없으면 구이와 회")
	_eq(SpecialGuest.styles_ok({}, "bolak"), ["grill"], "볼락은 회가 안 됨")
	var ok := SpecialGuest.styles_ok({"recipe_fish_fry": true, "menu_maeuntang": true})
	_eq(ok.has("fry") and ok.has("soup"), true, "튀김, 국물까지")
	var w := SpecialGuest.want(5, "최순덕", "bolak", "rain", ["grill"])
	_eq(w.style, "grill", "못 내는 갈래는 바라지 않음")
	_eq(w.hints.size(), 3, "힌트 세 줄")
	_eq(SpecialGuest.want(5, "최순덕", "bolak", "rain", ["grill"]), w, "같은 날 같은 손님은 같은 바람")
	var w2 := SpecialGuest.want(7, "박만수", "ureok", "rain", ok)
	_eq(w2.style in ok, true, "바라는 갈래는 낼 수 있는 것 안에서")
	var perfect := SpecialGuest.score(w2, {"id": "ureok", "size": 19.0 if w2.trait == "small" else 40.0, "day": 7}, SpecialGuest.STYLES[w2.style].dishes[0], 7)
	_eq(perfect.perfect, true, "셋 다 맞히면 완벽")
	_eq(perfect.stars, 3, "별 셋")
	_eq(SpecialGuest.score(w2, {"id": "bolak", "size": 12.0 if w2.trait != "small" else 29.0, "day": 5, "chilled": true}, "grill" if w2.style != "grill" else "fry", 7).stars, 1, "다 틀려도 별 하나")
	_eq(SpecialGuest.review(w2, perfect).contains("딱"), true, "세라 칭찬")
	_eq(SpecialGuest.next_tale({}, "최순덕").is_empty(), false, "사연 첫 토막")
	_eq(SpecialGuest.next_tale({"tale_최순덕": 3}, "최순덕"), "", "다 들으면 끝")
	_eq(SpecialGuest.style_of("jiri"), "soup", "맑은탕은 국물")


## 저녁 영업 재미 개편 (12-01, docs/식당_영업_재미_개편_2026-12-01.md)
## 12-24 개편: 두 접시, 물 한 잔, 먼저 하기, 요리마다 다른 시간, 등급 손님, 빈 시간 당기기
func _test_dining_hands() -> void:
	var mk := func(seat: int, grp: int, dish := "grill") -> Dictionary:
		return {"name": "x", "seat": seat, "group": grp, "ordered": true, "fish": "bolak", "size": 18.0, "entry": {"id": "bolak", "size": 18.0}, "dish": dish,
			"price": 6000, "state": DiningLogic.GuestState.SEATED, "wait": 3.0, "eat": 0.0, "cooked": true, "quality": "perfect", "patience": 32.0}
	# 두 접시: 이어 누르면 픽업대에 한 번만 들른다
	var d := DiningLogic.new()
	d.place_staff()
	d.guests = [mk.call(6, 0), mk.call(7, 0), mk.call(0, 1)]
	d.pass_dishes = [0, 1, 2]
	_eq([d.take(0), d.take(0), d.take(1), d.take(2)], [true, false, true, true], "세 접시를 맡음 (같은 접시는 한 번)")
	var most := 0
	for i in 400:
		d.update(1.0 / 30.0)
		most = maxi(most, d.tray.size() + int(d.holding >= 0))
	_eq(most, DiningLogic.TRAY_MAX, "한 번에 두 접시까지")
	_eq([d.served.size(), d.tray.size(), d.holding, d._task_count()], [3, 0, -1, 0], "셋 다 내고 손이 빔")
	_eq(d.events.filter(func(e): return e.type == "tray").size(), 1, "쟁반에 하나 더 얹은 건 한 번")
	# 쟁반에 얹은 손님이 그새 가면 그 접시는 버리고 나머지는 낸다
	var lv := DiningLogic.new()
	lv.place_staff()
	lv.guests = [mk.call(6, 0), mk.call(12, 1)]
	lv.pass_dishes = [0, 1]
	lv.take(0)
	lv.take(1)
	while lv.tray.is_empty():
		lv.update(1.0 / 30.0)
	lv._leave_angry(1)
	_eq([lv.tray.size(), lv.angry_list[0].reason], [0, "pass"], "쟁반 접시의 손님이 감")
	for i in 300:
		lv.update(1.0 / 30.0)
	_eq([lv.served.size(), lv._task_count()], [1, 0], "남은 손님에게는 냄")
	# 둘째 접시를 세라가 들고 오는 중이면 기다렸다 같이 든다
	var sw := DiningLogic.new()
	sw.place_staff()
	sw.guests = [mk.call(6, 0), mk.call(7, 0)]
	sw.pass_dishes = [0]
	sw.take(0)
	while sw.holding < 0 and sw.player.distance_to(DiningLogic.PASS_PICK) > 0.03:
		sw.update(1.0 / 30.0)
	sw._to_pass({"guest": 1, "t": 6.0, "total": 5.0, "burner": 0}, "perfect")
	_eq(sw.take_coming(), "ok", "들고 오는 둘째 접시를 맡음")
	for i in 300:
		sw.update(1.0 / 30.0)
	_eq([sw.events.any(func(e): return e.type == "tray"), sw.served.size()], [true, 2], "기다렸다 둘을 한 번에")
	# 물 한 잔: 한참 기다린 무리에게 한 번
	var w := DiningLogic.new()
	w.place_staff()
	w.guests = [mk.call(6, 0), mk.call(7, 0), mk.call(0, 1)]
	_eq(w.water_at(0), "none", "막 온 손님은 물이 필요 없음")
	for g in w.guests:
		g.wait = 14.0
	_eq([w.water_at(0), w.water_at(1), w.water_at(2)], ["ok", "going", "ok"], "무리는 한 번에, 다른 손님은 따로")
	var before: float = w.guests[0].wait
	var t := 0.0
	while not w.guests[0].get("water", false) and t < 20.0:
		w.update(1.0 / 30.0)
		t += 1.0 / 30.0
	_eq(absf(w.guests[0].wait - (before + t - DiningLogic.WATER_RELIEF)) < 0.1, true, "물을 받으면 기다림이 줄어듦")
	_eq([w.guests[1].get("water", false), w.water_at(0)], [true, "none"], "같이 온 사람도 받고 두 번은 없음")
	w.guests[2].wait = 20.0
	w.pass_dishes = [2]
	_eq(w.wants_water(2), false, "접시가 나와 있으면 물보다 접시")
	# 먼저 하기: 화구를 기다리는 주문을 앞으로
	var r := DiningLogic.new()
	r.queue = [4, 5, 6]
	_eq([r.rush(6), r.queue, r.rush(6), r.rush(9)], [true, [6, 4, 5], false, false], "누른 주문이 맨 앞으로")
	# 요리마다 다른 시간. 회는 타지 않는다
	_eq(DiningLogic.cook_time(20.0, "hoe") < DiningLogic.cook_time(20.0) and DiningLogic.cook_time(20.0) < DiningLogic.cook_time(20.0, "maeuntang"), true, "회는 빨리, 국물은 오래")
	var late := {"t": 20.0, "total": 5.0}
	_eq([DiningLogic.quality_at(late), DiningLogic.quality_at(late.merged({"raw": true}))], ["burnt", "good"], "회는 늦어도 타지 않음")
	# 등급이 오르면 손님이 는다. 예상 손님 수도 같다
	_eq(DiningLogic.GRADE_GUESTS.size(), ShopGrade.GRADES.size(), "등급마다 손님 수")
	var g1 := DiningLogic.new()
	g1.setup(9, _fish_box(16), ["손님"])
	var g6 := DiningLogic.new()
	g6.more_guests = DiningLogic.guests_of_grade(6)
	g6.setup(9, _fish_box(16), ["손님"])
	_eq(g6.schedule.size() - g1.schedule.size(), 5, "여섯째 등급은 다섯 명 더")
	_run_dining(g6, true)
	_eq([g6.angry, g6.served.size()], [0, g6.guests.size()], "늘어난 손님도 잘하면 다 받음")
	# 홀이 비고 할 일이 없으면 다음 손님을 당겨 부른다
	var c := DiningLogic.new()
	c.schedule = [{"t": 30.0, "name": "a", "group": 0, "wave": 1}, {"t": 33.0, "name": "b", "group": 1, "wave": 1}]
	for i in 45:
		c.update(1.0 / 30.0)
	_eq(c.schedule[0].t < 4.0 and absf(c.schedule[1].t - c.schedule[0].t - 3.0) < 0.01, true, "빈 시간을 당김 (사이 간격은 그대로)")


func _test_dining_fun() -> void:
	var fg = load("res://scripts/autoload/game_state.gd").new()
	_eq(fg.get("fast_forward"), null, "빨리감기는 없앰")
	fg.free()
	# 몰림: 손님이 세 번 몰려오고, 몰림 사이에 숨 돌릴 틈이 있다
	var d := DiningLogic.new()
	d.setup(5, _fish_box(14), ["손님"])
	var waves := {}
	for x in d.schedule:
		waves[int(x.wave)] = true
	_eq(waves.size(), DiningLogic.WAVES.size(), "손님이 세 번 몰려옴")
	var gap := 0.0
	for i in range(1, d.schedule.size()):
		if int(d.schedule[i].wave) != int(d.schedule[i - 1].wave):
			gap = maxf(gap, d.schedule[i].t - d.schedule[i - 1].t)
	_eq(gap >= 8.0, true, "몰림 사이 숨 돌릴 틈 (%.1f초)" % gap)
	# 무리는 한 자리 묶음에 붙어 앉는다
	_run_dining(d, true)
	var split := 0
	var by_group := {}
	for g in d.guests:
		if not by_group.has(g.group):
			by_group[g.group] = []
		by_group[g.group].append(g.seat)
	for grp in by_group:
		var cl := {}
		for seat in by_group[grp]:
			for ci in DiningLogic.CLUSTERS.size():
				if DiningLogic.CLUSTERS[ci].has(seat):
					cl[ci] = true
		if cl.size() > 1:
			split += 1
	_eq(split <= 1, true, "무리는 거의 붙어 앉음 (갈라진 무리 %d)" % split)
	var wave_ev := d.events.filter(func(e): return e.type == "wave")
	_eq(wave_ev.size(), DiningLogic.WAVES.size(), "몰릴 때마다 알림")
	# 주문 받기: 받는 순서가 곧 굽는 순서, 무리는 한 번에
	var o := DiningLogic.new()
	var mk := func(seat: int, grp: int) -> Dictionary:
		return {"name": "x", "seat": seat, "group": grp, "ordered": false, "fish": "bolak", "size": 18.0, "entry": {"id": "bolak", "size": 18.0},
			"price": 6000, "state": DiningLogic.GuestState.SEATED, "wait": 3.0, "eat": 0.0, "cooked": false, "quality": "", "patience": 32.0}
	o.guests = [mk.call(0, 0), mk.call(6, 1), mk.call(7, 1)]
	_eq(o.order_at(1), "ok", "주문 받으러 감")
	_eq(o.order_at(2), "going", "같은 무리는 벌써 받으러 가는 중")
	_eq(o.order_at(0), "ok", "다른 손님도 줄 세움")
	# 처음 굽기 시작한 손님을 적어 둔다 (끝까지 기다렸다 보면 먼저 구운 접시가 다 익어 목록에서 빠져 있을 수 있다)
	var cooked_first := -1
	for i in 200:
		o.update(1.0 / 30.0)
		if cooked_first < 0 and not o.cooking.is_empty():
			cooked_first = int(o.cooking[0].guest)
	_eq(o.guests.map(func(g): return g.ordered), [true, true, true], "모두 주문 받음")
	_eq(cooked_first in [1, 2], true, "먼저 받은 무리부터 굽기 시작")
	_eq(o.guests[1].wait < 3.0 + 200.0 / 30.0, true, "주문을 받으면 기다림이 조금 풀림")
	# 이어 하기: 두 손님 주문을 이어 받으면 홀 자리로 돌아오지 않는다
	var c := DiningLogic.new()
	c.guests = [mk.call(10, 0), mk.call(12, 1)]
	c.order_at(0)
	c.order_at(1)
	var home_visits := 0
	var was_home := true
	for i in 400:
		c.update(1.0 / 30.0)
		var home := c.player.distance_to(DiningLogic.HALL_HOME) < 0.001
		if home and not was_home:
			home_visits += 1
		was_home = home
	_eq([c.guests[0].ordered, c.guests[1].ordered], [true, true], "둘 다 받음")
	_eq(home_visits, 1, "다 받고 한 번만 돌아옴")
	_eq(c.events.any(func(e): return e.type == "chain"), true, "이어 하기 알림")
	# 주문을 너무 안 받으면 화나서 가고, 생선은 아이스박스로
	var an := DiningLogic.new()
	an.guests = [mk.call(0, 0)]
	for i in 40 * 30:
		an.update(1.0 / 30.0)
	_eq([an.angry, an.angry_list[0].reason, an.inventory.size()], [1, "order", 1], "주문을 안 받으면 화나서 감")
	# 빈 그릇이 남은 테이블에 앉으면 기분이 상한 채로 시작
	var dt := DiningLogic.new()
	dt.dirty = {6: 0.0}
	_eq([dt.cluster_dirty(7), dt.cluster_dirty(0)], [true, false], "빈 그릇이 있는 테이블")
	# 솜씨가 결과를 바꾼다: 잘하는 사람과 늦게 알아채는 사람 (열 날)
	var res := {}
	for react in [0.3, 3.5]:
		var hearts := 0
		var idle := 0.0
		var total := 0.0
		for day in range(3, 13):
			var r := DiningLogic.new()
			r.setup(day, _fish_box(14), ["손님"])
			var t := 0.0
			while not r.is_over() and t < 300.0:
				r.autoplay(1.0 / 30.0, 0.35, react < 1.0, react)
				if r.idle():
					idle += 1.0 / 30.0
				r.update(1.0 / 30.0)
				t += 1.0 / 30.0
			total += t
			hearts += r.served.filter(func(x): return x.heart).size()
		res[react] = [hearts, idle / total]
	# 12-03 서빙을 이어 하게 되며 느린 사람도 조금 나아졌다 (1.57배 → 1.49배)
	_eq(res[0.3][0] >= res[3.5][0] * 1.4, true, "잘하면 하트가 훨씬 많음 (%d vs %d)" % [res[0.3][0], res[3.5][0]])
	_eq(res[0.3][1] < 0.3, true, "할 일 없는 시간이 30%% 아래 (%d%%)" % int(res[0.3][1] * 100.0))
	print("영업 솜씨: 하트 %d vs %d, 한가함 %d%%" % [res[0.3][0], res[3.5][0], int(res[0.3][1] * 100.0)])
	_test_dining_hands()
	# 오늘 목표 별 셋
	var gl := DiningLogic.new()
	gl.setup(6, _fish_box(14), ["손님"])
	_eq(gl.goals.size(), 3, "목표 셋")
	_eq(gl.goals[0].id, "hearts", "첫째는 하트")
	_eq(ServiceGoals.pick(6, gl.schedule), gl.goals, "같은 날은 같은 목표")
	var ids := gl.goals.map(func(g): return g.id)
	_eq(ids.size(), {ids[0]: 1, ids[1]: 1, ids[2]: 1}.size(), "목표가 겹치지 않음")
	for g in gl.goals:
		if g.id in ["gourmet", "regular"]:
			_eq(gl.schedule.any(func(x): return x.kind == g.id), true, "%s 목표는 그 손님이 올 때만" % g.id)
	_eq(ServiceGoals.stars(gl.goals, gl), 0, "시작할 땐 별 없음")
	_run_dining(gl, true)
	var st := ServiceGoals.stars(gl.goals, gl)
	_eq(st >= 2, true, "잘하면 별 둘 넘게 (%d)" % st)
	var lazy := DiningLogic.new()
	lazy.setup(6, _fish_box(14), ["손님"])
	_run_dining(lazy, false)
	_eq(ServiceGoals.stars(lazy.goals, lazy), 0, "가만히 있으면 별 없음")
	_eq(ServiceGoals.progress({"id": "no_angry", "goal": 0}, lazy).failed, true, "화난 손님이 있으면 그 목표는 실패")
	# 12-22 목표 조임: 빠른 손은 별이 많고 느린 손은 적다 (열두 날)
	var star := {}
	for react in [0.4, 3.5]:
		star[react] = 0
		for day in range(3, 15):
			var q := DiningLogic.new()
			q.setup(day, _fish_box(14), ["손님"])
			var qt := 0.0
			while not q.is_over() and qt < 300.0:
				q.autoplay(1.0 / 20.0, 0.35, react < 1.0, react)
				q.update(1.0 / 20.0)
				qt += 1.0 / 20.0
			star[react] += ServiceGoals.stars(q.goals, q)
	_eq(star[0.4] >= star[3.5] + 10, true, "빠르면 별이 훨씬 많음 (%d vs %d)" % [star[0.4], star[3.5]])
	# 단골은 저마다 다른 말을 하고, 오늘 특별 손님은 단골로 또 오지 않는다
	var said := {}
	for who in Friends.PEOPLE:
		_eq(ServicePlan.REGULAR_SAYS.has(who), true, "%s 단골 말" % who)
		said[ServicePlan.REGULAR_SAYS.get(who, [""])[0]] = true
	_eq(said.size(), Friends.PEOPLE.size(), "단골 말이 겹치지 않음")
	var rg = load("res://scripts/autoload/game_state.gd").new()
	rg.day = 24
	rg.friendship = {"최순덕": 60, "박만수": 60}
	rg.flags["vip_plan"] = {"day": 24, "name": "박만수", "fish": "bolak"}
	_eq(ServicePlan.regulars(rg).has("박만수"), false, "특별 손님은 단골로 또 오지 않음")
	rg.free()
	# 단골로 온 마을 사람은 자기 얼굴
	_eq(GuestSD.face_for("최순덕"), "sundeok", "순덕 할머니 얼굴")
	_eq(GuestSD.face_for("낚시꾼"), "guest_fisher", "이름 없는 손님 얼굴은 그대로")
	# 하트 잇기가 끊기면 알림
	var cb := DiningLogic.new()
	cb.guests = [mk.call(0, 0)]
	cb.combo = 3
	cb._leave_angry(0)
	_eq(cb.events.any(func(e): return e.type == "combo_break" and e.was == 3), true, "하트 잇기 끊김 알림")


## 특별 손님 여덟 명 (11-25): 말투와 사연
func _test_special_more() -> void:
	_eq(Orders.CUSTOMERS.size(), 8, "특별 손님 여덟 명")
	for c in Orders.CUSTOMERS:
		_eq(Friends.PEOPLE.has(c.name), true, "%s 친밀도가 있음" % c.name)
		_eq(Friends.person(c.name).met, c.met, "%s 만난 표시가 같음" % c.name)
		_eq(SpecialGuest.TALES.get(c.name, []).size(), 3, "%s 사연 세 토막" % c.name)
		_eq(c.react.size(), 3, "%s 먹고 하는 말 셋" % c.name)
		_eq(Portraits.path(c.name).is_empty(), false, "%s 일러스트" % c.name)
		for l in c.lines:
			_eq(l.contains("%s"), true, "%s 주문 말에 생선 자리" % c.name)
	for t in SpecialGuest.TONE_HINTS:
		var th: Dictionary = SpecialGuest.TONE_HINTS[t]
		for k in SpecialGuest.STYLES.keys() + SpecialGuest.TRAITS.keys():
			_eq(th.has(k) and th[k].size() == 2, true, "%s 말투 %s" % [t, k])
	var all := SpecialGuest.STYLES.keys()
	for d in range(2, 40):
		for h in SpecialGuest.want(d, "김해솔", "bolak", "rain", all).hints:
			_eq(h.contains("한잔") or h.contains("구먼"), false, "해솔이는 어른 말을 안 함")
	_eq(SpecialGuest.ask("김해솔", "볼락", false, true), "볼락 있어요? 저 그거 먹으러 왔어요.", "해솔 첫마디")
	_eq(SpecialGuest.ask("최순덕", "볼락", false, false).contains("볼락은"), true, "어르신 첫마디 조사")
	_eq(Friends.to("김해솔"), "해솔이에게", "아이에게")
	_eq(Friends.to("문경자"), "경자 할머니께", "어른께")
	var seen := {}
	for d in range(2, 80):
		seen[Orders.of(d).customer] = true
	_eq(seen.size(), 8, "여덟 명이 다 주문함")


## 챕터 3 (StoryCh3): 안내대로만 다니면 끝까지 간다
func _test_ch3() -> void:
	for route in [0, 1]:
		var gs = load("res://scripts/autoload/game_state.gd").new()
		gs.day = 29
		for f in ["first_guest_done", "met_mansu", "met_yongpal", "met_kyungja", "met_bokja", "met_haesol", "hall_open", "met_taesik", "met_sundeok"]:
			gs.flags[f] = true
		# 다른 이야기는 다 본 것으로
		for ev in Story.EVENTS:
			gs.flags["ev_" + ev.id] = true
		var per_day := {}
		var guard := 0
		while not gs.flags.get("ch3_done", false) and gs.day < 70 and guard < 400:
			guard += 1
			var st := StoryCh3.step(gs)
			_eq(st.is_empty(), false, "할 일이 있음")
			if st.target.is_empty():
				gs.day += 1
				continue
			_eq(Locations.is_unlocked(st.target, gs.flags), true, "%s 안내한 곳이 열려 있음 (%s)" % [st.done, st.target])
			gs.inventory = [{"id": "bolak", "size": 18.0, "day": gs.day}, {"id": "noraemi", "size": 22.0, "day": gs.day}, {"id": "ureok", "size": 26.0, "day": gs.day}, {"id": "bolak", "size": 14.0, "day": gs.day}]
			if st.done == "lab_data" and gs.specimens.size() < 3:
				gs.specimens[["bolak", "noraemi", "ureok"][gs.specimens.size()]] = 20.0
				if gs.specimens.size() == 3:
					gs.flags["lab_3"] = true
				gs.day += 1
				continue
			Story.sync(gs)
			var ev := {}
			for m in [7 * 60, 10 * 60, 12 * 60, 15 * 60]:
				ev = Story.pending(st.target, gs.day, m, gs.flags)
				if not ev.is_empty():
					break
			_eq(ev.is_empty(), false, "%d일 %s: %s에 가면 사건이 있음" % [gs.day, st.done, st.target])
			if ev.is_empty():
				break
			Story.finish(ev, gs, route if ev.has("choice") else -1)
			per_day[gs.day] = int(per_day.get(gs.day, 0)) + 1
		_eq(gs.flags.get("ch3_done", false), true, "갈래 %d: 챕터 3을 마침 (%d일)" % [route, gs.day])
		_eq(gs.flags.get("geonwoo_given", false), route == 0, "전하기로 했을 때만 만수에게 감")
		_eq(StoryCh3.step(gs), {}, "마치면 할 일 없음")
		_eq(Menu.on_menu(gs.flags, "haemultang"), true, "잔치에서 해물탕을 배움")
		_eq(gs.reputation >= 39, true, "평판이 오름")
		print("챕터 3 갈래 %d: %d일차에 끝" % [route, gs.day])
		gs.free()
	# 조건: 29일 전엔 안 나오고, 재료가 없으면 잔치가 안 열리고, 가져갈 때 값싼 것부터
	_eq(Story.pending("home", 28, 600, {"met_mansu": true, "met_yongpal": true, "met_kyungja": true, "met_bokja": true}), {}, "28일엔 아직")
	var g2 = load("res://scripts/autoload/game_state.gd").new()
	g2.inventory = [{"id": "gamseongdom", "size": 40.0}, {"id": "bolak", "size": 25.0}, {"id": "bolak", "size": 13.0}, {"id": "noraemi", "size": 20.0}]
	Story.sync(g2)
	_eq(g2.flags.ready_feast, true, "어종 셋")
	StoryCh3.take(g2, {"fish": 2})
	_eq(g2.inventory.any(func(e): return e.id == "gamseongdom"), true, "비싼 고기는 남김")
	_eq(g2.inventory.size(), 2, "두 마리 가져감")
	Story.sync(g2)
	_eq(g2.flags.ready_feast, false, "모자라면 꺼짐")
	g2.free()
	for ev in StoryCh3.EVENTS:
		for n in ev.get("friend", {}):
			_eq(Friends.PEOPLE.has(n), true, "%s 친밀도 대상 %s" % [ev.id, n])
		for l in ev.lines:
			if not str(l.speaker).is_empty():
				_eq(Portraits.SPEAKERS.has(l.speaker), true, "%s 말하는 사람 %s" % [ev.id, l.speaker])


## 빈 장소 넷 (Places)
func _test_places() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.day = 30
	for id in ["lookout", "school", "guesthouse", "lab"]:
		_eq(Locations.get_loc(id).scene, "res://scenes/places/%s.tscn" % id, "%s 장면" % id)
	_eq(Places.left_today(gs, 600), ["lookout"], "처음엔 전망대만")
	var f := Places.forecast(30)
	_eq(f.size(), 2, "내일과 모레")
	_eq(f[0].lines[0].contains(SeaDay.of(31).weather_name), true, "내일 날씨")
	Places.mark(gs, "lookout")
	_eq(Places.done_today(gs, "lookout"), true, "하루 한 번")
	# 분교
	for d in range(1, 30):
		var q := Places.quiz(d)
		_eq(q.size(), 3, "세 문제")
		for x in q:
			_eq(x.choices.has(x.fish) and x.choices.size() == 4, true, "보기 넷에 정답")
			var names: Array = x.choices.duplicate()
			names.sort()
			_eq(names.all(func(c): return x.choices.count(c) == 1), true, "보기가 안 겹침")
	for id in FishDB.FISH:
		_eq(Places.quiz_fact(id).contains(FishDB.get_fish(id).name), false, "%s 힌트에 이름 없음" % id)
	gs.flags["met_haesol"] = true
	_eq(Places.is_open(gs, "school", 600), false, "오전엔 수업 중")
	_eq(Places.is_open(gs, "school", 15 * 60), true, "오후엔 해솔")
	var gift := Places.finish_quiz(gs, 3)
	_eq(gs.produce.get(gift, 0), 1, "다 맞히면 재료 하나")
	_eq(gs.friendship["김해솔"], 6, "해솔 친밀도")
	_eq(Places.finish_quiz(gs, 3), "", "하루 한 번만")
	# 민박
	gs.flags["inn_open"] = true
	gs.inventory = [{"id": "gamseongdom", "size": 45.0, "day": 30}]
	_eq(Places.inn_deliver(gs), 0, "비싼 생선은 안 받음")
	for i in 4:
		gs.inventory.append({"id": "bolak", "size": 15.0 + i, "day": 30})
	var before: int = gs.money
	var pay := Places.inn_deliver(gs)
	_eq(pay > 0 and gs.money == before + pay, true, "사례금")
	_eq(gs.inventory.size(), 5 - Places.inn_count(30), "마리 수만큼 나감")
	_eq(Places.inn_deliver(gs), 0, "하루 한 번")
	_eq(Bus.visitors(0, 31, gs.flags), 1, "다음 날 민박 손님 하나")
	_eq(Bus.visitors(0, 32, gs.flags), 0, "그다음 날은 없음")
	# 연구소
	gs.inventory = [{"id": "bolak", "size": 20.0, "day": 30}, {"id": "noraemi", "size": 22.0, "day": 30}]
	var r := Places.record(gs, gs.inventory[0])
	_eq(r.new and int(r.pay) == 8000, true, "처음 보는 볼락")
	_eq(gs.inventory.size(), 2, "고기는 돌려받음")
	_eq(Places.record(gs, gs.inventory[1]), {}, "하루 한 마리")
	gs.day += 1
	_eq(Places.specimen_pay(gs, {"id": "bolak", "size": 21.0}), 0, "조금 큰 건 기록 안 함")
	_eq(Places.specimen_pay(gs, {"id": "bolak", "size": 22.5}), 3000, "훨씬 크면 기록 갱신")
	Places.record(gs, gs.inventory[1])
	gs.day += 1
	_eq(Places.record(gs, {"id": "ureok", "size": 25.0}).stage, 3, "세 가지 단계")
	_eq(gs.flags.get("lab_3", false), true, "서윤 이야기 열림")
	gs.day += 1
	for id in FishDB.FISH:
		gs.day += 1
		Places.record(gs, {"id": id, "size": 30.0})
	_eq(gs.specimens.size(), FishDB.FISH.size(), "모든 어종")
	_eq(gs.flags.get("lab_8", false), true, "마지막 단계")
	gs.free()


## 11-26: 실제 물가, 경매 시세, 어종별 입질·힘겨루기, 특별 손님 고기 따로 두기 등
func _test_1126() -> void:
	# 실제 물가 순서 (중간 크기)
	var mid := func(id): return FishDB.value_of(id, lerpf(FishDB.FISH[id].min_cm, FishDB.FISH[id].max_cm, 0.5))
	_eq(mid.call("hakgongchi") < mid.call("noraemi"), true, "학공치는 노래미보다 쌈")
	_eq(mid.call("hakgongchi") < 3000, true, "학공치 한 마리는 3천 원 아래")
	_eq(mid.call("mangsang") < mid.call("hakgongchi"), true, "망상어가 제일 쌈")
	_eq(mid.call("bolak") > mid.call("noraemi"), true, "볼락이 노래미보다 비쌈")
	_eq(mid.call("nongeo") > mid.call("ureok"), true, "농어가 우럭보다 비쌈")
	_eq(mid.call("gamseongdom") > mid.call("nongeo"), true, "감성돔이 가장 비쌈")
	# 경매 시세: 날마다 다르지만 폭 안에서, 평균은 1 근처
	var diff := false
	var sum := 0.0
	var lo := 9.0
	var hi := 0.0
	for d in range(2, 202):
		var m := Market.daily("bolak", d)
		sum += m
		lo = minf(lo, m)
		hi = maxf(hi, m)
		if absf(m - Market.daily("bolak", d - 1)) > 0.01:
			diff = true
	_eq(diff, true, "시세가 날마다 바뀜")
	_eq(lo >= 0.7 and hi <= 1.3, true, "시세는 0.7~1.3 안")
	_eq(absf(sum / 200.0 - 1.0) < 0.06, true, "평균 시세는 1 근처 (고기 가치 유지)")
	_eq(Market.daily("bolak", 0), 1.0, "날짜 없으면 기본값")
	_eq(Market.daily("bolak", 9), Market.daily("bolak", 9), "같은 날은 같은 시세")
	_eq(Market.price("ureok", 30.0, 9) > Market.price("hakgongchi", 30.0, 9), true, "시세가 움직여도 우럭은 학공치보다 비쌈")
	_eq(Market.change_text("bolak", 1), "보합", "첫날은 보합")
	# 어종별 입질: 찌가 내려앉을 때 고기가 정해지고 입질 모양이 다르다
	var w := _new_logic(5)
	w.catch_count = 1
	w.forgiving = false
	_cast(w)
	_eq(w.fish_id.is_empty(), false, "기다릴 때 이미 찌 밑 고기가 정해짐")
	var gw := FishingLogic.new()
	gw.forgiving = false
	gw.fish_id = "gamseongdom"
	var nw := FishingLogic.new()
	nw.forgiving = false
	nw.fish_id = "nongeo"
	_eq(gw.bite_window() > nw.bite_window(), true, "감성돔은 천천히, 농어는 순식간에 잠김")
	_eq(gw.perfect_zone().x > nw.perfect_zone().x, true, "감성돔은 늦게, 농어는 일찍 채야 함")
	_eq(FishDB.bite_text("bolak").is_empty(), false, "입질 설명")
	# 옆으로 달리는 쪽: 바위 고기는 바위 쪽으로, 노래미는 좌우 번갈아 (5동작 중 side일 때)
	var rock_same := 0
	var alt := 0
	for sd in 200:
		var f := _new_logic(100 + sd)
		f.fish_id = "ureok"
		f.rock_dir = 1
		if f._choose_dir() == 1:
			rock_same += 1
		var g := _new_logic(300 + sd)
		g.fish_id = "noraemi"
		g.run_dir_last = 1
		if g._choose_dir() == -1:
			alt += 1
	_eq(rock_same >= 120, true, "우럭은 바위 쪽으로 (%d/200)" % rock_same)
	_eq(alt, 200, "노래미는 좌우 번갈아")
	# 예고: 옆으로 달리기 전에 그쪽을 미리 알린다
	var wf := _new_logic(77)
	wf.forgiving = false
	wf.catch_count = 1
	wf.fish_id = "mangsang"
	wf.fish_size = 20.0
	wf.state = FishingLogic.State.BITE
	wf.bite_depth = 0.5
	wf._hook()
	wf.moves_left = 3
	wf.next_move = "side"
	wf.next_dir = -1
	wf._rest_time = FishingLogic.WARN_TIME - 0.01
	_eq(wf.incoming(), -1, "곧 달릴 쪽 예고")
	_eq(FishCoach.coach_for(wf).key, "incoming", "예고 코치")
	wf._rest_time = 0.01
	wf.update(0.02, true)
	_eq(wf.move == "side" and wf.run_dir == -1, true, "예고한 쪽으로 달림")
	# 낚시 코치 글 (11-26 사용자: 화살표 하나로는 뭘 할지 모르겠다)

	var cl := FishingLogic.new()
	_eq(FishCoach.coach_for(cl).title, "꾹 눌러 힘 모으기", "기다릴 때 코치")
	cl.state = FishingLogic.State.BITE
	_eq(FishCoach.coach_for(cl).kind, "hot", "입질은 급한 색")
	cl.state = FishingLogic.State.REELING
	cl.fish_id = "noraemi"
	cl.tension = 0.4
	cl.move = "side"
	cl.run_dir = 1
	var cc: Dictionary = FishCoach.coach_for(cl)
	_eq(cc.title, "왼쪽으로 끌어요!", "오른쪽으로 차고 나가면 왼쪽으로")
	_eq(cc.dir, -1, "기호는 왼쪽으로 흔들림")
	cl.countering = true
	_eq(FishCoach.coach_for(cl).kind, "good", "잘 버티면 연두")
	cl.tension = 0.95
	_eq(FishCoach.coach_for(cl).title, "손을 떼요!", "줄 끊김 직전이 먼저")
	# 마을 사람 부탁 (Errands): 말 걸어 받고, 물건을 갖다주면 돈과 친밀도
	var eg = load("res://scripts/autoload/game_state.gd").new()
	eg.day = 5
	eg.flags["met_bokja"] = true
	var off: Dictionary = Errands.offer_for(eg, "김복자")
	_eq(off.get("id", ""), "bokja_maeuntang", "복자 첫 부탁")
	_eq(Errands.offer_for(eg, "문경자").is_empty(), true, "안 만난 사람은 부탁 없음")
	Errands.take(eg, off.id)
	_eq(Errands.offer_for(eg, "김복자").is_empty(), true, "하고 있으면 새 부탁 없음")
	_eq(Quests.sub_quests(eg).any(func(q): return q.id == "sub_er_bokja_maeuntang"), true, "수첩 이야기에 들어감")
	_eq(Errands.can_finish(eg, off.id), false, "물건이 없으면 못 전함")
	eg.inventory = [{"id": "noraemi", "size": 20.0, "day": 5}, {"id": "noraemi", "size": 28.0, "day": 4}]
	var before: int = eg.money
	var gotr := Errands.finish(eg, off.id)
	_eq(gotr > 0 and eg.money == before + gotr, true, "보상 받음")
	_eq(eg.inventory.size() == 1 and eg.inventory[0].day == 5, true, "오래된 것부터 냄")
	_eq(int(eg.friendship.get("김복자", 0)), Errands.FRIEND, "친밀도 오름")
	_eq(Errands.offer_for(eg, "김복자").is_empty(), true, "오늘은 다음 부탁 없음")
	eg.day = 6
	_eq(Errands.offer_for(eg, "김복자").get("id", ""), "bokja_dadaegi", "다음 날 다음 부탁")
	_eq(Errands.ask_lines("bokja_dadaegi").back().speaker, "{player}", "주인공이 대답")
	_eq(Errands.request_lines("bokja_dadaegi").back().speaker, "김복자", "듣기만 하고 고른다")
	var bp: String = Friends.person("김복자").place
	var bt: int = int(Friends.person("김복자").get("time", [12 * 60, 13 * 60])[0])
	_eq(Errands.mark_at(eg, bp, bt), "?", "부탁이 있으면 핀에 ?")
	Errands.take(eg, "bokja_dadaegi")
	_eq(Errands.mark_at(eg, bp, bt), "", "받고 물건이 없으면 표시 없음")
	eg.produce["gochu"] = 3
	_eq(Errands.mark_at(eg, bp, bt), "✓", "전할 수 있으면 ✓")
	_eq(Friends.heart_text(2), "♥ 2/5", "하트 줄 대신 단계 숫자")
	# 지도 시간 흐름 (12-03): 시각 빛과 길 따라 걷는 경로
	_eq(DayLight.tint(12 * 60) == Color.WHITE, true, "한낮 지도는 그대로")
	_eq(DayLight.tint(22 * 60).v < 0.8, true, "밤 지도는 어둡다")
	_eq(DayLight.tint(18 * 60).r > DayLight.tint(18 * 60).b, true, "노을은 붉다")
	var rt := Locations.route("store", "home")
	_eq(rt[0] == Locations.door_pos("store") and rt.back() == Locations.door_pos("home"), true, "경로는 출발 문 앞에서 도착 문 앞까지")
	_eq(rt.size() > 3, true, "경로는 길 갈림점을 지난다")
	_eq(Locations.road_path("st_m", "d_home").front() == "st_m" and Locations.road_path("st_m", "d_home").back() == "d_home", true, "갈림점 길 양 끝")
	# 길로만 다닌다 (12-03): 장소마다 문 앞 갈림점이 있고, 모든 장소가 길로 이어지고, 경로의 모든 점이 갈림점이다
	for lid in Locations.LIST:
		var dn: String = Locations.LOC_NODE.get(lid, "")
		_eq(dn.begins_with("d_") and Locations.ROAD_NODES.has(dn), true, "%s 문 앞 자리" % lid)
		var dp := Locations.door_pos(lid)
		_eq(dp.x > 0.0 and dp.x < 1.0 and dp.y > 0.0 and dp.y < 1.0, true, "%s 문 앞은 지도 안" % lid)
		_eq(Locations.road_px("d_shop", dn) < INF, true, "%s 가게에서 길로 닿는다" % lid)
	var road_pts := Locations.ROAD_NODES.values().map(func(v): return (v as Vector2) / Locations.MAP_PX)
	_eq(Locations.route("lookout", "cave").all(func(p): return p in road_pts), true, "걷는 길의 점은 모두 길 갈림점")
	for wk in Walkers.LIST:
		for tr in wk.trips:
			_eq(Walkers.trip_nodes(tr).all(func(n): return Locations.ROAD_NODES.has(n)), true, "%s 걷는 길은 길 위" % wk.id)
	# 순덕 할머니: 닭장 부탁(Coop.QUESTS)과 마을 사람 부탁이 겹치지 않는다 (12-03)
	var sg = load("res://scripts/autoload/game_state.gd").new()
	sg.day = 4
	sg.flags[Friends.person("최순덕").met] = true
	_eq(Errands.offer_for(sg, "최순덕").is_empty(), true, "닭장 열기 전엔 순덕 마을 사람 부탁 없음")
	_eq(Quests.sub_quests(sg).size(), 0, "받기 전엔 목록에 없음")
	Coop.take(sg)
	_eq(Quests.sub_quests(sg).filter(func(q): return q.who == "순덕 할머니" or q.who == "최순덕").size(), 1, "순덕 이야기는 하나만")
	sg.flags["coop_open"] = true
	_eq(Errands.offer_for(sg, "최순덕").get("id", ""), "sundeok_jesa", "닭장이 열리면 다음 부탁")
	for eid in Errands.LIST:
		_eq(Portraits.path(Errands.LIST[eid].who).is_empty(), false, "부탁하는 사람 일러스트 있음 " + eid)
	# 처음 온 곳 안내, 도감 타일, 서랍 탭
	_eq(Guides.LIST.has("garden"), true, "텃밭 안내가 있음")
	for gid in Guides.LIST:
		_eq(Guides.LIST[gid][1].size() <= 3, true, "안내는 세 단계 안쪽 " + gid)
	_eq(DexInfo.tiles("bolak").size(), 4, "도감 요령 타일 네 칸")
	_eq(DexInfo.tiles("bolak")[0][2], "발밑", "볼락은 발밑")
	var tabs_all: Array = []
	for t in DayBrief.TAB_SECTIONS:
		tabs_all.append_array(DayBrief.TAB_SECTIONS[t])
	var dg = load("res://scripts/autoload/game_state.gd").new()
	dg.day = 9
	dg.flags["first_guest_done"] = true
	for sec in DayBrief.build(dg).sections:
		_eq(sec.name in tabs_all, true, "서랍 구역이 탭 하나에 들어감 " + sec.name)
	_eq(Places.forecast_cards(5).size(), 2, "전망대 카드 둘")
	# 첫 힘겨루기 코치: 멈추는 코치는 key가 있다
	var kl := FishingLogic.new()
	kl.state = FishingLogic.State.REELING
	kl.fish_id = "noraemi"
	kl.tension = 0.4
	_eq(FishCoach.coach_for(kl).key, "reel", "감기 코치 key")
	kl.move = "side"
	kl.run_dir = 1
	_eq(FishCoach.coach_for(kl).key in FishCoach.PAUSE_KEYS, false, "동작은 그림 안내가 멈추니 코치는 또 안 멈춤")
	for mv in ["side", "run", "dive", "shake", "jump"]:
		_eq(FishCoach.move_coach(mv, 1).key, mv, "동작마다 다른 코치 " + mv)
		_eq(FishCoach.soon_coach(mv, 1).title.is_empty(), false, "동작마다 다른 예고 " + mv)
		_eq(FishCoach.move_pop(mv, 1).is_empty(), false, "동작마다 뜨는 글 " + mv)
	kl.move = ""
	kl.run_dir = 0
	kl.tension = 0.1
	_eq(FishCoach.coach_for(kl).key in FishCoach.PAUSE_KEYS, false, "느슨함 안내는 멈추지 않음")
	_eq(Guides.LIST.has("school") and Guides.LIST.has("lab") and Guides.LIST.has("guesthouse"), true, "남은 장소 안내")
	# 날씨 배경: 그림이 있는 시각만 바꾸고 맑음은 그대로
	var ws := Spots.weather_schedule(SeaBackdrop.FISHING_SCHEDULE, "sunny")
	_eq(ws, SeaBackdrop.FISHING_SCHEDULE, "맑음은 원래 그림")
	var wr := Spots.weather_schedule([[0, "bg_fishing_night_v"]], "nope")
	_eq(wr[0][1], "bg_fishing_night_v", "날씨 그림이 없으면 원래 그림")
	_eq(Spots.sun_visible("rain") or Spots.sun_visible("cloudy"), false, "흐림과 비엔 해가 안 보임")
	_eq(Spots.wave_strength(12.0) > Spots.wave_strength(2.0), true, "바람이 셀수록 물결이 크다")
	# 하늘과 바람은 따로: 비인데 바람 약한 날도, 맑은데 강풍인 날도 있다
	var rain_calm := false
	var rain_storm := false
	var sun_windy := false
	for dd in range(2, 400):
		var sd := SeaDay.of(dd)
		_eq(sd.weather in ["sunny", "cloudy", "rain"], true, "하늘은 셋 중 하나 %d" % dd) if dd < 30 else null
		rain_calm = rain_calm or (sd.weather == "rain" and sd.wind <= 3)
		rain_storm = rain_storm or (sd.weather == "rain" and sd.wind >= SeaDay.STORM_AT)
		sun_windy = sun_windy or (sd.weather == "sunny" and sd.windy)
	_eq(rain_calm and rain_storm and sun_windy, true, "비와 바람이 따로 정해짐")
	_eq(Spots.sky_art("rain", true), "rain", "비 오고 바람 센 날은 비 그림")
	_eq(SeaDay.map_tint({"weather": "sunny"}), Color.WHITE, "맑은 날 지도는 그대로")
	_eq(SeaDay.map_tint({"weather": "rain"}).v < SeaDay.map_tint({"weather": "cloudy"}).v, true, "비 오는 날 지도가 더 어둡다")
	_eq(RainLayer.slant(15.0) > RainLayer.slant(2.0), true, "바람 셀수록 비가 비스듬")
	_eq(Spots.sky_art("sunny", true), "windy", "맑고 바람 센 날은 바람 그림")
	var wctx := {"weather": "rain", "month": 6, "spot": "breakwater"}
	var nw_calm := FishDB.weight_of("nongeo", wctx)
	wctx["windy"] = true
	_eq(FishDB.weight_of("nongeo", wctx) > nw_calm, true, "비 오는 날도 바람 세면 농어 바람 습성이 붙음")
	_eq(SeaDay.of(9).wind, SeaDay.of(9).wind, "같은 날은 같은 바람")
	# 오늘의 바다 카드: 날씨, 물때, 잘 무는 고기, 주문, 통발
	var sday := SeaDay.of(8)
	var cd := SeaCard.data(sday, "breakwater", 0.5, {}, [], false)
	_eq(cd.chips.size() >= 2 and (cd.fish as Array).size() == 3, true, "카드에 날씨, 물때, 고기 셋")
	_eq((cd.notes as Array).is_empty(), true, "주문과 통발이 없으면 줄 없음")
	var cd2 := SeaCard.data(sday, "breakwater", 0.5, {"fish": "bolak", "min_cm": 20}, [{"id": "ureok", "size": 30.0}], true)
	_eq(cd2.notes.size(), 2, "주문과 통발 줄")
	_eq(str(cd2.notes[1][1]).contains("우럭"), true, "통발 고기 이름")
	# 첫 볼락 튜토리얼 힘겨루기: 다섯 동작을 차례로 모두 겪는다
	var tl := FishingLogic.new()
	tl.rng.seed = 3
	tl.tutor_fight = true
	tl.state = FishingLogic.State.BITE
	tl.bite_depth = 0.5
	tl._timer = 1.0
	tl.press()
	_eq(tl.fish_id, "bolak", "첫 고기는 볼락")
	_eq(tl.tutor_script.size(), FishingLogic.TUTOR_SCRIPT.size() - 1, "튜토리얼 차례가 정해짐")
	var saw := {}
	var warned := {}
	for i in 60 * 90:
		var soon := tl.move_incoming()
		if not soon.is_empty():
			warned[soon] = true
		tl.update(1.0 / 60.0, _smart(tl))
		if tl.move != "":
			saw[tl.move] = true
		if tl.state != FishingLogic.State.REELING:
			break
	_eq(saw.size(), 5, "다섯 동작을 모두 겪음 %s" % [saw.keys()])
	_eq(warned.size(), 5, "동작마다 예고를 봄")
	_eq(tl.state, FishingLogic.State.CAUGHT, "끝내 잡힘")


## 12-03 영업 개편: 세라는 조리대 뒤 제자리, 접시는 픽업대 앞까지 걸어가 들고 감, 계산은 치울 때
func _test_serving_flow() -> void:
	_eq(DiningLogic.SERA_PASS.y > 536.0 / DiningLogic.H, true, "픽업대 앞 세라 발은 카운터 윗면 뒤에 가린다")
	_eq(DiningLogic._path_to_pass(DiningLogic.HALL_HOME).back(), DiningLogic.PASS_PICK, "홀 자리에서 픽업대 앞까지")
	_eq(DiningLogic.SERA_PASS.distance_to(DiningLogic.PASS_SPOTS[2]) < 0.06, true, "세라는 픽업대 바로 뒤에 내놓는다")
	_eq(DiningLogic.COOK_SPOT.x > DiningLogic.SERA_PASS.x + 0.2, true, "화구는 픽업대에서 떨어진 오른쪽 벽 (세라가 걸어 옮김)")
	# 세라가 접시를 들고 픽업대로 옮긴다: 담기 → 걷기 → 내놓기 → 화구로 돌아옴
	var k := DiningLogic.new()
	k.guests = [{"name": "x", "seat": 1, "fish": "bolak", "size": 15.0, "entry": {}, "price": 6000, "state": DiningLogic.GuestState.SEATED, "wait": 0.0, "eat": 0.0, "cooked": false, "quality": "", "ordered": true}]
	k._to_pass({"guest": 0, "t": 6.0, "total": 5.0, "burner": 0}, "perfect")
	_eq([k.sera_dish, k.pass_dishes, k.sera_free()], [0, [], false], "담으면 세라 손에 (아직 픽업대엔 없음)")
	var placed_at := Vector2.ZERO
	for i in 60:
		k.update(0.05)
		if not k.pass_dishes.is_empty() and placed_at == Vector2.ZERO:
			placed_at = k.sera_pos
	_eq([k.pass_dishes, placed_at.distance_to(DiningLogic.SERA_PASS) < 0.01], [[0], true], "픽업대 뒤에 닿아야 내놓음")
	_eq([k.sera_dish, k.sera_pos.distance_to(DiningLogic.COOK_SPOT) < 0.01, k.sera_free()], [-1, true, true], "화구로 돌아옴 (픽업대 자리가 남았으니 다시 담을 수 있다)")
	k.pass_dishes = []
	_eq(k.sera_free(), true, "빈손으로 화구 옆이면 다음 접시를 담음")
	k.guests.append(k.guests[0].duplicate())
	k._to_pass({"guest": 1, "t": 6.0, "total": 5.0, "burner": 0}, "good")
	k._leave_angry(1)
	for i in 60:
		k.update(0.05)
	_eq([k.pass_dishes, k.sera_dish], [[], -1], "옮기는 새 손님이 화나서 가면 접시는 내놓지 않음")
	# 세라가 들고 오는 접시를 미리 누르면 주인공이 픽업대 앞에서 기다렸다 받는다
	var m := DiningLogic.new()
	m.place_staff()
	m.guests = [{"name": "x", "seat": 1, "fish": "bolak", "size": 15.0, "entry": {}, "price": 6000, "state": DiningLogic.GuestState.SEATED, "wait": 0.0, "eat": 0.0, "cooked": false, "quality": "", "ordered": true, "patience": 999.0}]
	_eq(m.take_coming(), "none", "들고 오는 접시가 없으면 못 맡음")
	m._to_pass({"guest": 0, "t": 6.0, "total": 5.0, "burner": 0}, "perfect")
	_eq([m.take_coming(), m.idle()], ["ok", false], "들고 오는 접시를 맡음")
	_eq(m.take_coming(), "none", "같은 접시는 두 번 못 맡음")
	var held := false
	for i in 200:
		m.update(0.05)
		if m.holding == 0 and not held:
			held = true
			_eq(m.player.distance_to(DiningLogic.PASS_PICK) < 0.01, true, "픽업대 앞에서 받음")
		if not m.served.is_empty():
			break
	_eq([held, m.served.size()], [true, 1], "받아서 갖다줌")
	var g0 := {"name": "x", "seat": 1, "fish": "bolak", "size": 15.0, "entry": {}, "price": 6000, "state": DiningLogic.GuestState.SEATED, "wait": 0.0, "eat": 0.0, "cooked": true, "quality": "perfect", "ordered": true}
	var d := DiningLogic.new()
	d.place_staff()
	d.guests = [g0.duplicate()]
	d.pass_dishes = [0]
	_eq(d.take(0), true, "접시 한 번 누르면 그 손님 몫으로 줄 섬")
	d.update(0.05)
	_eq([d.holding, d.pass_dishes, d._dish_reserved(0)], [-1, [0], true], "처음엔 픽업대로 걸어가는 중 (접시는 아직 픽업대)")
	var took := false
	var picked_at := Vector2.ZERO
	for i in 200:
		d.update(0.05)
		if not took and d.holding == 0:
			took = true
			picked_at = d.player
		if d.guests[0].state == DiningLogic.GuestState.EATING:
			break
	_eq(took, true, "픽업대 앞에서 접시를 듦")
	_eq(picked_at.distance_to(DiningLogic.PASS_PICK) < 0.02, true, "접시를 드는 자리는 픽업대 앞")
	_eq(d.guests[0].state, DiningLogic.GuestState.EATING, "손님에게 냄")
	var sold := d.sales
	_eq(sold > 0, true, "매출은 낼 때 센다")
	for i in int(DiningLogic.EAT_TIME / 0.05) + 5:
		d.update(0.05)
	_eq([d.dirty.has(1), d.bills.get(1, 0)], [true, sold], "다 먹고 간 자리에 빈 그릇과 낸 돈")
	_eq(d.clear_seat(1), true, "눌러서 계산하고 치우러 감")
	var bill := -1
	for i in 200:
		d.update(0.05)
		for e in d.events:
			if e.type == "cleared":
				bill = int(e.bill)
		d.events.clear()
		if bill >= 0:
			break
	_eq([bill, d.bills.has(1), d.sales], [sold, false, sold], "치우면 돈을 걷는다 (매출은 두 번 세지 않음)")
	# 가는 사이 손님이 화나서 가면 빈손으로 돌아온다
	var q := DiningLogic.new()
	q.place_staff()
	q.guests = [g0.duplicate()]
	q.pass_dishes = [0]
	q.take(0)
	q.update(0.05)
	q._leave_angry(0)
	for i in 200:
		q.update(0.05)
	_eq([q.holding, q.task, q.player.distance_to(DiningLogic.HALL_HOME) < 0.01], [-1, {}, true], "손님이 가면 접시 없이 홀 자리로")


## 식당 등급 (12-07): 평판으로 여섯 단계, 메뉴 가짓수, 연구 요리, 특별 손님, 등급 이야기
func _test_shop_grade() -> void:
	_eq(ShopGrade.GRADES.size() >= 5, true, "등급은 다섯 단계 넘게")
	_eq(ShopGrade.of(0), 1, "처음은 1등급")
	_eq(ShopGrade.of(25), 2, "평판 25면 2등급")
	_eq(ShopGrade.of(9999), ShopGrade.GRADES.size(), "끝 등급")
	var last_cap := 0
	var last_rep := -1
	for i in ShopGrade.GRADES.size():
		_eq(ShopGrade.menu_cap(i + 1) > last_cap, true, "등급이 오를수록 메뉴가 늘어남 (%d)" % (i + 1))
		_eq(int(ShopGrade.GRADES[i].rep) > last_rep, true, "등급 평판은 커지는 순서")
		last_cap = ShopGrade.menu_cap(i + 1)
		last_rep = int(ShopGrade.GRADES[i].rep)
	_eq(ShopGrade.next_rep(1), 25, "다음 등급 평판")
	_eq(ShopGrade.next_rep(ShopGrade.GRADES.size()), -1, "끝 등급엔 다음 없음")
	# 연구 요리는 등급마다 열린다. 모든 요리에 등급이 있다
	for id in Menu.RECIPES:
		if not Menu.recipe(id).get("basic", false):
			_eq(ShopGrade.RECIPE_GRADE.has(id), true, "%s 연구 등급" % id)
	_eq(ShopGrade.recipe_open(1, "haemultang"), false, "해물탕은 처음엔 못 연구")
	_eq(ShopGrade.recipe_open(6, "haemultang"), true, "끝 등급엔 해물탕 연구")
	# 외지 특별 손님은 3등급부터 등급마다 한 사람
	var grades := Vip.OUTSIDERS.map(func(o): return ShopGrade.of(int(o.rep)))
	_eq(grades, [3, 4, 5, 6], "특별 손님은 3, 4, 5, 6등급에")
	for o in Vip.OUTSIDERS:
		_eq(int(o.rep), int(ShopGrade.info(ShopGrade.of(int(o.rep))).rep), "%s 평판은 등급 경계와 같음" % o.name)
	_eq(ShopGrade.perks(3).any(func(t): return t.contains("특별 손님")), true, "3등급 안내에 특별 손님")
	# 등급 올리기: 표시를 켜고 이야기가 가게에서 한 번
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(SaveGame.fields(gs).has("shop_grade"), true, "등급은 저장됨")
	_eq(ShopGrade.update(gs), 0, "평판이 그대로면 안 오름")
	gs.reputation = 30
	_eq(ShopGrade.update(gs), 2, "평판 30이면 2등급으로")
	_eq(gs.shop_grade, 2, "등급 기억")
	_eq(ShopGrade.update(gs), 0, "같은 등급은 다시 안 알림")
	_eq(Story.pending("shop", gs.day, 10 * 60, gs.flags).get("id", ""), "grade_2", "가게에 가면 등급 이야기")
	gs.reputation = 10
	_eq(ShopGrade.update(gs), 0, "평판이 내려도 등급은 그대로")
	_eq(gs.shop_grade, 2, "등급 유지")
	# 여러 단계를 한꺼번에 넘으면 마지막 이야기만
	gs.reputation = 130
	_eq(ShopGrade.update(gs), 5, "한꺼번에 5등급")
	_eq(gs.flags.get("ev_grade_3", false) and gs.flags.get("ev_grade_4", false), true, "건너뛴 등급 이야기는 본 것으로")
	gs.flags["ev_grade_2"] = true
	_eq(Story.pending("shop", gs.day, 10 * 60, gs.flags).get("id", ""), "grade_5", "마지막 등급 이야기만 남음")
	for ev in ShopGrade.EVENTS:
		for ln in ev.lines:
			_eq(ln.text.contains("—") or ln.text.contains("ㅡ"), false, "%s 대사에 줄표 없음" % ev.id)
	# 연구는 등급이 닿아야
	gs.shop_grade = 1
	gs.flags["sera_joined"] = true
	gs.produce["gochu"] = 2
	gs.inventory = [{"id": "ureok", "size": 25.0, "day": gs.day}]
	_eq(Menu.can_research(gs, "maeuntang"), false, "1등급엔 매운탕 연구 못 함")
	gs.shop_grade = 4
	_eq(Menu.can_research(gs, "maeuntang"), true, "4등급엔 매운탕 연구")
	gs.free()
	# 메뉴 가짓수 상한: 구이 말고 cap가지. 넘으면 값이 덜 오르는 요리가 구이로
	var fl := {"recipe_fish_fry": true, "menu_jorim": true, "menu_pajjim": true}
	var plan := {"dishes": {"bolak": "fry", "mangsang": "jorim", "noraemi": "pajjim", "ureok": "grill"}}
	var ids := ["bolak", "mangsang", "noraemi", "ureok"]
	_eq(ServicePlan.menu_kinds(plan, ids, fl).size(), 3, "구이 빼고 세 가지")
	_eq(ServicePlan.fits_cap(plan, ids, fl, "ureok", "fry", 3), true, "이미 있는 요리는 더 골라도 됨")
	_eq(ServicePlan.fits_cap(plan, ids, fl, "ureok", "hoe", 3), false, "새 요리는 꽉 차면 안 됨")
	_eq(ServicePlan.fits_cap(plan, ids, fl, "ureok", "grill", 1), true, "구이는 언제나")
	_eq(ServicePlan.fits_cap(plan, ids, fl, "bolak", "hoe", 3), true, "제 요리를 바꾸는 건 됨")
	var inv := [{"id": "bolak", "size": 18.0, "day": 1}, {"id": "mangsang", "size": 20.0, "day": 1}, {"id": "noraemi", "size": 22.0, "day": 1}, {"id": "ureok", "size": 25.0, "day": 1}]
	var changed := ServicePlan.enforce_cap(plan, inv, fl, 2, 1)
	_eq(changed.size(), 1, "하나만 구이로")
	_eq(ServicePlan.menu_kinds(plan, ids, fl).size(), 2, "상한에 맞춤")
	_eq(ServicePlan.enforce_cap(plan, inv, fl, 2, 1).is_empty(), true, "맞으면 그대로")


## 읍내 걸어가기 (12-07): 가게 거리 서쪽 끝 표지판에서 장터까지
func _test_walk_town() -> void:
	_eq(Locations.LIST.has("town_road"), true, "읍내 가는 길 장소")
	_eq(Locations.is_unlocked("town_road", {}), false, "첫 손님 전엔 잠김")
	_eq(Locations.travel_minutes("shop", "town_road") <= 15, true, "가게에서 표지판까지 가까움")
	_eq(Bus.WALK > Bus.RIDE, true, "걸으면 버스보다 오래")
	_eq(Bus.can_walk_to_town(8 * 60), true, "아침엔 걸어서 감")
	_eq(Bus.can_walk_to_town(16 * 60), false, "늦으면 장이 파해서 못 감")
	_eq(Bus.can_walk_home(18 * 60), true, "저녁에도 걸어서 돌아옴")
	_eq(Bus.can_walk_home(22 * 60), false, "너무 늦으면 못 걸어옴")


## 이야기 요약 카드와 서랍 줄 (12-08 다시 짬: 다 모음 초록, 코앞 마감 빨강, 줄을 누르면 그 장소로)
func _test_quest_view() -> void:
	_eq(Quests.is_full("3/3"), true, "다 모음")
	_eq(Quests.is_full("4/3"), true, "넘쳐도 다 모음")
	_eq(Quests.is_full("1/4"), false, "아직")
	_eq(Quests.is_full("0/0"), false, "빈 진행은 다 모음 아님")
	_eq(Quests.is_full("D-3"), false, "마감은 진행 아님")
	_eq(Quests.is_urgent("D-1"), true, "내일 마감은 급함")
	_eq(Quests.is_urgent("오늘까지"), true, "오늘까지는 급함")
	_eq(Quests.is_urgent("D-3"), false, "사흘 남으면 급하지 않음")
	var gs = load("res://scripts/autoload/game_state.gd").new()
	gs.flags["first_guest_done"] = true
	gs.flags["met_sundeok"] = true
	gs.day = 12
	gs.time_minutes = 9 * 60
	var rows := Quests.summary(gs, "breakwater")
	_eq(rows.is_empty(), false, "요약 줄이 있음")
	if not rows.is_empty():
		_eq(rows[0].has("target") and rows[0].has("ready"), true, "줄에 갈 곳과 다 모음 표시")
	var b := DayBrief.build(gs)
	for sec in b.sections:
		if sec.name in ["메인 이야기", "마을 사람 이야기", "오늘 부탁"]:
			for r in sec.rows:
				_eq(r.has("goal") and r.has("sub") and r.has("kind"), true, "%s 줄은 할 일, 누가, 갈래가 따로" % sec.name)
				_eq(str(r.sub).contains("\""), false, "%s 작은 줄에 따옴표 대사 없음" % sec.name)
		if sec.name == "이번 주 도전":
			_eq(str(sec.get("note", "")).is_empty(), false, "도전 마감과 상금은 머리 아래 한 번")
			for r in sec.rows:
				_eq(str(r.why).is_empty(), true, "도전 줄마다 되풀이하지 않음")
	gs.free()


## 생선 상태 활어·선어·숙성, 수조는 활어만, 특별 손님은 상태 이상을 바란다, 리마인드 (12-08)
func _test_freshness() -> void:
	var today := 10
	var caught := {"id": "bolak", "size": 20.0, "day": 10}
	var old := {"id": "bolak", "size": 20.0, "day": 9}
	var aged := {"id": "bolak", "size": 20.0, "day": 10, "chilled": true}
	var live := {"id": "bolak", "size": 20.0, "day": 3, "alive": true}
	_eq(Freshness.of(caught, today), Freshness.LIVE, "오늘 잡은 고기는 활어")
	_eq(Freshness.of(old, today), Freshness.FRESH, "밤을 넘기면 선어")
	_eq(Freshness.of(aged, today), Freshness.AGED, "냉장고로 하루 더 버틴 고기는 숙성")
	_eq(Freshness.of(live, today), Freshness.LIVE, "수조 고기는 며칠이 지나도 활어")
	_eq(Freshness.at_least(old, today, Freshness.FRESH) and not Freshness.at_least(aged, today, Freshness.FRESH), true, "선어 이상: 선어는 되고 숙성은 안 됨")
	_eq(Freshness.can_tank(caught, today) and not Freshness.can_tank(old, today), true, "수조엔 활어만")
	# 회처럼 날로 내는 요리는 활어여야
	_eq(Menu.fits("hoe", {"id": "ureok", "size": 30.0, "day": 9}, today), false, "선어 우럭은 회로 못 냄")
	_eq(Menu.fits("hoe", {"id": "ureok", "size": 30.0, "day": 3, "alive": true}, today), true, "수조 우럭은 회로 냄")
	# 특별 손님 바람: 활어로 / 선어 이상
	_eq(SpecialGuest.trait_ok("live", live, today) and not SpecialGuest.trait_ok("live", old, today), true, "활어로: 수조 고기는 맞고 선어는 아님")
	_eq(SpecialGuest.trait_ok("fresh", old, today) and not SpecialGuest.trait_ok("fresh", aged, today), true, "선어 이상: 선어는 맞고 숙성은 아님")
	for k in SpecialGuest.TRAITS:
		_eq(Vip.TRAIT_NAME.has(k) and Vip.TRAIT_WORD.has(k), true, "바람 이름 %s" % k)
		for tn in Vip.WISH:
			_eq(Vip.WISH[tn][1].has(k), true, "%s 말투 바람 %s" % [tn, k])
		for tn in SpecialGuest.TONE_HINTS:
			_eq(SpecialGuest.TONE_HINTS[tn].has(k), true, "%s 말투 힌트 %s" % [tn, k])
	# 리마인드: 예고를 들은 뒤 방문 전날과 당일 아침에 한 번씩
	var g = load("res://scripts/autoload/game_state.gd").new()
	g.day = 20
	g.tank_level = 1
	g.flags["vip_plan"] = {"day": 22, "name": "최순덕", "fish": "bolak", "style": "grill", "trait": "live", "told": true}
	_eq(Vip.remind_lines(g).is_empty(), true, "이틀 전에는 리마인드 없음")
	g.day = 21
	var rl := Vip.remind_lines(g)
	_eq(rl.size(), 3, "전날 리마인드 세 줄")
	_eq(str(rl[0].text).contains("내일 저녁"), true, "전날은 내일 저녁이라고")
	_eq(str(rl[2].text).contains("수조"), true, "활어를 바라면 수조에 살려 두라고")
	_eq(Vip.ready_fish(g).is_empty(), true, "아직 준비된 고기 없음")
	g.inventory = [{"id": "bolak", "size": 20.0, "day": 21}]
	_eq(Vip.ready_fish(g).is_empty(), true, "오늘 잡은 볼락은 내일이면 선어라 활어 바람엔 안 맞음")
	g.tank = [{"id": "bolak", "size": 19.0, "day": 21, "alive": true}]
	_eq(Vip.ready_fish(g).get("alive", false), true, "수조 볼락이면 준비됨")
	_eq(Vip.ready_text(g).contains("수조에 딱 맞는"), true, "준비됨 한 줄")
	Vip.mark_reminded(g)
	_eq(Vip.remind_lines(g).is_empty(), true, "하루 한 번만")
	g.day = 22
	rl = Vip.remind_lines(g)
	_eq(rl.size() == 3 and str(rl[0].text).contains("오늘 저녁"), true, "당일 아침 리마인드")
	for l in rl:
		_eq(str(l.text).contains("—") or str(l.text).contains("ㅡ"), false, "리마인드에 줄표 없음")
	g.day = 23
	_eq(Vip.remind_lines(g).is_empty(), true, "지난 방문은 리마인드 없음")
	# 선어 이상을 바라면 아이스박스 선어도 준비됨
	g.day = 21
	g.flags["vip_remind"] = -1
	g.flags["vip_plan"]["trait"] = "fresh"
	g.tank = []
	g.inventory = [{"id": "bolak", "size": 20.0, "day": 21}]
	_eq(Vip.ready_fish(g).is_empty(), false, "선어 이상이면 오늘 잡은 볼락으로 준비됨")
	g.inventory = [{"id": "bolak", "size": 20.0, "day": 20}]
	_eq(Vip.ready_fish(g).is_empty(), true, "오늘 밤 상할 고기는 준비로 안 침")
	g.free()


func _test_pets() -> void:
	var gs = load("res://scripts/autoload/game_state.gd").new()
	_eq(PetDB.ORDER.size(), 4, "펫은 네 마리")
	_eq(PetDB.ORDER.map(func(id): return PetDB.info(id).role), ["낚시", "손님", "텃밭", "식당"], "펫마다 맡은 일")
	_eq(gs.pet_name, "멸치", "고양이 기본 이름")
	_eq(SaveGame.fields(gs).has("pets") and SaveGame.fields(gs).has("pet_day"), true, "펫 정은 저장됨")
	# 처음엔 아무도 없고 효과도 없다
	_eq(PetDB.owned(gs.flags), [], "처음엔 펫 없음")
	_eq(PetDB.level(gs, "cat"), 0, "못 만난 펫은 0단계")
	_eq(PetDB.pet(gs, "cat").is_empty(), false, "못 만난 펫은 못 쓰다듬음")
	_eq(PetDB.extra_guests(gs) + PetDB.harvest_bonus(gs), 0, "펫 없으면 효과 없음")
	# 이야기마다 펫 하나. 장소가 있고 대사 규칙(줄표 없음)을 지킨다
	for ev in PetDB.EVENTS:
		_eq(Locations.LIST.has(ev.place), true, "%s 장소 있음" % ev.id)
		_eq(ev.set.size() == 1 and PetDB.info(str(ev.set[0]).trim_prefix("pet_")).size() > 0, true, "%s 펫 하나를 데려옴" % ev.id)
		for l in ev.lines + ev.get("after_lines", []):
			_eq(l.text.contains("—") or l.text.contains("ㅡ"), false, "%s 줄표 없음" % ev.id)
	_eq(Story.all().any(func(e): return e.id == "pet_cat"), true, "펫 이야기는 Story에 들어감")
	# 고양이: 해솔이 숙제 뒤 가게 앞에서. 숙제 전엔 안 나온다
	_eq(Story.pending("shop", 7, 10 * 60, {}).get("id", ""), "", "숙제 전엔 고양이 없음")
	_eq(Story.pending("shop", 7, 10 * 60, {"haesol_hw_done": true}).get("id", ""), "pet_cat", "숙제 뒤 가게 앞 고양이")
	_eq(Story.pending("shop", 5, 10 * 60, {"haesol_hw_done": true}).get("id", ""), "", "고양이는 6일째부터")
	gs.pet_name = "참치"
	Story.finish(PetDB.EVENTS[0], gs)
	_eq(PetDB.has_pet(gs.flags, "cat"), true, "고양이를 데려옴")
	_eq(PetDB.name_of(gs, "cat"), "참치", "고양이 이름은 지은 이름")
	_eq(PetDB.level(gs, "cat"), 1, "데려오면 1단계")
	_eq(gs.notes_today.back().text.contains("참치"), true, "일지에 지은 이름")
	# 쓰다듬기: 하루 한 번, 정이 쌓이면 단계가 오른다
	gs.day = 10
	_eq(PetDB.pet(gs, "cat"), "", "쓰다듬기")
	_eq(PetDB.pet(gs, "cat").is_empty(), false, "하루 한 번만")
	_eq(PetDB.bond(gs, "cat"), 1, "정 하나")
	_eq(PetDB.bond_to_next(gs, "cat"), 4, "2단계까지 넷")
	for d in range(11, 15):
		gs.day = d
		PetDB.pet(gs, "cat")
	_eq(PetDB.level(gs, "cat"), 2, "정 다섯이면 2단계")
	gs.pets["cat"] = 99
	_eq(PetDB.level(gs, "cat"), 3, "끝 단계는 3")
	_eq(PetDB.bond_to_next(gs, "cat"), 0, "끝 단계면 남은 정 없음")
	# 낚시: 고양이가 있으면 입질이 빨라진다
	var fl := FishingLogic.new()
	fl.bite_mult = 1.0
	PetDB.apply_fishing(fl, gs)
	_eq(is_equal_approx(fl.bite_mult, 1.2), true, "고양이 3단계 입질 20% 빠름")
	# 영업: 수달은 굽는 시간을 줄이고 갈매기는 손님을 부른다
	var dl := DiningLogic.new()
	dl.cook_mult = 1.0
	PetDB.apply_service(dl, gs)
	_eq(dl.cook_mult, 1.0, "수달 없으면 굽는 시간 그대로")
	gs.flags["pet_otter"] = true
	PetDB.apply_service(dl, gs)
	_eq(is_equal_approx(dl.cook_mult, 0.94), true, "수달 1단계 굽는 시간 6% 줄어듦")
	gs.flags["pet_gull"] = true
	_eq(PetDB.extra_guests(gs), 1, "갈매기 1단계 손님 한 명 더")
	# 텃밭: 백구가 있으면 거둘 때 더 나온다
	gs.flags["pet_dog"] = true
	gs.garden[0] = {"crop": "daepa", "day": 1, "water": [1, 2]}
	gs.day = 20
	var before := int(gs.produce.get("daepa", 0))
	var need := CropDB.amount(gs.garden[0])
	_eq(gs.harvest_crop(0), "daepa", "대파 거둠")
	_eq(int(gs.produce.get("daepa", 0)) - before, need + 1, "백구 덕분에 하나 더")
	_eq(gs.validate_pet_name("고양이고양이고"), "6자까지 쓸 수 있어요.", "펫 이름은 6자까지")
	gs.free()
