class_name IdleFidget
extends RefCounted
## 가만히 서 있거나 앉은 사람의 잔동작 (11-26 사용자: 식당에서 주인공만 너무 자주, 늘 같은 동작으로 움직인다.
## 다른 사람들도 가끔 움직이게). 사람마다 하나씩 들고 있다가 몇 초에 한 번 동작 하나를 고른다.
##   breath 숨 고르기(칸 바꿈), look 반대쪽 보기(좌우 뒤집기), hop 콩 뛰기, sway 몸 흔들기, nod 끄덕이기
## 같은 동작을 두 번 이어 하지 않고, 사람마다 시작 시각과 박자가 달라 한꺼번에 움직이지 않는다

const DUR := {"breath": 0.8, "look": 1.6, "hop": 0.42, "sway": 1.3, "nod": 0.7}

var acts: Array = ["breath", "look", "hop", "sway"]
var gap := Vector2(4.0, 9.0) # 동작 사이 쉬는 시간 (초)
var act := ""
var _t := 0.0
var _wait := 0.0
var _last := ""
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int, act_list: Array = [], gap_range := Vector2(4.0, 9.0)) -> void:
	_rng.seed = seed_value
	if not act_list.is_empty():
		acts = act_list
	gap = gap_range
	_wait = _rng.randf_range(1.0, gap.y) # 처음에는 사람마다 다르게


func update(dt: float) -> void:
	if act != "":
		_t += dt
		if _t >= float(DUR.get(act, 1.0)):
			_last = act
			act = ""
			_wait = _rng.randf_range(gap.x, gap.y)
		return
	_wait -= dt
	if _wait <= 0.0 and not acts.is_empty():
		var pool := acts.filter(func(a): return a != _last)
		if pool.is_empty():
			pool = acts
		act = pool[_rng.randi() % pool.size()]
		_t = 0.0


## 지금 동작 진행도 0~1
func k() -> float:
	return clampf(_t / float(DUR.get(act, 1.0)), 0.0, 1.0) if act != "" else 0.0


## 그릴 때 더할 자리 (화면 px). scale은 사람 키 비율 (1이면 키 200px쯤 기준)
func offset(scale := 1.0) -> Vector2:
	var p := k()
	match act:
		"hop":
			return Vector2(0, -sin(p * PI) * 10.0 * scale)
		"sway":
			return Vector2(sin(p * TAU) * 4.0 * scale, 0)
		"nod":
			return Vector2(0, sin(p * TAU * 2.0) * 2.5 * scale)
	return Vector2.ZERO


## 반대쪽을 보는 중인지
func flipped() -> bool:
	return act == "look"


## 숨 고르는 칸을 보여 줄 때인지
func breathing() -> bool:
	return act == "breath"
