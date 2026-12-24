class_name DiningLogic
extends RefCounted
## 저녁 영업 (2026-11-16 다시 짬. 사용자: "한 사람은 주방에서 계속 요리하고 다른 한 사람은 서빙만").
## 장면 없이 규칙만 담아 헤드리스로 시험한다. 화면은 scenes/restaurant/dining_floor.gd.
##
## 사람은 둘 자리: 주방(화구 앞에서 굽는다)과 홀(완성 접시를 들고 테이블 사이 빈 바닥으로 날라 준다).
##   2026-11-16 사용자: "주인공은 낚시, 서빙을 담당하고 다른 등장인물이 요리 전담". 요리사는 순덕 할머니 손녀 최세라 (둘째 날부터, Story sera_arrives).
##   세라는 노릇할 때 담아 조리대 끝 내놓는 자리에 놓는다. 주인공은 접시를 눌러(take) 손님에게 갖다준다.
##   내놓는 자리가 꽉 차면 세라가 접시를 못 내려서 화구 위 생선이 탈 수 있다 (빨리 날라야 하는 까닭).
##   알바(StaffDB)는 역할마다 정해진 일을 알아서 한다 (walkers, apply_staff). 12-01 사용자: 주인공은 요리하지 않는다.
## 사람은 조이스틱 없이 정해진 길(LANE)로만 걷는다: 홀 자리 → 길 → 손님 곁 서빙 자리 → 돌아옴.
##
## 손님: 아래 문으로 들어와 가운데 길로 걸어 자리에 앉는다. 아이스박스에서 생선 한 마리를 고른다.
## 생선이 떨어지면 "재료 소진"으로 문을 닫는다 (2026-11-16). 남은 손님은 오지 않고 평판도 깎이지 않는다.
##
## 2026-12-01 재미 개편 (docs/식당_영업_재미_개편_2026-12-01.md). 재 보니 기다림의 70%가 손댈 수 없는 굽는 시간이었고
## 영업의 44%가 할 일 없는 시간이었다. 그래서 주인공의 손과 판단이 결과를 정하게 바꿨다.
##   주문 받기: 앉은 손님은 "주문" 말풍선을 띄운다. 주인공이 가서 받아야(order_at) 세라가 굽는다. 받는 순서가 곧 굽는 순서다.
##     같이 온 무리는 한 번에 받는다. 주문을 받으면 손님 마음이 조금 풀린다(ORDER_RELIEF).
##   이어 하기: 눌러 둔 일이 남았으면 홀 자리로 돌아오지 않고 다음 손님에게 바로 간다 (서빙은 픽업대를 거친다).
##   몰림: 손님이 세 번(WAVES) 몰려온다. 사이에는 숨 돌릴 틈. 빈 시간이 줄어서 빨리감기는 없앴다.
##   기다림 고리는 앉은 때부터 받을 때까지 하나로 줄어든다.

enum GuestState { SEATED, EATING, LEFT, WALKING } # WALKING: 문에서 자리까지 걷는 중 (도착하면 주문 말풍선)

const OPEN_SECONDS := 120.0 # 문 닫는 시각 (초). 손님을 다 받으면 그 전에 끝난다
const LAST_ARRIVAL := 0.72 # 영업 시간의 이 비율까지만 손님이 들어온다
const GUESTS_MIN := 8
const GUESTS_MAX := 11
const GROUP_MAX := 3 # 손님은 1~3명씩 무리로 들어온다
## 몰림: [시작 초, 손님 비율]. 문 열자마자 조금, 일곱 시 대목에 가장 많이, 여덟 시에 버스와 막차 손님 (버스 손님은 마지막 몰림에)
const WAVES := [[2.0, 0.3], [28.0, 0.42], [56.0, 0.28]]
const WAVE_GAP := [1.5, 3.5] # 한 몰림 안에서 무리와 무리 사이 (초)
const ORDER_RELIEF := 5.0 # 주문을 받으면 기다림이 이만큼 줄어든다 (초)
## 빈 그릇이 남은 테이블(같은 자리 묶음)에 앉으면 기분이 상한 채로 시작한다 (기다림 초). 손님이 걸어오는 동안 치우면 괜찮다
const DIRTY_WAIT := 6.0
const STAFF_IDLE_WAIT := 2.5 # 주인공이 한가하면 주문 알바는 이만큼 더 기다렸다 나선다
const STAFF_RELIEF := 1.8 # 주문 알바가 받으면 ORDER_RELIEF의 이 배만큼 풀린다
const COOK_TIME := 5.0 # 한 접시 굽는 시간 (초). 큰 고기는 조금 더. 12-01 8초에서 줄임 (주방이 아니라 주인공 손이 결과를 정하게)
const COOK_PER_CM := 0.15
const GOLD := 2.2 # 다 익은 뒤 이 시간 안에 담으면 노릇노릇 (값 더)
const BURN := 6.0 # 다 익은 뒤 이 시간이 지나면 탄다 (값 깎임, 하트 없음)
const STOVES := 2 # 화구 하나에 불 두 개
const PASS_MAX := 3 # 내놓는 자리에 놓을 수 있는 접시 수
const PATIENCE := 32.0 # 앉아서 요리를 받을 때까지 참는 시간 (초). 12-01부터 주문 기다림까지 한 고리로 센다
const QUICK := 0.5 # 참는 시간의 이 비율 안에 받으면 하트
const LATE := 0.8 # 참는 시간의 이 비율을 넘겨 받으면 팁이 없다
const EAT_TIME := 6.0
const WALK_SPEED := 0.42 # 주인공, 서빙 알바 걷는 속도 (그림 비율/초)
const GUEST_SPEED := 0.4
## 2026-12-24 개편 (손이 빠르면 늘 별 셋, 등급이 올라도 손님 수가 그대로, 주문을 받고 나면 기다리는 손님에게 해 줄 일이 없었다)
const TRAY_MAX := 2 # 쟁반 하나에 두 접시까지. 다 된 접시를 이어 누르면 한 번에 들고 나간다
const WATER_RELIEF := 6.0 # 기다리는 손님에게 물 한 잔: 기다림이 이만큼 줄어든다 (초). 한 무리에 한 번
const WATER_FROM := 0.3 # 참는 시간의 이 비율을 넘게 기다린 손님부터 물을 반긴다
## 요리 갈래마다 걸리는 시간 (COOK_TIME의 배). 회는 금방, 국물은 오래. 무엇을 먼저 만들지 고르게 한다
const STYLE_TIME := {"raw": 0.6, "fry": 0.9, "grill": 1.0, "braise": 1.2, "soup": 1.3}
## 식당 등급마다 더 오는 동네 손님 (ShopGrade 1~6)
const GRADE_GUESTS := [0, 1, 2, 3, 4, 5]
const CALM_SKIP := 1.0 # 홀에 아무도 없고 치울 것도 없이 이만큼 지나면 다음 손님을 당겨 부른다 (초)
const HELPER_AUTO := [0.3, 1.3] # 주방 알바는 다 익고 이 사이에 담는다 (거의 노릇노릇)

## 2026-11-18 식당 4안 (회사 PC 그림 세션 확정, Shop4): 빈 바탕 shop4/bg_night (982x1602)에 가구를 낱장으로 얹는다.
## 배치는 3안 그대로: 위 오른쪽 ㄱ자 카운터 앞 바 4석, 왼쪽 창가 바 2석, 가운데 테이블 둘 (4인씩), 오른쪽 아래 칸막이 2인석. 모두 16석.
## 좌표는 바탕 px를 W, H로 나눈 비율. 자리 좌표는 엉덩이 바닥 (그림 세션 4안_합친확인그림.py에서 스툴 크기로 계산한 값).
## 옆모습은 엉덩이 뒤쪽 끝 x, 나머지는 가운데 x
const W := 982.0
const H := 1602.0

## 손님 자리 (엉덩이 바닥). 0~3 카운터 앞 바, 4·5 창가, 6·7 위 테이블 위쪽 줄, 8·9 아래쪽 줄,
## 10·11 아래 테이블 위쪽 줄, 12·13 아래쪽 줄, 14·15 칸막이
const SEATS := [
	Vector2(478 / W, 645.5 / H), Vector2(593 / W, 645.5 / H), Vector2(708 / W, 645.5 / H), Vector2(823 / W, 645.5 / H),
	Vector2(224.5 / W, 618.8 / H), Vector2(224.5 / W, 918.8 / H),
	Vector2(307 / W, 802.6 / H), Vector2(394 / W, 802.6 / H), Vector2(311 / W, 942.6 / H), Vector2(396 / W, 942.6 / H),
	Vector2(307 / W, 1054.6 / H), Vector2(394 / W, 1054.6 / H), Vector2(311 / W, 1194.6 / H), Vector2(396 / W, 1194.6 / H),
	Vector2(645.5 / W, 1165.9 / H), Vector2(860.5 / W, 1165.9 / H),
]
## 같이 앉을 수 있는 자리 묶음 (카운터 바, 창가 둘, 위 테이블, 아래 테이블, 칸막이). 무리는 되도록 한 묶음에 앉는다
const CLUSTERS := [[0, 1, 2, 3], [4], [5], [6, 7, 8, 9], [10, 11, 12, 13], [14, 15]]
## 앉은 그림: back 등을 보임, front 얼굴을 보임 (테이블 너머), side 옆모습 (오른쪽을 봄. SEAT_FLIP이면 왼쪽)
const SEAT_VIEW := ["back", "back", "back", "back", "side", "side", "front", "front", "back", "back",
	"front", "front", "back", "back", "side", "side"]
const SEAT_FLIP := [false, false, false, false, true, true, false, false, false, false,
	false, false, false, false, false, true]
## 서빙 자리 (주인공이 서서 내는 곳, 발끝)
const SPOTS := [
	Vector2(478 / W, 748 / H), Vector2(593 / W, 748 / H), Vector2(708 / W, 748 / H), Vector2(823 / W, 748 / H),
	Vector2(252 / W, 708 / H), Vector2(252 / W, 1005 / H),
	Vector2(307 / W, 745 / H), Vector2(394 / W, 745 / H), Vector2(470 / W, 990 / H), Vector2(470 / W, 990 / H),
	Vector2(470 / W, 1060 / H), Vector2(470 / W, 1060 / H), Vector2(470 / W, 1210 / H), Vector2(470 / W, 1210 / H),
	Vector2(612 / W, 1190 / H), Vector2(760 / W, 1238 / H),
]
## 다 먹고 간 빈 그릇 자리 (카운터, 창가 바, 테이블 위)
const PLATE_SPOTS := [
	Vector2(478 / W, 585 / H), Vector2(593 / W, 585 / H), Vector2(708 / W, 585 / H), Vector2(823 / W, 585 / H),
	Vector2(122 / W, 640 / H), Vector2(122 / W, 940 / H),
	Vector2(307 / W, 835 / H), Vector2(394 / W, 835 / H), Vector2(311 / W, 880 / H), Vector2(396 / W, 880 / H),
	Vector2(307 / W, 1087 / H), Vector2(394 / W, 1087 / H), Vector2(311 / W, 1132 / H), Vector2(396 / W, 1132 / H),
	Vector2(732 / W, 1095 / H), Vector2(778 / W, 1095 / H),
]

## 걷는 길: 바닥의 빈 곳을 잇는 한 줄
##   0 창가 아래 - 1 창가 위, 홀 자리 앞 (HOME_LANE) - 2 픽업대 아래 - 3 가운데 통로 위 - 4 가운데 - 5 문 앞 (ENTRY_LANE)
const LANE := [Vector2(240 / W, 1005 / H), Vector2(240 / W, 740 / H), Vector2(390 / W, 740 / H),
	Vector2(545 / W, 740 / H), Vector2(545 / W, 1000 / H), Vector2(545 / W, 1200 / H)]
const HOME_LANE := 1
const ENTRY_LANE := 5
## 자리마다 서빙 자리로 들어가는 길 점 (LANE 번호)
const SEAT_ACCESS := [[2, 3], [3], [3], [3], [1], [0],
	[1, 2], [2], [4], [4], [4], [4], [5], [5], [5], [5]]

## 주방 (12-04 개편): 요리사 세라는 오른쪽 벽 화구 둘 왼쪽에 서서 화구를 보고(옆모습) 요리한다.
## 다 되면 접시를 들고 카운터 꺾이는 모서리 픽업대(pickup_pass) 뒤까지 걸어가 내놓고 화구로 돌아온다.
## 나르는 사람은 픽업대 바로 앞 홀 바닥(PASS_PICK)에서 든다
## (12-03~04 사용자: 정면으로 서서 엉뚱한 데서 요리하는 것 같다. 손님이 앉는 바에서는 요리하면 안 된다. 세라가 픽업대로 옮기는 걸로)
const COOK_SPOT := Vector2(752 / W, 528 / H) # 요리사 발끝 (화구 왼쪽)
const BURNERS := [Vector2(838 / W, 398 / H), Vector2(838 / W, 474 / H)] # 화구 위 냄비 자리
const SERA_PASS := Vector2(400 / W, 540 / H) # 세라가 접시를 내놓을 때 서는 자리 (픽업대 뒤 주방 바닥. 발은 카운터에 가린다)
const SERA_SPEED := 0.7 # 세라 걷는 속도 (그림 비율/초)
## 완성 접시 내놓는 자리 (카운터 꺾이는 모서리 픽업대 위)
const PASS_SPOTS := [Vector2(328 / W, 575 / H), Vector2(366 / W, 575 / H), Vector2(404 / W, 575 / H)]
const KITCHEN_EXIT := Vector2(330 / W, 390 / H) # 카운터 세로 팔 위 직원 통로
## 접시를 드는 자리: 픽업대 바로 앞 홀 바닥 (LANE 2번 옆). 나르는 사람은 여기까지 걸어와 접시를 든다
const PASS_PICK := Vector2(366 / W, 740 / H)
const PASS_LANE := 2
const HALL_HOME := Vector2(238 / W, 512 / H) # 홀 담당(주인공)이 접시를 기다리는 자리. 왼쪽 위 빈 구석, 카운터 옆 (11-24 사용자: 손님 바로 옆이라 부담스럽다)
const START := HALL_HOME

## 손님 입구 (아래 가운데 문)
const ENTRANCE := Vector2(491 / W, 1240 / H)

var time := 0.0
var inventory: Array = []
var schedule: Array = [] # [{t, name, group, wave}]
var guests: Array = [] # {name, seat, group, ordered, fish, size, price, state, wait, eat, cooked, quality, pos, path, dir}
var _group_cluster := {} # 무리 번호 → 앉은 자리 묶음 (CLUSTERS 번호)
var wave := -1 # 지금 몇 번째 몰림인지 (손님이 들어오기 시작하면 0)
var queue: Array = [] # 화구가 비길 기다리는 주문 (guest index)
var cooking: Array = [] # 화구 위 {guest, t, total, burner}
var pass_dishes: Array = [] # 완성 접시 (guest index)
var pass_since := {} # 완성 접시가 픽업대에 놓인 시각 (guest index → 초)
## 세라: 화구 옆(COOK_SPOT)에서 요리하고, 다 되면 접시를 들고 픽업대 뒤(SERA_PASS)까지 걸어가 내놓는다
const SERA_PLATE := 0.4 # 접시에 담는 시간 (이동 전)
var sera_pos := COOK_SPOT
var sera_path: Array = []
var sera_dish := -1 # 세라가 든 접시 (guest index)
var sera_wait := 0.0
var sera_dir := Vector2.RIGHT
var seat_bonus: Array = []

## 주인공: 홀 담당. 주문 받기, 나르기, 치우기
var player := START
var player_path: Array = [] # 걷는 길 (지나갈 점)
var player_dir := Vector2.DOWN
var holding := -1 # 주인공이 든 접시 (guest index)

var served: Array = [] # {guest, fish, size, price, heart, side, quality}
var missed := 0 # 예전 저장과 맞추려고 남김 (재료 소진 뒤로는 없다)
var sold_out := false
var turned_away := 0
var angry := 0
var sales := 0 # 음식값 + 팁
var tips := 0 # 그중 팁
var burnt := 0
var perfect := 0
var pantry := {} # 채소 (GameState.produce). 요리 재료로 쓴다
var reserve := {} # 남겨 둘 채소 (Pantry.reserve_for)
## 하트 잇기: 하트를 이어 받을 때마다 팁이 늘어난다 (ServicePlan.COMBO_TIP). 하트 없는 접시나 화난 손님이 나오면 끊긴다
var combo := 0
var best_combo := 0
## 비싼 회를 시킬 손님이 몇 명 남았나 (DayFlow.raw_guests)
var raw_left := 0
## 주방 장비 (KitchenDB.apply)
var cook_mult := 1.0
var plate_bonus := 1.0
var auto_clean := 0.0
var _rng := RandomNumberGenerator.new()
## 생선튀김 (2026-11-18). 복자 할머니 비법(recipe_fish_fry)을 배우면 손님 일부가 구이 대신 튀김을 시킨다.
## 튀김은 값을 더 받는다. 굽는 규칙(화구, 노릇노릇, 탐)은 구이와 같다
const FRY_SHARE := 0.35
const FRY_PRICE := 1.25
const FRY_ART := "saengseon-twigim"
var fry := false
var _fry_rng := RandomNumberGenerator.new()
## 새 메뉴 (Menu, 11-19): 메뉴판에 오른 요리 id들. 손님이 고르면 그 재료를 seafood와 pantry(채소)에서 쓴다
var menu: Array = []
var seafood := {}
var today := 0
## 영업 개편 (ServicePlan, 11-19): setup 전에 넣는다. plan이 비면 예전 규칙(손님이 메뉴를 고른다)
var plan := {}
var flags := {}
var patience_mult := 1.0
var regular_names: Array = []
var angry_list: Array = [] # 화나서 간 손님 {"guest", "kind", "reason"}
var events: Array = [] # 화면 연출용 한 번짜리 알림 {type, ...}
var goals: Array = [] # 오늘 목표 셋 (ServiceGoals.pick)
var more_guests := 0 # 등급 덕에 더 오는 동네 손님 (setup 전에 넣는다. guests_of_grade)
var _calm := 0.0


## 그 등급에 더 오는 동네 손님 수
static func guests_of_grade(grade: int) -> int:
	return int(GRADE_GUESTS[clampi(grade, 1, GRADE_GUESTS.size()) - 1])


## 오늘 손님 명단. 날짜로 정해져서 같은 날은 늘 같다.
## visitors: 저녁 버스로 오는 외지 손님 수 (Bus.visitors). 마지막 무리로 늦게 온다
func setup(day: int, inv: Array, names: Array, visitors := 0) -> void:
	inventory = inv
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("영업-%d" % day)
	_rng.seed = hash("자리-%d" % day)
	_fry_rng.seed = hash("튀김-%d" % day)
	raw_left = DayFlow.raw_guests(day)
	var locals := maxi(1, rng.randi_range(GUESTS_MIN, GUESTS_MAX)) + more_guests
	schedule.clear()
	_group_cluster.clear()
	wave = -1
	var last := OPEN_SECONDS * LAST_ARRIVAL
	# 동네 손님을 무리로 나누고 몰림마다 비율대로 나눠 담는다. 버스 손님은 마지막 몰림에 한 무리씩
	var groups: Array = [] # [크기, 몰림, 버스인가]
	var left := locals
	while left > 0:
		var g := mini(left, rng.randi_range(1, GROUP_MAX))
		groups.append([g, 0, false])
		left -= g
	var acc := 0.0
	var share_end := 0.0
	var w := 0
	for gr in groups:
		share_end = 0.0
		for k in w + 1:
			share_end += float(WAVES[k][1])
		# 이 무리가 들어가면 이번 몰림 몫을 넘는가 (반 넘게 넘으면 다음 몰림으로)
		if (acc + float(gr[0]) * 0.5) / float(locals) > share_end and w < WAVES.size() - 1:
			w += 1
		gr[1] = w
		acc += float(gr[0])
	var bus := maxi(0, visitors)
	while bus > 0:
		var g := mini(bus, rng.randi_range(1, GROUP_MAX))
		groups.append([g, WAVES.size() - 1, true])
		bus -= g
	var t_wave := []
	for k in WAVES.size():
		t_wave.append(float(WAVES[k][0]))
	var gid := 0
	var visitor_i := 0
	for gr in groups:
		var k: int = gr[1]
		var t0: float = t_wave[k]
		t_wave[k] = t0 + rng.randf_range(WAVE_GAP[0], WAVE_GAP[1])
		for m in int(gr[0]):
			var name: String = names[rng.randi() % names.size()] if not names.is_empty() else "손님"
			if gr[2]:
				name = Bus.VISITOR_NAMES[(locals + visitor_i) % Bus.VISITOR_NAMES.size()]
				visitor_i += 1
			schedule.append({"t": clampf(t0 + m * rng.randf_range(0.5, 1.0), 1.0, last), "name": name, "group": gid, "wave": k})
		gid += 1
	schedule.sort_custom(func(a, b): return a.t < b.t)
	ServicePlan.assign_kinds(schedule, regular_names, day)
	player = HALL_HOME
	goals = ServiceGoals.pick(day, schedule)


## 알바가 정해진 뒤 자리 다시 잡기
func place_staff() -> void:
	player = HALL_HOME
	for w in walkers:
		w.pos = w.home
		w.path = []


func is_over() -> bool:
	return (time >= OPEN_SECONDS or schedule.is_empty()) and _active_count() == 0


func time_left() -> float:
	return maxf(0.0, OPEN_SECONDS - time)


func update(dt: float) -> void:
	time += dt
	_wave_check()
	_arrive()
	_walk_guests(dt)
	_cook(dt)
	_wait(dt)
	_walk_player(dt)
	_walkers_step(dt)
	_skip_calm(dt)


## 홀이 텅 비고 치울 것도 없으면 다음 몰림을 당긴다 (멍하니 기다리는 시간을 없앤다)
func _skip_calm(dt: float) -> void:
	var busy: bool = schedule.is_empty() or not dirty.is_empty() or _task_count() > 0 or _active_count() > 0 or not player_path.is_empty()
	if busy or float(schedule[0].t) - time < 2.5:
		_calm = 0.0
		return
	_calm += dt
	if _calm < CALM_SKIP:
		return
	_calm = 0.0
	var pull := float(schedule[0].t) - time - 1.5
	for s in schedule:
		s.t = float(s.t) - pull


# ─── 한가함 재기 ────────────────────────────────────
# 빨리감기(11-24)는 12-01에 없앴다. 빈 시간은 몰림과 주문 받기로 줄였다. idle은 그 빈 시간을 재는 시험에 쓴다


## 주인공이 할 일이 없어 기다리기만 하는가. 접시가 나왔거나, 주문을 기다리는 손님이 있거나, 치울 자리가 있거나,
## 주인공이 일하러 다니면 아니다. 더 올 손님이 없으면 빈 그릇은 치우지 않아도 된다
func idle() -> bool:
	if is_over() or selected >= 0 or holding >= 0 or not pass_dishes.is_empty() or sera_dish >= 0:
		return false # 세라가 들고 오는 접시도 미리 누를 수 있다 (take_coming)
	if not task.is_empty() or not tasks.is_empty() or not player_path.is_empty():
		return false
	if not dirty.is_empty() and not schedule.is_empty():
		return false
	for g in guests:
		if g.state == GuestState.SEATED and not g.get("ordered", true):
			return false
	for gi in guests.size():
		if wants_water(gi):
			return false
	return true


# ─── 주방 ───────────────────────────────────────────

static func cook_time(size_cm: float, dish := "grill") -> float:
	return (COOK_TIME + maxf(0.0, size_cm - 15.0) * COOK_PER_CM) * float(STYLE_TIME.get(SpecialGuest.style_of(dish), 1.0))


## 화구 위 접시의 익은 정도: 0~1 굽는 중, 1부터 다 익음. 노릇노릇 구간은 1 ~ 1 + GOLD/total
static func doneness(c: Dictionary) -> float:
	return float(c.t) / maxf(float(c.total), 0.01)


## 지금 담으면 어떤 접시가 되나: "" (아직), perfect, good
static func quality_at(c: Dictionary) -> String:
	var over := float(c.t) - float(c.total)
	if over < 0.0:
		return ""
	if c.get("raw", false):
		return "perfect" if over <= GOLD else "good" # 회는 타지 않는다. 늦으면 덜 싱싱할 뿐
	if over >= BURN:
		return "burnt" # 픽업대가 꽉 차서 화구 위에 오래 있던 것 (12-01: 자리가 나는 순간 "good"으로 나가던 것을 고침)
	return "perfect" if over <= GOLD else "good"


func _cook(dt: float) -> void:
	while cooking.size() < STOVES and not queue.is_empty():
		var gi: int = queue.pop_front()
		var used := cooking.map(func(c): return c.burner)
		var b := 0 if not used.has(0) else 1
		cooking.append({"guest": gi, "t": 0.0, "total": cook_time(guests[gi].size, guests[gi].get("dish", "grill")) * cook_mult, "burner": b,
			"raw": SpecialGuest.style_of(guests[gi].get("dish", "grill")) == "raw",
			"auto": _rng.randf_range(HELPER_AUTO[0], HELPER_AUTO[1])})
		events.append({"type": "cook", "guest": gi, "burner": b})
	for c in cooking:
		var was := float(c.t)
		c.t = float(c.t) + dt
		if was < c.total and c.t >= c.total:
			events.append({"type": "ready", "guest": c.guest, "burner": c.burner})
	# 세라는 노릇할 때 담는다. 내놓는 자리가 꽉 차면 기다린다 (그러다 탈 수 있다. 빨리 날라야 하는 까닭)
	for c in cooking.duplicate():
		if float(c.t) - float(c.total) >= float(c.auto) and sera_free():
			_to_pass(c, quality_at(c))
	# 너무 오래 두면 탄다: 타면 저절로 내린다 (자리가 없으면 화구 위에서 기다린다)
	for c in cooking.duplicate():
		if float(c.t) - float(c.total) >= BURN and sera_free():
			_to_pass(c, quality_at(c))
	_sera_step(dt)


func _on_burner(burner: int) -> Dictionary:
	for c in cooking:
		if int(c.burner) == burner:
			return c
	return {}


func _to_pass(c: Dictionary, q: String) -> void:
	cooking.erase(c)
	var gi: int = c.guest
	guests[gi].cooked = true
	guests[gi].quality = q
	if q == "burnt":
		burnt += 1
	elif q == "perfect":
		perfect += 1
	sera_dish = gi
	sera_wait = SERA_PLATE
	sera_path = [SERA_PASS]
	events.append({"type": "plated", "guest": gi, "quality": q, "burner": c.burner})


## 세라가 화구 옆에서 손이 비었고 픽업대에 자리가 있다 (그래야 다음 접시를 담는다. 멀리 가 있으면 화구 위에서 더 익는다)
func sera_free() -> bool:
	return sera_dish < 0 and sera_path.is_empty() and sera_pos.distance_to(COOK_SPOT) < 0.002 and pass_dishes.size() < PASS_MAX


func _sera_step(dt: float) -> void:
	if sera_wait > 0.0:
		sera_wait -= dt
		return
	if sera_path.is_empty():
		return
	var r := _step(sera_pos, sera_path, SERA_SPEED * dt)
	sera_pos = r[0]
	if r[1] != Vector2.ZERO:
		sera_dir = r[1]
	if not sera_path.is_empty() or sera_dish < 0:
		return
	# 픽업대 뒤에 닿았다: 내놓고 화구로 돌아간다. 그새 손님이 화나서 갔으면 접시는 버린다
	var gi := sera_dish
	sera_dish = -1
	sera_path = [COOK_SPOT]
	if guests[gi].state == GuestState.SEATED:
		pass_dishes.append(gi)
		pass_since[gi] = time
		events.append({"type": "passed", "guest": gi})


# ─── 홀 ─────────────────────────────────────────────
# 주인공(홀 담당)의 일: 주문 받기(order_at), 완성 접시를 골라(select) 그 요리를 시킨 손님에게(deliver_to),
# 다 먹고 간 자리 치우기(clear_seat). 누른 일은 줄을 서고(MAX_TASKS) 하나씩 한다.
# 손이 비어 있고 다음 일이 서빙이 아니면 홀 자리로 돌아오지 않고 바로 다음 손님에게 간다 (이어 하기).
# 같은 생선을 시킨 손님이면 누구에게 줘도 된다 (두 손님의 주문을 맞바꾼다). 다른 요리를 시킨 손님은 안 받는다.
# 주문 받기는 주인공만 한다 (서빙 알바 여울은 나르기와 치우기만). 누구 주문을 먼저 받을지가 이 판의 고민거리다.

const MAX_TASKS := 3
const HELPER_HOME := Vector2(140 / W, 496 / H) # 서빙 알바가 기다리는 자리 (주인공 왼쪽)

var selected := -1 # 고른 접시 (주문한 guest index). 아직 내놓는 자리에 있다
var tray: Array = [] # 쟁반에 더 얹은 접시 (guest index). holding을 내고 나면 이어서 낸다
var tasks: Array = [] # 줄 선 일 [{type: "serve", dish} / {type: "order", guest} / {type: "water", guest} / {type: "clear", seat}]
var task := {} # 지금 하는 일
var dirty := {} # 다 먹고 간 자리 {seat: 생긴 시각}. 치우기 전엔 손님이 못 앉는다
var carrying_dirty := false # 치운 그릇을 들고 돌아가는 중
## 계산 (12-03): 다 먹고 간 자리에는 빈 그릇과 함께 낸 돈(음식값+팁)이 놓인다. 치울 때 걷는다.
## 매출(sales)은 접시를 낼 때 이미 셌다. 이것은 화면에 "걷는 손맛"을 주는 표시다 {seat: 원}
var bills := {}


## 내놓는 자리 i번 접시를 고른다 (다시 누르면 내려놓는다)
func select(pass_index: int) -> bool:
	if pass_index < 0 or pass_index >= pass_dishes.size():
		return false
	var gi: int = pass_dishes[pass_index]
	if _dish_reserved(gi):
		return false
	selected = -1 if selected == gi else gi
	events.append({"type": "select", "guest": selected})
	return true


## 고른 접시를 그 손님에게 낸다. "ok", "wrong"(다른 요리를 시킴), "full"(할 일이 꽉 참), "none"(고른 접시 없음)
func deliver_to(gi: int) -> String:
	if selected < 0:
		return "none"
	if gi < 0 or gi >= guests.size() or guests[gi].state != GuestState.SEATED or _dish_reserved(gi) \
			or not same_order(gi, selected) or not _waiting_dish(gi):
		events.append({"type": "wrong", "guest": gi})
		return "wrong"
	if _task_count() >= MAX_TASKS:
		return "full"
	if gi != selected:
		_swap(selected, gi)
	tasks.append({"type": "serve", "dish": gi})
	selected = -1
	events.append({"type": "queued", "guest": gi})
	return "ok"


## 앉아서 주문을 기다리는 손님인가
func wants_order(gi: int) -> bool:
	return gi >= 0 and gi < guests.size() and guests[gi].state == GuestState.SEATED and not guests[gi].get("ordered", true)


## 그 손님(무리) 주문을 받으러 가는 일이 벌써 줄에 있나
func order_reserved(gi: int) -> bool:
	var grp: int = guests[gi].get("group", -gi - 1)
	for t in tasks + [task]:
		if t.get("type", "") == "order" and not t.get("back", false) and int(guests[t.guest].get("group", -int(t.guest) - 1)) == grp:
			return true
	return false


## 그 손님 주문을 받으러 간다. 같이 온 무리는 한 번에 받는다.
## "ok", "none"(주문을 기다리지 않음), "going"(벌써 받으러 가는 중), "full"(할 일이 꽉 참)
func order_at(gi: int) -> String:
	if not wants_order(gi):
		return "none"
	if order_reserved(gi):
		return "going"
	if _task_count() >= MAX_TASKS:
		return "full"
	tasks.append({"type": "order", "guest": gi})
	events.append({"type": "queued_order", "guest": gi})
	return "ok"


## 주문을 받는다: 그 손님과 같이 온 무리 중 앉아서 기다리는 사람 모두. 받은 순서대로 화구 줄에 선다
func _take_order(gi: int, by := "player") -> void:
	var grp: int = guests[gi].get("group", -gi - 1)
	var who := [gi]
	for k in guests.size():
		if k != gi and int(guests[k].get("group", -k - 1)) == grp:
			who.append(k)
	for k in who:
		if not wants_order(k):
			continue
		var g: Dictionary = guests[k]
		g.ordered = true
		g.order_wait = float(g.wait)
		# 태민(주문 알바)은 말을 잘 붙여서 손님 마음을 더 풀어 준다
		g.wait = maxf(0.0, float(g.wait) - ORDER_RELIEF * (STAFF_RELIEF if by == "order" else 1.0))
		queue.append(k)
		events.append({"type": "ordered", "guest": k, "by": by})


## 주문 받는 일의 대상: 그 손님이 갔으면 같은 무리에서 아직 기다리는 사람. 없으면 -1
func _order_target(gi: int) -> int:
	if wants_order(gi):
		return gi
	var grp: int = guests[gi].get("group", -gi - 1)
	for k in guests.size():
		if int(guests[k].get("group", -k - 1)) == grp and wants_order(k):
			return k
	return -1


## 물 한 잔을 반길 손님인가: 주문하고 한참 기다리는데 접시가 아직 안 나왔고, 물을 받은 적이 없다
func wants_water(gi: int) -> bool:
	if gi < 0 or gi >= guests.size():
		return false
	var g: Dictionary = guests[gi]
	return g.state == GuestState.SEATED and g.get("ordered", true) and not g.get("water", false) and not pass_dishes.has(gi) \
		and sera_dish != gi and not _dish_reserved(gi) and float(g.wait) >= float(g.get("patience", PATIENCE)) * WATER_FROM


## 그 손님(무리)에게 물을 갖다주는 일이 벌써 줄에 있나
func water_reserved(gi: int) -> bool:
	return (tasks + [task]).any(func(t): return t.get("type", "") == "water" and not t.get("back", false) and _same_group(int(t.guest), gi))


func _same_group(a: int, b: int) -> bool:
	return int(guests[a].get("group", -a - 1)) == int(guests[b].get("group", -b - 1))


## 물 한 잔 갖다주러 간다. "ok", "none", "going", "full"
func water_at(gi: int) -> String:
	if not wants_water(gi):
		return "none"
	if water_reserved(gi):
		return "going"
	if _task_count() >= MAX_TASKS:
		return "full"
	tasks.append({"type": "water", "guest": gi})
	events.append({"type": "queued_water", "guest": gi})
	return "ok"


## 같이 온 무리 모두 한 잔씩
func _give_water(gi: int) -> void:
	for k in guests.size():
		var g: Dictionary = guests[k]
		if _same_group(k, gi) and g.state == GuestState.SEATED and g.get("ordered", true) and not g.get("water", false):
			g.water = true
			g.wait = maxf(0.0, float(g.wait) - WATER_RELIEF)
			events.append({"type": "water", "guest": k})


## 화구를 기다리는 주문을 맨 앞으로 (세라가 다음에 만든다). 이미 맨 앞이면 false
func rush(gi: int) -> bool:
	if queue.find(gi) <= 0:
		return false
	queue.erase(gi)
	queue.push_front(gi)
	events.append({"type": "priority", "guest": gi})
	return true


## 지저분한 자리를 치우러 간다
func clear_seat(seat: int) -> bool:
	if not dirty.has(seat) or _seat_reserved(seat) or _task_count() >= MAX_TASKS:
		return false
	tasks.append({"type": "clear", "seat": seat})
	events.append({"type": "queued_clear", "seat": seat})
	return true


## 자동 플레이와 시험용: 그 접시를 골라 주인 손님에게 바로
func take(pass_index: int) -> bool:
	if not select(pass_index) or selected < 0:
		return false
	if deliver_to(selected) == "ok":
		return true
	selected = -1
	return false


## 세라가 들고 오는 접시를 미리 맡는다: 주인공이 픽업대 앞으로 가서 세라가 내놓기를 기다렸다 든다.
## "ok", "full"(할 일이 꽉 참), "none"(들고 오는 접시가 없거나 이미 누가 맡음)
func take_coming() -> String:
	var gi := sera_dish
	if gi < 0 or _dish_reserved(gi) or guests[gi].state != GuestState.SEATED:
		return "none"
	if _task_count() >= MAX_TASKS:
		return "full"
	tasks.append({"type": "serve", "dish": gi})
	events.append({"type": "queued", "guest": gi})
	return "ok"


# ─── 자동 플레이 (시험과 tools/money_balance.gd) ─────────

var _auto_t := 0.0


var _auto_seen := {} # 처음 본 시각 (반응이 늦는 사람 흉내)


## 사람처럼 누른다: delay초에 한 번, 무엇이든 나타나고 react초가 지나야 알아챈다.
## smart면 급한 일부터(곧 화날 손님 주문 먼저), 아니면 먼저 앉은 순서대로
func autoplay(dt: float, delay: float, smart: bool, react := 0.0) -> void:
	_auto_t += dt
	if _auto_t < delay or _task_count() >= MAX_TASKS:
		return
	_auto_t = 0.0
	var noticed := func(key: String) -> bool:
		if not _auto_seen.has(key):
			_auto_seen[key] = time
		return time - float(_auto_seen[key]) >= react
	for i in pass_dishes.size():
		var gd: int = pass_dishes[i]
		if noticed.call("dish%d" % gd) and not _dish_reserved(gd) and guests[gd].state == GuestState.SEATED and take(i):
			return
	if sera_dish >= 0 and noticed.call("dish%d" % sera_dish) and take_coming() == "ok":
		return
	var best := -1
	var best_v := INF
	for gi in guests.size():
		if not wants_order(gi) or order_reserved(gi) or not noticed.call("order%d" % gi):
			continue
		var v := float(gi)
		if smart:
			v = float(guests[gi].patience) - float(guests[gi].wait)
		if v < best_v:
			best_v = v
			best = gi
	if best >= 0 and order_at(best) == "ok":
		return
	if smart:
		for gi in guests.size():
			if wants_water(gi) and noticed.call("water%d" % gi) and water_at(gi) == "ok":
				return
	if not schedule.is_empty():
		for seat in dirty:
			if noticed.call("dirty%d-%d" % [seat, guests.size()]) and not _seat_reserved(seat) and clear_seat(seat):
				return


## 그 손님의 주문이 아직 안 나갔는가 (줄, 화구, 내놓는 자리 어딘가에 있다)
func _waiting_dish(gi: int) -> bool:
	return queue.has(gi) or pass_dishes.has(gi) or sera_dish == gi or cooking.any(func(c): return c.guest == gi)


func _task_count() -> int:
	return tasks.size() + (0 if task.is_empty() else 1) + tray.size()


func _dish_reserved(gi: int) -> bool:
	if holding == gi or tray.has(gi) or walkers.any(func(w): return w.dish == gi or (w.task.get("type", "") == "serve" and int(w.task.dish) == gi)):
		return true
	if task.get("type", "") == "serve" and int(task.dish) == gi and not task.get("back", false):
		return true
	return tasks.any(func(t): return t.type == "serve" and t.dish == gi)


## 픽업대 앞까지 가는 길. from_seat가 있으면 그 손님 곁에서 바로
static func _path_to_pass(from: Vector2, from_seat := -1) -> Array:
	if from_seat >= 0:
		return _route(SPOTS[from_seat], SEAT_ACCESS[from_seat], PASS_PICK, [PASS_LANE])
	return _route(from, _home_access(from), PASS_PICK, [PASS_LANE])


## 픽업대 앞에서 그 손님 곁까지
static func _path_pass_to_guest(seat: int) -> Array:
	return _route(PASS_PICK, [PASS_LANE], SPOTS[seat], SEAT_ACCESS[seat])


## 픽업대 앞에서 다른 자리로
static func _path_from_pass(to: Vector2) -> Array:
	return _route(PASS_PICK, [PASS_LANE], to, _home_access(to))


func _seat_reserved(seat: int) -> bool:
	for t in tasks + [task] + walkers.map(func(w): return w.task):
		if t.get("type", "") == "clear" and not t.get("back", false) and t.seat == seat:
			return true
	return false


## 같은 생선을 시킨 두 손님의 주문을 맞바꾼다 (줄, 화구, 내놓는 자리, 익은 정도)
func _swap(a: int, b: int) -> void:
	var f := func(x): return b if x == a else (a if x == b else x)
	queue = queue.map(f)
	pass_dishes = pass_dishes.map(f)
	var since := {}
	for k in pass_since:
		since[f.call(k)] = pass_since[k]
	pass_since = since
	for c in cooking:
		c.guest = f.call(c.guest)
	for k in ["cooked", "quality"]:
		var t = guests[a].get(k)
		guests[a][k] = guests[b].get(k)
		guests[b][k] = t


## 서빙 자리: 그 손님 곁 빈 바닥
static func serve_spot(seat: int) -> Vector2:
	return SPOTS[seat]


## LANE i번에서 j번까지 지나는 점들 (둘 다 넣는다)
static func _lane(i: int, j: int) -> Array:
	var out := []
	var step := 1 if j >= i else -1
	var k := i
	while true:
		out.append(LANE[k])
		if k == j:
			break
		k += step
	return out


## from(들어가는 길 점 from_access 중 하나로 LANE에 올라탐)에서 to까지 가장 짧은 길. to는 넣고 from은 넣지 않는다
static func _route(from: Vector2, from_access: Array, to: Vector2, to_access: Array) -> Array:
	var best := []
	var best_len := INF
	for i in from_access:
		for j in to_access:
			var pts := _lane(i, j)
			var length := from.distance_to(pts[0]) + to.distance_to(pts[pts.size() - 1])
			for k in range(1, pts.size()):
				length += pts[k - 1].distance_to(pts[k])
			if length < best_len:
				best_len = length
				best = pts
	return best + [to]


## 홀 자리, 알바 자리, 주방에서 LANE에 올라타는 점
static func _home_access(from: Vector2) -> Array:
	if from.distance_to(ENTRANCE) < 0.02:
		return [ENTRY_LANE]
	var best := HOME_LANE
	for i in LANE.size():
		if from.distance_to(LANE[i]) < from.distance_to(LANE[best]) - 0.001:
			best = i
	return [best]


## from에서 그 자리 서빙 자리까지 가는 길 (주방 안이면 주방 출구로 먼저 나온다)
static func _path_to_guest(from: Vector2, seat: int) -> Array:
	var path := []
	if from.distance_to(COOK_SPOT) < 0.01:
		path.append(KITCHEN_EXIT)
		from = KITCHEN_EXIT
	return path + _route(from, _home_access(from), SPOTS[seat], SEAT_ACCESS[seat])


## 그 자리 서빙 자리에서 홀 자리(또는 주방)로 돌아가는 길
static func _path_home(seat: int, home: Vector2) -> Array:
	var to := KITCHEN_EXIT if home.distance_to(COOK_SPOT) < 0.01 else home
	var path := _route(SPOTS[seat], SEAT_ACCESS[seat], to, _home_access(to))
	if to != home:
		path.append(home)
	return path


## 그 일의 자리 (접시를 낼 손님 자리, 주문 받을 손님 자리, 또는 치울 자리)
func _task_seat(t: Dictionary) -> int:
	match t.type:
		"clear":
			return int(t.seat)
		"order", "water":
			return int(guests[t.guest].seat)
	return int(guests[t.dish].seat)


## 한 손님 곁에서 다른 손님 곁으로 바로 가는 길 (이어 하기)
static func _path_between(from_seat: int, to_seat: int) -> Array:
	if from_seat == to_seat:
		return [SPOTS[to_seat]]
	return _route(SPOTS[from_seat], SEAT_ACCESS[from_seat], SPOTS[to_seat], SEAT_ACCESS[to_seat])


## 주인공이 돌아갈 자리
func player_home() -> Vector2:
	return HALL_HOME


func _walk_player(dt: float) -> void:
	# 홀 자리에 있고 할 일이 남았으면 다음 일을 시작한다
	if task.is_empty() and player_path.is_empty() and not tasks.is_empty():
		task = tasks.pop_front()
		_start_task(task)
	var r := _step(player, player_path, WALK_SPEED * dt)
	player = r[0]
	if r[1] != Vector2.ZERO:
		player_dir = r[1]
	if not task.is_empty() and player_path.is_empty():
		if task.get("pick", false):
			_pick_up(task)
			return
		if task.get("back", false):
			carrying_dirty = false
			task = {}
		else:
			_finish_task(task)
			var seat := _task_seat(task)
			# 쟁반에 한 접시 더 있으면 그 손님에게 바로
			while not tray.is_empty():
				var more: int = tray.pop_front()
				if guests[more].state != GuestState.SEATED:
					continue
				holding = more
				task = {"type": "serve", "dish": more}
				player_path = _path_between(seat, guests[more].seat)
				events.append({"type": "chain", "seat": guests[more].seat})
				return
			# 이어 하기: 손이 비었으면 바로 다음 일로 (서빙은 그 자리에서 픽업대로 곧장 간다. 접시가 아직이면 홀 자리에서 기다린다)
			while not carrying_dirty and not tasks.is_empty():
				if tasks[0].type == "serve" and not _dish_ready(int(tasks[0].dish)):
					break
				var nx: Dictionary = tasks.pop_front()
				if _start_task(nx, seat):
					task = nx
					events.append({"type": "chain", "seat": _task_seat(nx)})
					return
			player_path = _path_home(seat, player_home())
			task["back"] = true


## 픽업대에 있거나 세라가 들고 오는 중인 접시
func _dish_ready(gi: int) -> bool:
	return pass_dishes.has(gi) or sera_dish == gi


## 주인공 일 시작. 접시가 아직 안 나왔으면 줄 맨 앞으로 돌려 두고 기다린다.
## from_seat: 이어 하기로 그 손님 곁에서 바로 갈 때. 할 일이 없어졌으면(손님이 갔으면) false
func _start_task(t: Dictionary, from_seat := -1) -> bool:
	match t.type:
		"order":
			var gi := _order_target(int(t.guest))
			if gi < 0:
				t["back"] = true
				return false
			t.guest = gi
			player_path = _path_between(from_seat, guests[gi].seat) if from_seat >= 0 else _path_to_guest(player, guests[gi].seat)
		"clear":
			if not dirty.has(t.seat):
				t["back"] = true
				return false
			player_path = _path_between(from_seat, t.seat) if from_seat >= 0 else _path_to_guest(player, t.seat)
		"water":
			var gi: int = t.guest
			if guests[gi].state != GuestState.SEATED:
				t["back"] = true
				return false
			player_path = _path_between(from_seat, guests[gi].seat) if from_seat >= 0 else _path_to_guest(player, guests[gi].seat)
		"serve":
			var gi: int = t.dish
			if guests[gi].state != GuestState.SEATED:
				t["back"] = true
				return false
			if not _dish_ready(gi):
				tasks.push_front(t)
				task = {}
				return false
			# 접시는 픽업대에 둔 채 픽업대 앞까지 걸어가서 든다 (_pick_up)
			t["pick"] = true
			player_path = _path_to_pass(player, from_seat)
			events.append({"type": "go_pass", "guest": gi})
	return true


## 픽업대 앞에 닿았다: 접시를 들고 손님에게. 그사이 손님이 갔으면 홀 자리로
func _pick_up(t: Dictionary) -> void:
	var gi: int = t.dish
	if holding != gi:
		if sera_dish == gi and guests[gi].state == GuestState.SEATED:
			return # 세라가 들고 오는 중: 픽업대 앞에서 기다린다
		if not pass_dishes.has(gi) or guests[gi].state != GuestState.SEATED:
			t.erase("pick")
			t["back"] = true
			player_path = _path_from_pass(player_home())
			return
		pass_dishes.erase(gi)
		holding = gi
		events.append({"type": "take", "guest": gi})
	# 이어 누른 다른 접시도 쟁반에 같이 얹는다. 세라가 들고 오는 중이면 받아서 간다
	for nx in tasks.duplicate():
		if tray.size() >= TRAY_MAX - 1:
			break
		if nx.type != "serve" or guests[nx.dish].state != GuestState.SEATED:
			continue
		if sera_dish == int(nx.dish):
			return
		if pass_dishes.has(nx.dish):
			tasks.erase(nx)
			pass_dishes.erase(nx.dish)
			tray.append(nx.dish)
			events.append({"type": "tray", "guest": nx.dish})
	t.erase("pick")
	player_path = _path_pass_to_guest(guests[gi].seat)


func _finish_task(t: Dictionary) -> void:
	match t.type:
		"order":
			if wants_order(int(t.guest)):
				_take_order(int(t.guest), "player")
		"water":
			_give_water(int(t.guest))
		"serve":
			if holding >= 0 and guests[holding].state == GuestState.SEATED:
				_serve(holding, true)
			holding = -1
		"clear":
			dirty.erase(t.seat)
			carrying_dirty = true
			events.append({"type": "cleared", "seat": t.seat, "helper": false, "bill": int(bills.get(t.seat, 0))})
			bills.erase(t.seat)


# ─── 홀 알바 (StaffDB, 12-01) ───────────────────────────
# 걸어 다니는 알바는 저마다 정해진 일만 알아서 한다. 주인공이 맡은 일은 건드리지 않는다.
#   serve 서빙: 픽업대에 wait초 넘게 놓인 접시를 나른다 (주인공이 놓친 접시)
#   order 주문: 앉고 wait초 넘게 주문을 못 받은 손님 주문을 받는다
#   clean 정리: 손님이 가고 wait초 뒤 빈 그릇을 치운다
# 안내(host)와 주방 보조(kitchen)는 걷지 않고 손님 참을성과 굽는 시간을 바꾼다 (apply_staff)

## 알바가 기다리는 자리 (발끝)
const STAFF_HOMES := {
	"serve": Vector2(140 / W, 496 / H), # 주인공 왼쪽
	"order": Vector2(545 / W, 740 / H), # 가운데 통로 위
	"clean": Vector2(850 / W, 820 / H), # 카운터 아래 오른쪽 빈 바닥 (12-01 화면 확인: 창가 통로는 손님과 겹쳤다)
}

var walkers: Array = [] # [{role, id, wait, home, pos, path, dir, task, dish, dirty, bow}]


## 오늘 나온 알바를 판에 놓는다. crew는 StaffDB.crew {역할: {"id", "level"}}. KitchenDB.apply 뒤에 부른다
func apply_staff(crew: Dictionary) -> void:
	walkers.clear()
	for role in crew:
		var id: String = crew[role].id
		var v := StaffDB.effect(id, int(crew[role].level))
		match role:
			"host":
				patience_mult *= v
			"kitchen":
				cook_mult *= v
			_:
				if role in StaffDB.WALKERS:
					add_walker(role, v, id)


## 걷는 알바 한 명 (시험에서도 쓴다). wait는 그 역할이 일을 시작하기까지 기다리는 초
func add_walker(role: String, wait_s: float, id := "") -> Dictionary:
	var home: Vector2 = STAFF_HOMES.get(role, HELPER_HOME)
	var w := {"role": role, "id": id, "wait": wait_s, "home": home, "pos": home, "path": [], "dir": Vector2.DOWN,
		"task": {}, "dish": -1, "dirty": false}
	walkers.append(w)
	return w


## 그 역할 알바 (없으면 빈 사전)
func walker(role: String) -> Dictionary:
	for w in walkers:
		if w.role == role:
			return w
	return {}


func _walkers_step(dt: float) -> void:
	for w in walkers:
		if w.task.is_empty() and w.path.is_empty():
			_walker_pick(w)
		var r := _step(w.pos, w.path, WALK_SPEED * dt)
		w.pos = r[0]
		if r[1] != Vector2.ZERO:
			w.dir = r[1]
		if w.task.is_empty() or not w.path.is_empty():
			continue
		if w.task.get("pick", false):
			# 픽업대 앞: 접시를 든다. 그사이 주인공이 가져갔거나 손님이 갔으면 돌아간다
			w.task.erase("pick")
			var gd: int = w.task.dish
			if pass_dishes.has(gd) and guests[gd].state == GuestState.SEATED:
				pass_dishes.erase(gd)
				w.dish = gd
				w.path = _path_pass_to_guest(guests[gd].seat)
				events.append({"type": "helper_take", "guest": gd, "role": "serve"})
			else:
				w.task["back"] = true
				w.path = _path_from_pass(w.home)
			continue
		if w.task.get("back", false):
			w.dirty = false
			w.task = {}
			continue
		_walker_finish(w)
		w.path = _path_home(_task_seat(w.task), w.home)
		w.task["back"] = true


## 손이 빈 알바가 할 일을 고른다
func _walker_pick(w: Dictionary) -> void:
	match w.role:
		"serve":
			for gi in pass_dishes:
				if not _dish_reserved(gi) and gi != selected and guests[gi].state == GuestState.SEATED and time - float(pass_since.get(gi, 0.0)) >= float(w.wait):
					w.task = {"type": "serve", "dish": gi, "pick": true}
					w.path = _path_to_pass(w.pos)
					events.append({"type": "helper_go", "guest": gi, "role": "serve"})
					return
		"order":
			# 주인공이 손이 비어 홀 자리에 있으면 조금 더 기다려 준다 (주인공이 받는 게 더 빠르다. 바쁠 때 받쳐 주는 몫)
			var need := float(w.wait) + (STAFF_IDLE_WAIT if _task_count() == 0 and player_path.is_empty() else 0.0)
			var best := -1
			for gi in guests.size():
				if wants_order(gi) and not order_reserved(gi) and float(guests[gi].wait) >= need:
					if best < 0 or float(guests[gi].wait) > float(guests[best].wait):
						best = gi
			if best >= 0:
				w.task = {"type": "order", "guest": best}
				w.path = _path_to_guest(w.pos, guests[best].seat)
				events.append({"type": "staff_go", "role": "order", "guest": best})
		"clean":
			for seat in dirty:
				if not _seat_reserved(seat) and time - float(dirty[seat]) >= float(w.wait):
					w.task = {"type": "clear", "seat": seat}
					w.path = _path_to_guest(w.pos, seat)
					return


func _walker_finish(w: Dictionary) -> void:
	match w.task.type:
		"serve":
			var gi: int = w.dish
			if gi >= 0 and guests[gi].state == GuestState.SEATED:
				_serve(gi, false)
			w.dish = -1
			w.bow = 0.6
		"order":
			var gi := _order_target(int(w.task.guest))
			if gi >= 0:
				_take_order(gi, w.role)
		"clear":
			if dirty.has(w.task.seat):
				dirty.erase(w.task.seat)
				w.dirty = true
				events.append({"type": "cleared", "seat": w.task.seat, "helper": true, "bill": int(bills.get(w.task.seat, 0))})
				bills.erase(w.task.seat)


## 길을 따라 한 걸음. [새 자리, 걷는 방향(멈췄으면 ZERO)]
static func _step(pos: Vector2, path: Array, step: float) -> Array:
	var dir := Vector2.ZERO
	while step > 0.0 and not path.is_empty():
		var to: Vector2 = path[0]
		var d := to - pos
		if d.length() <= step:
			pos = to
			step -= d.length()
			path.pop_front()
		else:
			dir = d.normalized()
			pos += dir * step
			step = 0.0
	return [pos, dir]


func patience_of(seat: int) -> float:
	return PATIENCE + (float(seat_bonus[seat]) if seat < seat_bonus.size() else 0.0)


## 한 접시 값: 구이는 DayFlow.dish_price, 튀김은 그보다 FRY_PRICE배
static func dish_price_of(fish_id: String, size_cm: float, dish: String) -> int:
	var base := DayFlow.dish_price(fish_id, size_cm)
	if Menu.RECIPES.has(dish):
		return Menu.price(dish, base)
	base = mini(base, DayFlow.REGULAR_MAX)
	if dish != "fry":
		return base
	return int(roundf(base * FRY_PRICE / 500.0) * 500.0)


## 두 손님이 같은 요리를 시켰나 (같은 생선, 같은 조리법). 접시를 바꿔 내도 되는지 볼 때 쓴다
func same_order(a: int, b: int) -> bool:
	return guests[a].fish == guests[b].fish and guests[a].get("dish", "grill") == guests[b].get("dish", "grill")


## 요리 그림 id (dish/<id>.png)
static func dish_art_id(fish_id: String, dish: String) -> String:
	if dish == "fry":
		return FRY_ART
	if Menu.RECIPES.has(dish):
		return Menu.art(dish, fish_id)
	return FishDB.get_fish(fish_id).get("grill", "bollak-gui")


func _serve(gi: int, by_player: bool) -> void:
	var g: Dictionary = guests[gi]
	var q: String = g.get("quality", "good")
	var pat := float(g.get("patience", PATIENCE))
	# 하트 기준은 보통 손님 참을성으로 (급한 손님은 일찍 갈 뿐 하트 받기가 더 어렵지는 않다. 12-01)
	var kind_mult := float(ServicePlan.KINDS.get(g.get("kind", "normal"), {}).get("patience", 1.0))
	var quick: bool = g.wait <= pat / maxf(kind_mult, 0.01) * QUICK
	var late: bool = g.wait >= pat * LATE
	var kind: String = g.get("kind", "normal")
	var was_combo := combo
	combo = combo + 1 if ServicePlan.gives_heart(kind, q, quick) else 0
	if combo == 0 and was_combo >= 2:
		events.append({"type": "combo_break", "guest": gi, "was": was_combo})
	best_combo = maxi(best_combo, combo)
	var st := ServicePlan.settle(kind, int(g.price), q, quick, late, combo)
	var paid := int(st.price) + int(st.tip)
	g.state = GuestState.EATING
	g.paid = paid
	sales += paid
	tips += int(st.tip)
	served.append({"guest": g.name, "fish": g.fish, "size": g.size, "price": int(st.price), "tip": int(st.tip), "level": int(st.level), "heart": st.heart, "quality": q,
		"dish": g.get("dish", "grill"), "kind": kind})
	events.append({"type": "served", "guest": gi, "heart": st.heart, "price": int(st.price), "tip": int(st.tip), "combo": combo, "quality": q, "helper": not by_player})


# ─── 손님 ───────────────────────────────────────────

func free_seats() -> Array:
	var used := dirty.duplicate()
	for g in guests:
		if g.state != GuestState.LEFT:
			used[g.seat] = true
	var out := []
	for i in SEATS.size():
		if not used.has(i):
			out.append(i)
	return out


## 이 생선을 비싼 회로 낼 수 있나 (구이 값 끝보다 비싸고, 회가 되는 싱싱한 것)
func _is_raw(e: Dictionary) -> bool:
	return DayFlow.too_pricey(e.id, e.size) and Menu.fits("hoe", e, today if today > 0 else int(e.get("day", 0))) \
		and (plan.is_empty() or ServicePlan.dish_for(plan, e.id, flags) == "hoe")


## 다음 손님에게 낼 생선: 가장 값진 것. 없으면 -1.
## 회 손님을 다 받았으면 싱싱한 비싼 생선은 아껴 둔다 (내일 수조나 시장으로)
func pick_fish() -> int:
	var best := -1
	for i in inventory.size():
		var e: Dictionary = inventory[i]
		if raw_left <= 0 and _is_raw(e):
			continue
		if best < 0 or FishDB.value_of(e.id, e.size) > FishDB.value_of(inventory[best].id, inventory[best].size):
			best = i
	return best


## 그 생선으로 낼 요리. 비싼 회면 회 손님 한 명을 쓴다
func _dish_of(e: Dictionary) -> String:
	if raw_left > 0 and _is_raw(e):
		raw_left -= 1
		return "hoe"
	var dish := ""
	if not plan.is_empty():
		# 메뉴판에 적은 대로. 재료가 떨어졌거나 싱싱하지 않으면 구이로
		dish = ServicePlan.dish_for(plan, e.id, flags)
		if Menu.RECIPES.has(dish):
			if not Menu.fits(dish, e, today) or not Menu.can_make(dish, pantry, seafood, reserve):
				dish = "grill"
	else:
		dish = Menu.pick(menu, e, today, pantry, seafood, _fry_rng)
		if dish.is_empty():
			dish = "fry" if fry and _fry_rng.randf() < FRY_SHARE else "grill"
	if Menu.RECIPES.has(dish):
		Menu.take(dish, pantry, seafood)
	return dish


func _active_count() -> int:
	var n := 0
	for g in guests:
		if g.state != GuestState.LEFT:
			n += 1
	return n


func _arrive() -> void:
	while not schedule.is_empty() and schedule[0].t <= time:
		var s: Dictionary = schedule.pop_front()
		var seats := free_seats()
		if seats.is_empty():
			s.t = time + 2.0
			if s.t < OPEN_SECONDS:
				schedule.push_front(s)
				schedule.sort_custom(func(a, b): return a.t < b.t)
			return
		var fi := pick_fish()
		if fi < 0:
			sold_out = true
			turned_away += 1 + schedule.size()
			schedule.clear()
			events.append({"type": "sold_out", "count": turned_away})
			return
		var e: Dictionary = inventory[fi]
		inventory.remove_at(fi)
		var grp: int = s.get("group", -1)
		var seat := _pick_seat(seats, grp, _group_size(grp))
		var dish := _dish_of(e)
		var kind: String = s.get("kind", "normal")
		var g := {
			"name": s.name, "seat": seat, "group": grp, "ordered": false, "wave": int(s.get("wave", 0)), "fish": e.id, "size": e.size, "entry": e, "dish": dish,
			"price": int(roundf(dish_price_of(e.id, e.size, dish) * plate_bonus / 500.0) * 500.0), "state": GuestState.WALKING,
			"kind": kind, "patience": patience_of(seat) * patience_mult * float(ServicePlan.KINDS[kind].patience),
			"wait": 0.0, "eat": 0.0, "cooked": false, "quality": "",
			"pos": ENTRANCE, "path": entry_path(seat), "dir": Vector2.UP,
		}
		guests.append(g)
		events.append({"type": "arrive", "guest": guests.size() - 1})


## 그 무리가 몇 명인가 (명단과 이미 들어온 손님을 합쳐)
func _group_size(grp: int) -> int:
	if grp < 0:
		return 1
	var n := 0
	for x in schedule:
		if int(x.get("group", -1)) == grp:
			n += 1
	for g in guests:
		if int(g.get("group", -1)) == grp:
			n += 1
	return n + 1 # 지금 들어오는 사람


## 그 자리 묶음(테이블)에 치우지 않은 빈 그릇이 있나
func cluster_dirty(seat: int) -> bool:
	for c in CLUSTERS:
		if c.has(seat):
			return c.any(func(x): return dirty.has(x))
	return false


## 앉을 자리: 무리의 첫 사람은 무리가 다 앉을 수 있는 묶음을 고르고(딱 맞는 작은 묶음부터), 뒷사람은 그 묶음에 앉는다.
## 맞는 묶음이 없으면 아무 빈자리
func _pick_seat(free: Array, grp: int, n: int) -> int:
	if grp >= 0 and _group_cluster.has(grp):
		var mine: Array = CLUSTERS[_group_cluster[grp]].filter(func(x): return free.has(x))
		if not mine.is_empty():
			return mine[_rng.randi() % mine.size()]
	var best := -1
	var best_key := 999
	var ties := []
	for ci in CLUSTERS.size():
		var room: int = CLUSTERS[ci].filter(func(x): return free.has(x)).size()
		if room < n:
			continue
		# 깨끗한 묶음을 먼저, 그다음 딱 맞는 작은 묶음
		var key := room + (100 if CLUSTERS[ci].any(func(x): return dirty.has(x)) else 0)
		if key < best_key:
			best_key = key
			ties = [ci]
		elif key == best_key:
			ties.append(ci)
	if not ties.is_empty():
		best = ties[_rng.randi() % ties.size()]
		if grp >= 0:
			_group_cluster[grp] = best
		var cand: Array = CLUSTERS[best].filter(func(x): return free.has(x))
		return cand[_rng.randi() % cand.size()]
	return free[_rng.randi() % free.size()]


## 새 몰림이 시작되면 알린다 (화면: "손님이 몰려와요")
func _wave_check() -> void:
	if schedule.is_empty():
		return
	var k := int(schedule[0].get("wave", 0))
	if k > wave and float(schedule[0].t) - time <= 1.5:
		wave = k
		var n := schedule.filter(func(x): return int(x.get("wave", 0)) == k).size()
		events.append({"type": "wave", "wave": k, "count": n})


## 문에서 그 자리까지 걷는 길: 문 앞에서 가운데 길을 따라 서빙 자리까지 와서 자리에 앉는다
static func entry_path(seat: int) -> Array:
	return _route(ENTRANCE, [ENTRY_LANE], SPOTS[seat], SEAT_ACCESS[seat]) + [SEATS[seat]]


func _walk_guests(dt: float) -> void:
	for gi in guests.size():
		var g: Dictionary = guests[gi]
		if g.state != GuestState.WALKING:
			continue
		var r := _step(g.pos, g.path, GUEST_SPEED * dt)
		g.pos = r[0]
		if r[1] != Vector2.ZERO:
			g.dir = r[1]
		if g.path.is_empty():
			# 앉으면 "주문" 말풍선을 띄우고 주인공을 기다린다 (주문을 받아야 굽기 시작)
			g.state = GuestState.SEATED
			events.append({"type": "seated", "guest": gi})
			if cluster_dirty(int(g.seat)):
				g.wait = float(g.wait) + DIRTY_WAIT
				g.dirty_table = true
				events.append({"type": "dirty_table", "guest": gi})


func _wait(dt: float) -> void:
	for gi in guests.size():
		var g: Dictionary = guests[gi]
		match g.state:
			GuestState.SEATED:
				g.wait += dt
				if g.wait >= float(g.get("patience", patience_of(g.seat))):
					_leave_angry(gi)
			GuestState.EATING:
				g.eat += dt
				if g.eat >= EAT_TIME:
					g.state = GuestState.LEFT
					if auto_clean <= 0.0 or _rng.randf() >= auto_clean: # 좋은 싱크대면 가끔 저절로 치워진다
						dirty[g.seat] = time # 빈 그릇이 남는다 (생긴 시각). 치워야 다음 손님이 앉는다
					bills[g.seat] = int(bills.get(g.seat, 0)) + int(g.get("paid", 0))
					events.append({"type": "left", "guest": gi})


## 너무 기다려서 간다. 아직 굽지 않은 생선은 아이스박스로 돌아가고, 굽던 것과 구운 접시는 버린다
func _leave_angry(gi: int) -> void:
	var g: Dictionary = guests[gi]
	g.state = GuestState.LEFT
	angry += 1
	if combo >= 2:
		events.append({"type": "combo_break", "guest": gi, "was": combo})
	combo = 0
	# 왜 화났는지: 주문을 안 받았나(order), 접시가 나와 있었는데 안 날랐나(pass), 아직 굽는 중이었나(kitchen)
	var reason := "pass" if pass_dishes.has(gi) or holding == gi or tray.has(gi) or sera_dish == gi else "kitchen"
	if not g.get("ordered", true):
		reason = "order"
	angry_list.append({"guest": g.name, "kind": g.get("kind", "normal"), "reason": reason})
	events.append({"type": "angry", "guest": gi, "reason": reason})
	if queue.has(gi) or not g.get("ordered", true):
		queue.erase(gi)
		inventory.append(g.entry) # 아직 굽지 않은 생선은 아이스박스로
	cooking = cooking.filter(func(c): return c.guest != gi)
	pass_dishes.erase(gi)
	tray.erase(gi)
	if selected == gi:
		selected = -1
	tasks = tasks.filter(func(t): return not (t.type == "serve" and t.dish == gi))
	# 들고 가던 접시는 손님 앞에 닿으면 아무 일 없이 돌아온다
