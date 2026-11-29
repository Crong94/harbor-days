class_name FishingLogic
extends RefCounted
## 찌낚시 규칙만 담당한다. 화면 그리기와 분리해서 헤드리스로 테스트할 수 있다.
##
## 흐름: READY → (누르기) CHARGING → (떼기) CASTING → WAITING → BITE → (누르기) REELING → CAUGHT
## 실패하면 FAILED 상태로 잠깐 머문 뒤 READY로 돌아간다.
##
## 재미 요소
## - 캐스팅 포인트: 바다에 물고기가 모인 자리(point_depth)가 보인다. 거기 맞춰 던지면 NICE CAST, 입질이 빠르고 큰 고기가 잘 나온다
## - 챔질 판정: 찌가 잠기는 한가운데(PERFECT 구간)에 채면 PERFECT. 물고기 체력이 깎인 채로 시작한다
## - 연속 PERFECT: 3번 이상 이어지면 "물 오름" 상태가 되어 희귀 어종이 잘 나온다
## - 줄다리기: 물고기가 다섯 가지 동작(move)을 하고 동작마다 버티는 법이 다르다 (2026-11-25)
##   side 옆으로 달리기: 누른 채 반대로 끈다 / run 곧게 내달리기: 손을 떼서 줄을 내준다
##   dive 바닥으로 처박기: 누른 채 아래로 끌어 대를 세운다 / shake 머리 흔들기: 톡톡 끊어 누른다
##   jump 바늘털이: 끌지 말고 누른 채 버틴다
##   잘 버티면(countering) 물고기 체력(fish_hp)이 크게 깎인다. 체력이 0이 되면 지쳐서(exhausted) 빨리 끌려온다
##   그냥 두면 escape가 차올라 놓친다 (실패 "escaped", "shaken", "jumped")
##   동작 수(moves_left)는 힘과 크기로 정한다. 작은 고기는 0~1번, 큰 고기는 2~3번
##
## 실제 찌낚시 기준 (docs/찌낚시_동작_조사.md)
## - 순간적인 찌 떨림(톡톡)에 채면 헛챔질. 찌가 계속 잠길 때 챈다
## - 기다리는 동안 찌는 조류에 흘러간다. 뒷줄을 잡아 견제하면 흐름이 멈추고 입질이 빨라진다
## - 챔질 뒤에는 곧바로 감기 시작해야 한다. 줄이 느슨하면 바늘이 빠진다

enum State { READY, CHARGING, CASTING, WAITING, BITE, REELING, CAUGHT, FAILED }

const POWER_SPEED := 0.7 # 힘 게이지가 차오르는 속도 (초당). 2026-11-10 0.95에서 낮춤 (NICE 구간이 0.1초뿐이라 너무 어려웠다)
const CAST_TIME := 0.8
const WAIT_MIN := 2.5
const WAIT_MAX := 6.0
const NIBBLE_CHANCE := 0.45 # 대기 중 초당 '톡톡' 확률
const NIBBLE_TIME := 0.3
const BITE_WINDOW := 1.1 # 찌가 잠기기 시작해서 다시 떠오를 때까지
const BITE_WINDOW_FORGIVING := 1.7
const PERFECT_FROM := 0.36 # BITE 진행도(bite_depth) 중 PERFECT 구간
const PERFECT_TO := 0.64
const MEND_SPEEDUP := 0.6 # 견제 중에는 입질까지 남은 시간이 이만큼 더 빨리 줄어든다
const MEND_NIBBLE := 1.6 # 견제 중 톡톡 입질 배율
const DRIFT_SPEED := 0.018 # 견제하지 않으면 찌가 옆으로 흘러가는 속도
const DRIFT_MAX := 0.22
## 견제의 이득과 손해 (2026-11-10): 찌가 흘러가면 포인트에서 벗어나 NICE, GOOD 효과가 줄어든다.
## 견제하면 찌가 멈추지만 너무 오래 잡고 있으면 찌가 발밑 쪽으로 끌려온다. 짧게 끊어 잡는 게 요령
const DRIFT_MISS := 0.5 # 흘러간 정도를 포인트와의 거리로 칠 때 배율
const MEND_SAFE := 1.4 # 이만큼(초) 넘게 계속 잡으면 찌가 끌려온다
const MEND_DRAG := 0.06 # 끌려올 때 1초에 줄어드는 거리
const FORGIVING_WAIT := 3.0
## 어종별 버릇 (FishDB habit)마다 섞이는 동작. 한 동작을 여러 어종이 함께 쓴다: 움직임만 보고 어종을 알 수 없게
const HABIT_MOVES := {
	"tap": {"side": 3.0, "shake": 2.0},
	"side": {"side": 4.0, "shake": 1.0},
	"shake": {"shake": 3.0, "dive": 2.0, "side": 1.0},
	"hole": {"dive": 3.0, "side": 2.0},
	"dive": {"dive": 4.0, "side": 1.0, "run": 1.0},
	"jump": {"jump": 3.0, "run": 2.0, "side": 2.0},
	"long": {"run": 3.0, "side": 2.0, "dive": 2.0},
	"glide": {"dive": 3.0, "shake": 2.0, "side": 1.0},
	"bolt": {"dive": 3.0, "run": 2.0, "side": 2.0},
	"speed": {"run": 3.0, "side": 3.0, "shake": 1.0},
	"nod": {"shake": 3.0, "run": 2.0, "dive": 2.0},
}
const SIDE_KEEP := 0.8 # side: 앞서 간 쪽으로 다시 차고 나갈 확률
const SIDE_REEL := 0.7 # side: 몸을 눕혀 버티는 동안 덜 끌려온다
const HOLE_AT := 0.3 # hole: 이 거리 안으로 들어오면 한 번 바위틈으로 처박는다
const HOLE_HP := 0.3 # hole: 처박을 때 되살아나는 체력
const LONG_POWER := 1.2 # long(감성돔): 차고 나가는 힘
const REST_MULT := 1.7 # 차고 나간 뒤 쉬는 시간 배율 (2026-11-19 사용자: 힘겨루기가 너무 자주 나온다)
const BEAT_BASE := 3.1 # 당기는 힘이 오르내리는 박자 (FishDB beat가 없을 때)
const RIPPLE := 0.045 # 당기는 박자가 장력에 실리는 폭 (투둑투둑 손맛)
const MAX_DISTANCE := 1.35 # 줄을 끌고 나가면 처음보다 이만큼까지 멀어진다
const TAP_KEEP := 0.5 # shake: 다시 누른 지 이 안이면 잘 버티는 중
const RUN_FREE_TENSION := 0.45 # run: 손을 떼 줄을 내줄 때 머무는 장력
const JUMP_TENSION := 0.12 # jump: 공중에서 느슨해진 장력
const RELEASE_GRACE := 0.5 # 동작이 끝난 뒤 이만큼은 느슨함을 세지 않는다
const JUMP_TIME := 0.7
## 11-26 어종 습성 (사용자: 힘겨루기가 완전 랜덤. 고기마다 습성에 맞는 입질과 힘겨루기를):
## - 입질: 고기는 찌가 내려앉을 때 정해지고(_start_waiting) 어종마다 예신(톡톡) 횟수, 본신 길이, 챌 때가 다르다 (FishDB bite)
## - 힘겨루기 방향: 바위 고기(dive, hole)는 바위 쪽(rock_dir)으로, 머리를 흔드는 고기(shake, tap)는 좌우 번갈아,
##   long은 가던 쪽으로 길게, side는 몸 눕힌 쪽으로. 쉬는 박자도 어종마다 고르게
## - 예고: 차고 나가기 WARN_TIME초 전에 next_dir로 미리 알린다 (화면 코치 글자). 실력으로 대응할 수 있게
const WARN_TIME := 0.55
const ROCK_KEEP := 0.75 # 바위 고기가 바위 쪽으로 가는 확률
const LONG_KEEP := 0.65 # 감성돔이 가던 쪽으로 다시 가는 확률

## 캐스팅 포인트 판정 (던진 거리와 포인트 거리 차이)
const CAST_NICE := 0.05
const CAST_GOOD := 0.12

## 줄다리기
const TENSION_DOWN := 0.38 # 손을 떼면 1초에 풀리는 장력
const REEL_SPEED := 0.17
const HP_DRAIN := 0.15 # 누르고 감을 때 물고기 체력이 깎이는 속도 (힘 0.5 기준 근처)
const HP_COUNTER := 0.24 # 반대로 버틸 때 더 깎이는 양
const COUNTER_STEER := 0.35 # 이만큼 이상 반대로 끌어야 버티기로 친다
const EXHAUSTED_REEL := 2.4 # 지친 물고기를 감는 속도 배율
const BREAK_HOLD := 0.9 # 장력이 최대인 채로 버티면 줄이 끊기는 시간 (2026-11-10 사용자: 너무 어려움. 0.35에서 늘림)
const SLACK_LIMIT := 2.2
const SLACK_LIMIT_FORGIVING := 3.5
const FAIL_SHOW_TIME := 2.0
const FAIL_SKIP_AFTER := 0.45 # 실패 안내가 뜬 뒤 이만큼 지나면 눌러서 바로 다음 캐스팅을 시작할 수 있다
## 장력 오르는 속도 (2026-11-10 낮춤. 사람 반응 0.35초를 넣은 tools/fight_balance.gd로 맞췄다)
const TENSION_REEL := 0.12 # 누르고 감을 때 기본
const TENSION_PULL := 0.24 # 물고기가 당기는 힘만큼 더
const TENSION_RUN_HELD := 0.3 # 차고 나가는데 그대로 감을 때 (2026-11-19 0.42에서 낮춤: 힘겨루기 동안 장력이 천천히 오르게)
const TENSION_RUN_FREE := 0.12 # 차고 나가는데 손을 뗐을 때
## 장력 구간: 이보다 낮으면 느슨함(파랑, 감는 힘이 덜 들어간다), DANGER부터 위험(빨강). 그 사이가 알맞음(초록)
const TENSION_SLACK := 0.2
## 지친 물고기를 감을 때 장력이 머무는 값 (초록 알맞음 구간 안)
const EXHAUSTED_TENSION := 0.4
## 장력 단계 (화면 색, 깜빡임, 진동에 쓴다)
const TENSION_WARN := 0.62
const TENSION_DANGER := 0.85
const DRAG_PAYOUT := 0.05 # 드랙: 장력이 위험 구간에 들면 릴이 줄을 내준다 (1초에 늘어나는 거리). 실제 릴처럼 줄이 끊기기 전에 미끄러진다
const STREAK_HOT := 3 # 연속 PERFECT 몇 번부터 물 오름

var state := State.READY
var power := 0.0
var cast_power := 0.0 # 실제로 날아간 거리 0~1
var progress := 0.0 # 캐스팅 진행도 0~1
var nibble := 0.0 # 찌가 톡 잠기는 정도 0~1
var tension := 0.0
var drag_slip := false # 드랙이 줄을 내주는 중 (화면 게이지에 알린다)
var distance := 0.0 # 물고기와의 거리 0(발밑)~1(찌 위치)
var fish_id := ""
var fish_size := 0.0
var fail_reason := ""
var brightness := 0.0
var forgiving := true # 첫 물고기를 잡기 전까지 판정을 너그럽게
var force_first_fish := "bolak" # 첫 물고기 고정
var catch_count := 0
var drift := 0.0 # 찌가 조류에 흘러간 정도 (화면 가로 비율)
var mending := false # 지금 뒷줄 견제 중인지
var over_mend := false # 너무 오래 잡아서 찌가 끌려오는 중인지
var landed_grade := "" # 찌가 처음 떨어졌을 때 판정 (cast_grade는 기다리는 동안 흘러가며 바뀐다)
var bite_depth := 0.0 # 입질 때 찌가 잠긴 진행도 0~1
## 버릇 화면 표시용: 바늘털이 횟수, 지금 바늘털이 중인지, 차고 나간 횟수
var jumps := 0
var jump_t := 0.0
var run_count := 0
var hole_dived := false # hole: 발밑 처박기를 했는지
var run_dir_last := 0 # side: 앞서 차고 나간 쪽
var rock_dir := 1 # 바위가 있는 쪽 (걸릴 때마다 정한다. 바위 고기가 그쪽으로 파고든다)
var next_dir := 0 # 다음에 차고 나갈 쪽 (쉬는 동안 미리 정해 둔다)
var next_move := "" # 다음 동작 (쉬는 동안 미리 정해 둔다. 예고에 쓴다)
## 첫 볼락 튜토리얼 힘겨루기 (11-26 사용자: 처음 볼락을 잡을 때 모든 힘겨루기를 튜토리얼로).
## 첫 고기(force_first_fish)일 때 다섯 동작을 정해진 차례로 한 번씩 보여 준다.
## 차례가 남은 동안은 지치지 않는다. 화면은 처음 보는 동작마다 멈추고 안내한다 (fishing.gd)
const TUTOR_SCRIPT := ["side", "run", "dive", "shake", "jump"]
var tutor_fight := false # 화면이 첫날 튜토리얼에서 켠다
var tutor_script: Array = []
var beat_ticks := 0 # 당김 박자가 한 바퀴 돌 때마다 하나씩 (화면에서 진동)

## 캐스팅 포인트
var point_depth := 0.5 # 처음 값. 화면에서 장비를 넣은 뒤 new_point()로 정한다
var cast_grade := "" # "nice", "good", "" (빗나감)
## 챔질 판정
var hook_grade := "" # "perfect", "good"
var perfect_streak := 0

## 줄다리기
var steer := 0.0 # 입력: 누른 채 좌우로 끈 정도 -1~1 (화면에서 넣는다)
var fish_hp := 1.0
var steer_y := 0.0 # 입력: 누른 채 아래로 끈 정도 0~1
var move := "" # 지금 동작 (side, run, dive, shake, jump). 쉬면 빈 문자열
var moves_left := 0 # 남은 동작 수
var dist_rate := 0.0 # 거리가 변하는 빠르기 (1초). 양수면 멀어지는 중
var run_dir := 0 # 물고기가 차고 나가는 방향 -1 왼쪽, 1 오른쪽, 0 쉬는 중
var fish_x := 0.0 # 물고기가 옆으로 끌고 간 정도 -1~1 (화면에서 줄 각도)
var exhausted := false
var countering := false # 지금 반대로 잘 버티는 중인지
var escape := 0.0 # 차고 나가는 걸 그냥 두면 차오른다. 1이 되면 바위틈으로 파고들어 놓친다

## 오늘의 바다와 미끼 (화면에서 넣는다)
var bait := "krill"
var tana := 1 # 채비 수심: 0 상층, 1 중층, 2 바닥
var spot := "breakwater" # 낚시터 (Spots). 나오는 고기와 크기가 달라진다
var weather := "sunny"
var windy := false # 바람 부는 날 (SeaDay windy). 하늘(weather)과 따로
var school := "" # 오늘 떼로 들어온 어종 (SeaDay)
var month := 0 # 게임 달 (1~12). 0이면 철을 따지지 않는다 (테스트)
var bite_mult := 1.0 # 물때, 날씨에 따른 입질 속도 (클수록 빨리)

## 장비 능력치 (GearDB.apply로 넣는다)
var cast_mult := 1.0 # 최대 던지기 거리
var reel_mult := 1.0 # 감는 속도
var tension_mult := 1.0 # 장력이 오르는 정도 (작을수록 버티기 쉬움)
var hook_bonus := 0.0 # 챔질 여유 (초)
var slack_bonus := 0.0 # 느슨함을 버티는 추가 시간 (초)
var land_at := 0.0 # 뜰채: 거리가 이만큼 남으면 바로 떠 올린다 (KitDB net)

var rng := RandomNumberGenerator.new()

var _power_dir := 1.0
var _timer := 0.0
var _nibble_timer := 0.0
var _over_time := 0.0
var _slack_time := 0.0
var _t := 0.0
var _run_time := 0.0
var _rest_time := 0.0
var _run_power := 0.0
var _size_bonus := 0.0
var _mend_hold := 0.0
var _beat := 0.0
var _beat_mix := 1.0
var _tap_t := 9.0
var _was_held := false
var _grace := 0.0


## 다음 캐스팅 포인트를 정한다. 던질 수 있는 거리 안에서 고른다.
func new_point() -> void:
	point_depth = rng.randf_range(0.28, maxf(0.35, cast_mult - 0.06))


## 물 오름: 연속 PERFECT로 희귀 어종이 잘 나오는 상태
func is_hot() -> bool:
	return perfect_streak >= STREAK_HOT


func press() -> void:
	match state:
		State.READY:
			state = State.CHARGING
			power = 0.0
			_power_dir = 1.0
		State.WAITING:
			# 톡톡 떨릴 때 채면 헛챔질. 조용할 때 누르면 줄을 거둬들인다 (다시 던지기, 실패로 치지 않는다)
			_fail("nibble" if nibble > 0.0 else "retrieved")
		State.BITE:
			_hook()
		State.FAILED:
			# 실패 안내를 잠깐 보여 준 뒤에는 다시 누르면 기다리지 않고 바로 힘 모으기를 시작한다
			if can_skip_fail():
				state = State.CHARGING
				power = 0.0
				_power_dir = 1.0


func release() -> void:
	if state == State.CHARGING:
		cast_power = maxf(power, 0.08) * cast_mult
		cast_grade = grade_for(absf(cast_power - point_depth))
		landed_grade = cast_grade
		progress = 0.0
		state = State.CASTING


## 잡은 물고기 카드를 닫는다.
func acknowledge() -> void:
	if state == State.CAUGHT:
		state = State.READY


## held: 주 버튼을 누르고 있는지, mend: 견제 버튼을 누르고 있는지
func update(dt: float, held: bool, mend := false) -> void:
	_t += dt
	mending = mend and state == State.WAITING
	match state:
		State.CHARGING:
			power += _power_dir * POWER_SPEED * dt
			if power >= 1.0:
				power = 1.0
				_power_dir = -1.0
			elif power <= 0.0:
				power = 0.0
				_power_dir = 1.0
		State.CASTING:
			progress += dt / CAST_TIME
			if progress >= 1.0:
				progress = 1.0
				_start_waiting()
		State.WAITING:
			# 견제: 잡고 있으면 흐름이 멈추지만, 너무 오래 잡으면 찌가 발밑 쪽으로 끌려온다
			_mend_hold = _mend_hold + dt if mending else 0.0
			over_mend = _mend_hold > MEND_SAFE
			if over_mend:
				cast_power = maxf(0.05, cast_power - MEND_DRAG * dt)
			if not mending:
				drift = minf(drift + DRIFT_SPEED * dt, DRIFT_MAX)
			# 포인트에서 얼마나 벗어났는지에 따라 판정이 내려가고 입질도 늦어진다
			cast_grade = grade_for(point_miss())
			_timer -= dt * (1.0 + (MEND_SPEEDUP if mending else 0.0)) / _grade_wait(cast_grade)
			if _nibble_timer > 0.0:
				_nibble_timer -= dt
				nibble = sin(clampf(1.0 - _nibble_timer / NIBBLE_TIME, 0.0, 1.0) * PI)
			else:
				nibble = 0.0
				if _timer > 0.8 and rng.randf() < NIBBLE_CHANCE * bite_profile().nibbles * (MEND_NIBBLE if mending else 1.0) * dt:
					_nibble_timer = NIBBLE_TIME
			if _timer <= 0.0:
				nibble = 0.0
				state = State.BITE
				bite_depth = 0.0
				_timer = bite_window()
		State.BITE:
			_timer -= dt
			bite_depth = clampf(1.0 - _timer / bite_window(), 0.0, 1.0)
			if _timer <= 0.0:
				_fail("missed")
		State.REELING:
			_update_reel(dt, held)
		State.FAILED:
			_timer -= dt
			if _timer <= 0.0:
				state = State.READY


func bite_window() -> float:
	var w := BITE_WINDOW_FORGIVING if forgiving else BITE_WINDOW
	if not forgiving:
		w *= bite_profile().window # 농어는 순식간에, 감성돔은 천천히 잠긴다
	return w + hook_bonus


## PERFECT 구간 (BITE 진행도 0~1). 챔질 여유가 좋은 낚싯대와 튜토리얼은 넓다
func perfect_zone() -> Vector2:
	var widen := hook_bonus * 0.35 + (0.08 if forgiving else 0.0)
	var shift: float = 0.0 if forgiving else float(bite_profile().zone) - 0.5 # 감성돔은 늦게, 농어·우럭은 일찍 채야 한다
	return Vector2(clampf(PERFECT_FROM - widen + shift, 0.05, 0.9), clampf(PERFECT_TO + widen + shift, 0.15, 0.97))


func _start_waiting() -> void:
	state = State.WAITING
	drift = 0.0
	nibble = 0.0
	_nibble_timer = 0.0
	_mend_hold = 0.0
	over_mend = false
	# 밝아질수록 입질이 늦어진다. 포인트 판정은 기다리는 동안 매 순간 따로 곱한다 (_grade_wait)
	var slow := 1.0 + brightness * 0.6
	_timer = rng.randf_range(WAIT_MIN, WAIT_MAX) * slow * BaitDB.bait(bait).wait / maxf(bite_mult, 0.3)
	if forgiving:
		_timer = minf(_timer, FORGIVING_WAIT)
	# 찌 밑으로 다가온 고기를 지금 정한다. 입질 모양이 어종마다 다르다
	_pick_fish()


func _pick_fish() -> void:
	if catch_count == 0 and not force_first_fish.is_empty():
		fish_id = force_first_fish
		return
	var boost := 1.0
	if landed_grade == "nice":
		boost *= 1.5
	if is_hot():
		boost *= 2.0
	fish_id = FishDB.pick_ctx(rng, {
		"brightness": brightness, "depth": cast_power, "bait": bait,
		"weather": weather, "windy": windy, "rare_boost": boost, "spot": spot, "month": month, "school": school, "tana": tana,
	})


## 찌 밑 고기의 입질 모양 (FishDB bite): nibbles 예신 배율, window 본신 길이 배율, zone 챌 때 가운데(0~1)
func bite_profile() -> Dictionary:
	var b: Dictionary = FishDB.get_fish(fish_id).get("bite", {})
	return {"nibbles": float(b.get("nibbles", 1.0)), "window": float(b.get("window", 1.0)), "zone": float(b.get("zone", 0.5))}


## 포인트와의 거리 (던진 거리 차이 + 흘러간 정도)
func point_miss() -> float:
	return absf(cast_power - point_depth) + drift * DRIFT_MISS


static func grade_for(miss: float) -> String:
	return "nice" if miss <= CAST_NICE else ("good" if miss <= CAST_GOOD else "")


## 판정별 입질까지 시간 배율 (작을수록 빨리 문다)
static func _grade_wait(grade: String) -> float:
	return {"nice": 0.45, "good": 0.7}.get(grade, 1.0)


## 찌가 처음보다 포인트에서 벗어났는지 (화면 안내용)
func slipped() -> bool:
	return state == State.WAITING and landed_grade != "" and cast_grade != landed_grade


func _hook() -> void:
	var z := perfect_zone()
	hook_grade = "perfect" if bite_depth >= z.x and bite_depth <= z.y else "good"
	if hook_grade == "perfect":
		perfect_streak += 1
	else:
		perfect_streak = 0
	_size_bonus = {"nice": 0.6, "good": 0.25}.get(cast_grade, 0.0) + (0.2 if hook_grade == "perfect" else 0.0)
	if fish_id.is_empty() or (catch_count == 0 and not force_first_fish.is_empty()):
		_pick_fish()
	fish_size = FishDB.roll_size(rng, fish_id, _size_bonus + float(Spots.get_spot(spot).size_bonus))
	tension = 0.3
	distance = 1.0
	fish_hp = 0.75 if hook_grade == "perfect" else 1.0
	exhausted = false
	run_dir = 0
	move = ""
	steer_y = 0.0
	dist_rate = 0.0
	_tap_t = 9.0
	_was_held = true
	_grace = 0.0
	_beat_mix = rng.randf_range(0.85, 1.15)
	moves_left = move_budget()
	fish_x = 0.0
	countering = false
	escape = 0.0
	jumps = 0
	jump_t = 0.0
	run_count = 0
	hole_dived = false
	run_dir_last = 0
	_beat = 0.0
	beat_ticks = 0
	_rest_time = rng.randf_range(0.9, 1.7)
	rock_dir = -1 if rng.randf() < 0.5 else 1
	tutor_script = TUTOR_SCRIPT.duplicate() if tutor_fight and catch_count == 0 else []
	if not tutor_script.is_empty():
		moves_left = tutor_script.size()
		_rest_time = maxf(_rest_time, 1.6)
	_plan_next()
	if habit() == "dive" and tutor_script.is_empty() and next_move == "dive":
		_rest_time = WARN_TIME + 0.1 # 우럭: 물자마자 바위로 파고든다 (예고는 보여 준다)
	_over_time = 0.0
	_slack_time = 0.0
	drag_slip = false
	state = State.REELING


## 실패 안내를 건너뛰고 다시 던질 수 있는지
func can_skip_fail() -> bool:
	return state == State.FAILED and _timer <= FAIL_SHOW_TIME - FAIL_SKIP_AFTER


## 장력 단계: 0 안전, 1 주의(노랑), 2 위험(빨강, 줄 끊김 직전)
static func tension_level(t: float) -> int:
	if t >= TENSION_DANGER:
		return 2
	if t >= TENSION_WARN:
		return 1
	return 0


## 줄이 끊어지기까지 얼마나 버텼는지 0~1 (장력이 끝까지 찬 채로 있는 시간). 1이면 끊어진다
func break_progress() -> float:
	return clampf(_over_time / BREAK_HOLD, 0.0, 1.0) if state == State.REELING else 0.0


## 걸린 물고기의 버릇 (FishDB habit). 없으면 빈 문자열
func habit() -> String:
	return FishDB.get_fish(fish_id).get("habit", "")


## 다음에 차고 나갈 쪽을 버릇대로 고른다
func _choose_dir() -> int:
	var rand := -1 if rng.randf() < 0.5 else 1
	match habit():
		"dive", "hole":
			return rock_dir if rng.randf() < ROCK_KEEP else -rock_dir
		"shake", "tap":
			return -run_dir_last if run_dir_last != 0 else rand # 머리를 좌우로 흔든다
		"long":
			return run_dir_last if run_dir_last != 0 and rng.randf() < LONG_KEEP else rand
		"side":
			return run_dir_last if run_dir_last != 0 and rng.randf() < SIDE_KEEP else rand # 망상어: 몸을 눕혀 늘 가던 쪽으로
	return rand


## 다음 동작을 미리 정한다 (튜토리얼이면 차례대로, 아니면 버릇대로). 옆으로 달리기면 쪽도 정한다
func _plan_next() -> void:
	next_move = ""
	next_dir = 0
	if moves_left <= 0:
		return
	next_move = tutor_script.pop_front() if not tutor_script.is_empty() else _pick_move()
	if next_move == "side":
		next_dir = _choose_dir()


## 튜토리얼 힘겨루기 중인지 (남은 동작이 있거나 동작 중)
func tutoring() -> bool:
	return tutor_fight and catch_count == 0 and state == State.REELING and (moves_left > 0 or move != "")


## 곧 할 동작 (예고). 아니면 빈 문자열
func move_incoming() -> String:
	if state != State.REELING or exhausted or move != "" or moves_left <= 0 or _rest_time > WARN_TIME:
		return ""
	return next_move


## 곧 옆으로 차고 나갈 쪽 (예고). 아니면 0
func incoming() -> int:
	return next_dir if move_incoming() == "side" else 0


## 곧 바늘털이를 하는지 (예고)
func jump_incoming() -> bool:
	return move_incoming() == "jump"


## 물고기의 힘 (어종 힘 + 크기). 0~1.2
## 이 고기에게 장비가 덜어 주는 장력. 보통은 장비 그대로(tension_mult).
## 힘센 고기(감성돔)는 gear_help가 1보다 작아서 장비 덕을 덜 본다 → 좋은 장비가 있어야 잡힌다.
## 1단계(tension_mult 1)는 어느 고기든 같다. 2026-11-11 사용자: 감성돔은 4~5단계에서 60% 정도
func gear_tension() -> float:
	var help := float(FishDB.get_fish(fish_id).get("gear_help", 1.0)) if fish_id != "" else 1.0
	return 1.0 - (1.0 - tension_mult) * help


func fish_strength() -> float:
	var f := FishDB.get_fish(fish_id)
	var k := inverse_lerp(f.get("min_cm", 10.0), f.get("max_cm", 30.0), fish_size)
	return clampf(f.get("strength", 0.5) + k * 0.25, 0.0, 1.2)


## 지금 물고기가 당기는 힘. 화면에서 낚싯대 휨에도 쓴다.
func fish_pull() -> float:
	if exhausted:
		return 0.15
	var wave := 0.6 + 0.4 * sin(_beat)
	var run := _run_power if move != "" else 0.0
	return clampf(fish_strength() * wave + run * 0.6, 0.0, 1.6)


## 당기는 힘이 오르내리는 박자 (1초에 도는 라디안). 볼락은 툭툭 빠르게, 감성돔은 묵직하게 느리게
func beat() -> float:
	var own := float(FishDB.get_fish(fish_id).get("beat", BEAT_BASE))
	# 크기에 따른 박자를 섞는다: 떨림만으로 어종을 알 수 없게, 큰 고기는 묵직하게
	return lerpf(own, lerpf(7.0, 2.4, clampf(fish_size / 60.0, 0.0, 1.0)), 0.5) * _beat_mix


## 이번 싸움의 동작 수. 힘(어종 + 크기)으로 정한다: 작은 고기 0~1, 중간 1~2, 큰 고기 2~3
func move_budget() -> int:
	var s := fish_strength()
	if forgiving:
		return 1
	var n := rng.randi_range(0, 1)
	if s >= 0.9:
		n = 3
	elif s >= 0.75:
		n = 2
	elif s >= 0.5:
		n = rng.randi_range(1, 2)
	return maxi(1, n) if habit() == "dive" else n


## 물고기가 동작을 하는 중인지
func surging() -> bool:
	return move != "" and not exhausted


## 버릇에 맞춰 다음 동작을 고른다
func _pick_move() -> String:
	if forgiving:
		return "side" # 첫 물고기는 반대로 끌기부터 배운다
	var hb := habit()
	if hb == "dive" and run_count == 0:
		return "dive" # 우럭: 물자마자 바위로 파고든다
	var table: Dictionary = HABIT_MOVES.get(hb, {"side": 1.0})
	var total := 0.0
	for m in table:
		total += table[m]
	var r := rng.randf() * total
	for m in table:
		r -= table[m]
		if r <= 0.0:
			return m
	return "side"


func _start_move(m: String, easy: float) -> void:
	var s := fish_strength()
	var hb := habit()
	move = m
	_tap_t = 9.0
	run_dir = 0
	run_count += 1
	_run_time = rng.randf_range(0.9, 1.5) * (0.75 + s * 0.5)
	_run_power = (0.5 + s * 0.6) * easy
	match m:
		"side":
			run_dir = next_dir if next_dir != 0 else (-1 if rng.randf() < 0.5 else 1) # 쪽은 _choose_dir가 버릇대로 정해 둔다
			run_dir_last = run_dir
		"jump":
			jumps += 1
			jump_t = JUMP_TIME
			_run_time = JUMP_TIME
	if hb == "tap" or hb == "side":
		_run_power *= 0.8
	elif hb == "long":
		_run_power *= LONG_POWER
		if m == "run":
			_run_time *= 1.3


func _end_move() -> void:
	move = ""
	run_dir = 0
	jump_t = 0.0
	_grace = RELEASE_GRACE


## 지금 동작에 맞게 버티는 중인지
func _counter_ok(held: bool) -> bool:
	match move:
		"side":
			return held and steer * run_dir <= -COUNTER_STEER
		"run":
			return not held
		"dive":
			return held and steer_y >= COUNTER_STEER
		"shake":
			return _tap_t < TAP_KEEP
		"jump":
			return held
	return false


func _update_reel(dt: float, held: bool) -> void:
	var s := fish_strength()
	var easy := 0.7 if forgiving else 1.0
	var tm := gear_tension() * easy
	_beat += beat() * dt
	if _beat >= TAU:
		_beat -= TAU
		beat_ticks += 1

	# 화면이나 시험에서 run_dir만 정해도 옆으로 달리기로 친다
	if run_dir != 0 and move == "":
		move = "side"
	elif run_dir == 0 and move == "side":
		_end_move()
	_tap_t = 0.0 if held and not _was_held else _tap_t + dt
	_was_held = held
	_grace = maxf(0.0, _grace - dt)
	var dist0 := distance

	# 물고기 움직임: 쉬다가 동작을 하나 한다. 어종마다 섞이는 동작이 다르다 (HABIT_MOVES)
	var hb := habit()
	# 쏨뱅이: 다 끌려왔다 싶을 때(지친 뒤라도) 발밑 바위틈으로 한 번 세게 처박는다
	if hb == "hole" and not hole_dived and distance < HOLE_AT and move != "jump":
		hole_dived = true
		exhausted = false
		fish_hp = maxf(fish_hp, HOLE_HP)
		_start_move("dive", easy)
		_run_time = 1.1
		_run_power = (0.8 + s * 0.6) * easy
	if not exhausted:
		if move == "":
			_rest_time -= dt
			if next_move == "" and moves_left > 0:
				_plan_next()
			if _rest_time <= 0.0 and moves_left > 0 and next_move != "":
				moves_left -= 1
				_start_move(next_move, easy)
		else:
			_run_time -= dt
			jump_t = maxf(0.0, jump_t - dt)
			if _run_time <= 0.0:
				_end_move()
				# 쉬는 박자: 어종마다 고르게 (11-26 사용자: 완전 랜덤이 아니게)
				_rest_time = rng.randf_range(1.2, 1.6) * (1.3 - s * 0.5) / easy * REST_MULT
				if hb == "shake":
					_rest_time *= 0.45 # 노래미: 짧게 자주 처박는다
				elif hb == "tap":
					_rest_time *= 0.55
				elif hb == "long":
					_rest_time *= 1.15 # 감성돔: 묵직하게 쉬었다가 길게
				_rest_time = maxf(_rest_time, WARN_TIME + 0.15)
				_plan_next()

	var busy := surging()
	countering = busy and _counter_ok(held)
	if move == "side" and busy and not countering:
		fish_x = clampf(fish_x + run_dir * 0.9 * dt, -1.0, 1.0)
	else:
		fish_x = move_toward(fish_x, 0.0, (0.9 if countering else 0.35) * dt)
	if busy and not countering:
		match move:
			"jump":
				escape += 1.3 * dt # 뛰는 동안 손을 떼고 있으면 바늘이 빠진다
			"run":
				pass # 그대로 감으면 escape 대신 장력이 치솟는다
			"shake":
				escape += (0.15 + s * 0.2) * easy * dt
			_:
				escape += (0.3 + s * 0.45) * easy * dt
	else:
		escape = maxf(0.0, escape - (0.45 if countering else 0.2) * dt)

	# 장력
	var pull := fish_pull()
	if exhausted:
		# 지친 물고기는 버티지 못한다: 감아도 장력이 오르지 않고 알맞은 장력으로 천천히 돌아온다 (2026-11-10 사용자 요청)
		tension = move_toward(tension, EXHAUSTED_TENSION, 0.6 * dt)
	elif move == "jump":
		# 바늘털이: 줄이 순간 느슨해진다 (뚝 떨어지지 않고 0.3초쯤에 걸쳐)
		tension = move_toward(tension, JUMP_TENSION, 1.6 * dt)
	elif move == "run" and not held:
		# 드랙이 줄을 내준다: 물고기가 끌고 가니 줄은 팽팽하게 남는다
		tension = move_toward(tension, RUN_FREE_TENSION, 0.7 * dt)
	elif countering and move == "shake":
		tension = move_toward(tension, 0.5, 0.4 * dt)
	elif countering:
		# 힘센 고기는 버티는 동안에도 장력이 오르니, 쉬는 틈에 손을 떼서 식혀야 한다. 좋은 장비일수록 덜 오른다
		tension += (0.03 + maxf(0.0, s - 0.6) * 0.5 * tm) * dt
	elif held:
		tension += (TENSION_REEL + pull * TENSION_PULL + (_run_power * TENSION_RUN_HELD if busy else 0.0)) * dt * tm
	else:
		tension -= (TENSION_DOWN - (_run_power * TENSION_RUN_FREE * tm if busy else 0.0)) * dt
	# 투둑투둑: 당기는 박자가 장력에 실린다. 힘센 고기일수록 크게 (느슨할 때와 끝까지 찼을 때는 잦아든다)
	if not exhausted and move != "jump":
		var room := clampf(minf(tension / 0.3, (1.0 - tension) / 0.15), 0.0, 1.0)
		tension += (RIPPLE + s * RIPPLE) * beat() * cos(_beat) * room * dt
	tension = clampf(tension, 0.0, 1.0)

	# 줄을 끌고 나간다: 동작마다 다르다
	if busy:
		match move:
			"run":
				distance += (0.05 if held else 0.07 + s * 0.11) * dt
			"side":
				if not countering:
					distance += (0.02 + s * 0.04 + (0.0 if held else 0.07)) * dt
			"dive":
				if not countering:
					distance += (0.05 + s * 0.06) * dt
	elif not held and not exhausted:
		distance += s * 0.06 * dt # 손을 떼고 쉬는 동안에도 조금씩 끌고 나간다
	# 드랙: 위험 구간에서는 릴이 줄을 조금씩 내준다. 고기는 멀어지지만 줄은 바로 끊기지 않는다
	drag_slip = tension >= TENSION_DANGER and not exhausted
	if drag_slip:
		distance += DRAG_PAYOUT * dt

	# 물고기 체력
	var drain := 0.0
	if held and tension > 0.1:
		drain += HP_DRAIN / (0.5 + s)
	if countering:
		drain += HP_COUNTER / (0.5 + s)
	if not held and move == "":
		drain -= 0.02
	# 끈질긴 고기(감성돔)는 쉽게 지치지 않는다: 체력 깎이는 속도를 stamina로 나눈다 (2026-11-12 사용자: 감성돔 너무 쉬움)
	drain /= float(FishDB.get_fish(fish_id).get("stamina", 1.0))
	fish_hp = clampf(fish_hp - drain * dt, 0.0, 1.0)
	if tutoring():
		fish_hp = maxf(fish_hp, 0.3) # 튜토리얼 차례가 남았으면 아직 지치지 않는다
	if fish_hp <= 0.0 and not exhausted:
		exhausted = true
		_end_move()

	# 거리: 물고기가 지칠수록 잘 끌려온다
	if held and move != "run" and move != "jump":
		var k := 0.35 + 0.65 * (1.0 - fish_hp)
		if busy:
			k *= 0.6 if countering else 0.3
		if exhausted:
			k = EXHAUSTED_REEL
		elif tension < TENSION_SLACK:
			k *= 0.6 # 줄이 느슨하면 감아도 덜 끌려온다 (알맞은 장력을 유지하는 게 요령)
		if hb == "side" and not exhausted and not countering:
			k *= SIDE_REEL
		distance -= REEL_SPEED * k * reel_mult * dt
	distance = clampf(distance, 0.0, MAX_DISTANCE)
	if tutoring():
		distance = maxf(distance, land_at + 0.25) # 튜토리얼 동작이 남았으면 아직 다 끌려오지 않는다
	dist_rate = lerpf(dist_rate, (distance - dist0) / maxf(dt, 0.0001), 1.0 - exp(-10.0 * dt))

	_over_time = _over_time + dt if tension >= 1.0 else 0.0
	_slack_time = _slack_time + dt if tension <= 0.06 and not exhausted and _grace <= 0.0 and not busy else 0.0

	if _over_time >= BREAK_HOLD:
		_fail("broke")
	elif escape >= 1.0:
		_fail({"jump": "jumped", "shake": "shaken"}.get(move, "escaped"))
	elif _slack_time >= (SLACK_LIMIT_FORGIVING if forgiving else SLACK_LIMIT) + slack_bonus:
		_fail("slack")
	elif distance <= land_at:
		catch_count += 1
		forgiving = false
		_end_move()
		state = State.CAUGHT
		new_point()


func _fail(reason: String) -> void:
	fail_reason = reason
	nibble = 0.0
	_end_move()
	_timer = FAIL_SHOW_TIME
	if reason in ["nibble", "early", "missed", "broke", "slack", "escaped", "jumped", "shaken"]:
		perfect_streak = 0
	state = State.FAILED
	new_point()


## 하루 중 시각(자정부터 분)에 따른 바다 밝기 0~1. 05:00~07:00에 밝아지고 17:30~19:30에 어두워진다.
## 볼락 입질(FishDB.pick)과 배경 밝기에 쓴다.
static func brightness_at(minutes: float) -> float:
	var m := fposmod(minutes, 24.0 * 60.0)
	if m < 5 * 60:
		return 0.0
	if m < 7 * 60:
		return (m - 5 * 60) / 120.0
	if m < 17.5 * 60:
		return 1.0
	if m < 19.5 * 60:
		return 1.0 - (m - 17.5 * 60) / 120.0
	return 0.0


static func fail_message(reason: String) -> String:
	match reason:
		"nibble":
			return "찌가 살짝 떨린 순간에 챘어요. 찌가 쭉 잠겨 들어갈 때 채요"
		"early":
			return "너무 일찍 챘어요. 미끼만 날아갔어요"
		"missed":
			return "찌가 잠겼다가 다시 떠올랐어요. 미끼만 뺏겼어요"
		"broke":
			return "줄이 끊어졌어요. 장력 게이지가 빨개지면 잠깐 손을 떼요"
		"slack":
			return "줄이 느슨해진 사이 바늘이 빠졌어요. 손을 너무 오래 뗐어요"
		"escaped":
			return "물고기가 바위틈으로 파고들었어요. 흐린 화살표가 뜨면 누른 채 그쪽으로 끌어요"
		"retrieved":
			return "줄을 거뒀어요. 포인트에 맞춰 다시 던져요"
		"jumped":
			return "바늘털이에 바늘이 빠졌어요. 물고기가 뛰어오르면 끌지 말고 누른 채 버텨요"
		"shaken":
			return "머리를 흔드는 사이 바늘이 빠졌어요. 고리가 깜빡이면 톡톡 끊어 눌러요"
	return ""


## 실패 순간 찌 위에 튀어 오르는 짧은 글자
static func fail_short(reason: String) -> String:
	match reason:
		"nibble":
			return "헛챔질!"
		"early":
			return "너무 일찍!"
		"missed":
			return "놓쳤어요"
		"broke":
			return "툭! 줄이 끊어졌어요"
		"slack":
			return "바늘이 빠졌어요"
		"escaped":
			return "도망갔어요"
		"retrieved":
			return "회수"
		"jumped":
			return "바늘털이!"
		"shaken":
			return "바늘이 빠졌어요"
	return ""
