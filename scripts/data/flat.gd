class_name Flat
extends RefCounted
## 갯벌 채집 (2026-11-19 사용자: 낚시만 하니 심심하다 → 낮에 할 거리)
##
## - 복자 할머니가 알려 준 뒤에 열린다 (Story bokja_flat → flags.flat_open, 지도 "flat")
## - 물이 빠졌을 때(간조 앞뒤, Spots.rocks_windows)이면서 낮(OPEN~CLOSE)에만 들어간다. 물이 들어오면 나와야 한다
## - 12-22 사용자: 구멍을 골라 파는 방식은 징그럽다 → 펄을 손가락으로 긁어 묻힌 것을 찾는다 (구멍 없음)
##   물총이 솟는 곳 아래에 무언가 묻혀 있다. 긁으면(Patch.scrape) 펄이 벗겨지고 드러난다
## - 12-24 직접 해 보고 고침: 물총이 다 똑같고 밀물은 막대뿐이라 고를 것이 없었다
##   물총을 읽는다: 조개는 많이 묻힐수록 높이, 칠게는 짧게 두 번, 낙지는 크고 길게
##   조개: 한 무더기에 1~3개. READY만큼 드러나면 긁던 손으로 그대로 담는다. 보이는데 세게(FAST) 긁으면 하나씩 숨는다
##   칠게: 드러나면 쪼르르 달리다 멈칫한다. CRAB_SEC 안에 톡
##   낙지: 드러나면 꾹 눌러 당기고 버틸 때는 놓는다 (Pull)
##   돌: 옆으로 밀면(STONE_PUSH) 뒤집히고 밑에 있던 것이 나온다. 고둥, 해삼은 톡, 박하지는 칠게보다 빨리 달아나고, 불가사리는 꽝
## - 밀물이 화면 위에서 실제로 내려온다(edge). 잠긴 곳은 못 캔다. 한 자리는 VISIT분이고, 긁은 만큼과 REAL_SEC초마다 물이 찬다
##   물 빠진 때가 남았으면 옆 자리로 옮겨 더 캔다
## - 캔 것은 GameState.seafood {id: 개수}. 새 메뉴 재료(Menu), 선물(Friends)로 쓴다. 이틀 뒤 밤에 상하지 않는다(조개는 해감해 둔다)
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

const OPEN := 6 * 60 # 11-25: 9시면 첫 주에 물 빠진 아침을 거의 놓쳐서 당겼다
const CLOSE := 18 * 60
const REAL_SEC := 2.0 # 이만큼 지날 때마다 게임 1분
const PX_PER_MIN := 200.0 # 이만큼(px) 긁을 때마다 게임 1분
const VISIT := 60.0 # 한 자리에 물이 다 차는 게임 분
const LAST_IN := 15 # 물이 들어오기 이만큼 전부터는 들어가지 않는다

const COUNT := 12 # 묻힌 것
const STONES := 3 # 돌
const GAP := 118.0 # 묻힌 것끼리 떨어진 거리
const BODY := 34.0 # 드러난 정도를 재는 반지름
const SEEN := 0.22
const READY := 0.7
const CRAB_SEEN := 0.45
const CRAB_SEC := 2.6
const RUN := {"ge": 250.0, "bakhaji": 340.0} # 달아나는 빠르기 px/초
const STONE_PUSH := 60.0 # 돌을 이만큼(px) 밀면 뒤집힌다
const STONE_MIN := 2.0 # 돌 하나 뒤집는 데 드는 게임 분
const FAST := 1800.0 # px/초. 이보다 빠르면 세게 긁는 것
const ALARM_LEN := 130.0 # 보이는 조개 위를 세게 이만큼 긁으면 하나가 숨는다

## id: 이름, 무게(나오는 정도), 값(시장 값 기준, 선물과 메뉴 계산용)
const ITEMS := {
	"bajirak": {"name": "바지락", "weight": 5.0, "value": 600},
	"dongjuk": {"name": "동죽", "weight": 3.0, "value": 500},
	"gul": {"name": "굴", "weight": 2.0, "value": 900},
	"ge": {"name": "칠게", "weight": 2.5, "value": 300},
	"nakji": {"name": "낙지", "weight": 0.9, "value": 4000},
	"godung": {"name": "고둥", "weight": 0.0, "value": 700},
	"bakhaji": {"name": "박하지", "weight": 0.0, "value": 2500},
	"haesam": {"name": "해삼", "weight": 0.0, "value": 3500},
}
## 돌 밑에서 나오는 정도
const UNDER_STONE := {"godung": 4.0, "bakhaji": 2.0, "haesam": 1.3, "bulgasari": 2.2}

## 물총: 되풀이되는 초와 그중 솟는 초. 자리마다 차례로 솟아(phase) 화면이 비지 않는다
const TELL_SEC := 3.2
const TELL_ON := {"shell": 1.0, "crab": 0.8, "nakji": 1.3}
const PILE := [0.0, 0.45, 0.35, 0.2] # 조개 한 무더기가 1, 2, 3개일 확률


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func name_of(id: String) -> String:
	return str(item(id).get("name", id))


## 오늘 갯벌에 들어갈 수 있는 때 [[시작, 끝]...]
static func open_times(day: int) -> Array:
	var out := []
	for w in Spots.rocks_windows(day):
		var a := maxi(int(w[0]), OPEN)
		var b := mini(int(w[1]), CLOSE)
		if b - a >= 30:
			out.append([a, b])
	return out


## 지금 들어갈 수 있으면 물이 들어오는 시각, 아니면 -1 (LAST_IN분도 안 남았으면 못 들어간다)
static func open_until(day: int, minutes: int) -> int:
	for t in open_times(day):
		if minutes >= int(t[0]) and minutes <= int(t[1]) - LAST_IN:
			return int(t[1])
	return -1


## 캐는 법: "shell", "crab", "nakji", 돌 밑에서 톡 집는 "pick", 꽝 "dud"
static func kind_of(id: String) -> String:
	if id.is_empty():
		return ""
	return {"ge": "crab", "bakhaji": "crab", "nakji": "nakji", "godung": "pick", "haesam": "pick", "bulgasari": "dud"}.get(id, "shell")


## 그날 갯벌에 묻힌 것들. area 안에 서로 GAP 넘게 떨어져 있다. visit: 그날 몇 번째로 들어왔나
## {"item", "n": 담는 개수, "pos", "phase": 물총이 시작되는 때(0~1), "alarm": 놀란 정도, "gone", "stone": 덮고 있는 돌 그림("a", "b") 또는 ""}
static func board(day: int, visit: int, area: Rect2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("갯벌-%d-%d" % [day, visit])
	var weights := {}
	for id in ITEMS:
		weights[id] = float(ITEMS[id].weight)
	var out := []
	for tries in 2000:
		if out.size() >= COUNT + STONES:
			break
		var p := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		if out.any(func(b): return p.distance_to(b.pos) < GAP):
			continue
		var stone: String = ["a", "b"][rng.randi() % 2] if out.size() < STONES else ""
		var from: Dictionary = weights if stone.is_empty() else UNDER_STONE
		var it: String = from.keys()[rng.rand_weighted(from.values())]
		var n := 1
		if kind_of(it) == "shell":
			n = rng.rand_weighted(PILE)
		out.append({"item": it, "n": n, "pos": p, "phase": fposmod(out.size() * 0.382 + rng.randf() * 0.05, 1.0), "alarm": 0.0, "gone": false, "stone": stone})
	return out


## t초에 물총이 솟나. 캔 자리는 조용하다. 칠게는 짧게 두 번 솟는다
static func tell_on(b: Dictionary, t: float) -> bool:
	if b.gone or not str(b.get("stone", "")).is_empty():
		return false
	var kind := kind_of(b.item)
	var into := fposmod(t + float(b.phase) * TELL_SEC, TELL_SEC) - (TELL_SEC - float(TELL_ON[kind]))
	return into >= 0.0 and not (kind == "crab" and into > 0.28 and into < 0.52)


## 물총 크기. 무엇이 얼마나 묻혔는지 읽는 실마리
static func tell_size(b: Dictionary) -> float:
	match kind_of(b.item):
		"crab":
			return 0.75
		"nakji":
			return 1.9
	return [0.0, 0.8, 1.1, 1.45][int(b.n)]


## 물이 들어오기까지 left분 남았을 때 물이 찬 정도 (0~1)
static func rise(left: float) -> float:
	return clampf(1.0 - left / VISIT, 0.0, 1.0)


## 물 끝의 높이. 처음에는 천천히, 갈수록 빨리 내려온다
static func edge(r: float, top: float, bottom: float) -> float:
	return lerpf(top, bottom, pow(r, 1.4))


## 보이는 조개 위를 speed로 dist만큼 긁었다. 놀라면 하나가 숨고("hide"), 다 숨으면 "gone"
static func startle(b: Dictionary, dist: float, speed: float) -> String:
	if speed <= FAST:
		return ""
	b.alarm += dist / ALARM_LEN
	if b.alarm < (1.0 if b.n > 1 else 2.0): # 마지막 하나는 잘 버틴다
		return ""
	b.alarm = 0.0
	b.n -= 1
	if b.n <= 0:
		b.gone = true
		return "gone"
	return "hide"


## 펄 바닥. 칸마다 벗겨진 정도(0 그대로 ~ 255 다 벗겨짐)를 담는다. 화면에서는 이 값으로 윗면을 지운다
class Patch:
	const CELL := 10.0
	const BRUSH := 48.0
	const BITE := 14.0 # 한 번 스칠 때마다 가운데가 벗겨지는 양
	var w: int
	var h: int
	var data := PackedByteArray()

	func _init(size: Vector2) -> void:
		w = ceili(size.x / CELL)
		h = ceili(size.y / CELL)
		data.resize(w * h)

	## a에서 b까지 긁는다
	func scrape(a: Vector2, b: Vector2) -> void:
		var n := maxi(1, roundi(a.distance_to(b) / CELL))
		var bite := BITE * a.distance_to(b) / CELL / n
		for k in n:
			_add(a.lerp(b, (k + 1.0) / n), BRUSH, bite)

	## 펄이 다시 덮인다. amount가 작으면 조금씩
	func refill(p: Vector2, r: float, amount := 900.0) -> void:
		_add(p, r, -amount)

	func _add(p: Vector2, r: float, v: float) -> void:
		for y in range(maxi(0, int((p.y - r) / CELL)), mini(h, int((p.y + r) / CELL) + 1)):
			for x in range(maxi(0, int((p.x - r) / CELL)), mini(w, int((p.x + r) / CELL) + 1)):
				var d := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL).distance_squared_to(p) / (r * r)
				if d < 1.0:
					data[y * w + x] = clampi(data[y * w + x] + int(v * (1.0 - d)), 0, 255)

	## p 둘레가 얼마나 드러났나 (0~1)
	func exposed(p: Vector2) -> float:
		var sum := 0
		var n := 0
		for y in range(maxi(0, int((p.y - BODY) / CELL)), mini(h, int((p.y + BODY) / CELL) + 1)):
			for x in range(maxi(0, int((p.x - BODY) / CELL)), mini(w, int((p.x + BODY) / CELL) + 1)):
				if Vector2((x + 0.5) * CELL, (y + 0.5) * CELL).distance_to(p) < BODY:
					sum += data[y * w + x]
					n += 1
		return sum / 255.0 / n if n > 0 else 0.0


## 낙지 당기기. 꾹 누르면 끌려 나오고, 버틸 때(tense) 누르고 있으면 손힘(grip)이 빠진다
class Pull:
	const RISE := 0.32
	const SLIP := 0.05
	const STRAIN := 0.95
	const REST := 0.22
	const WARN := 0.3 # 버티기 전에 미리 보여 주는 초. 이동안은 손힘이 안 빠진다
	var progress := 0.15
	var grip := 1.0
	var tense := false
	var left := 1.2 # 지금 상태가 남은 초
	var since := 0.0
	var rng := RandomNumberGenerator.new()

	## "" 하는 중, "catch" 잡음, "lost" 놓침
	func step(dt: float, holding: bool) -> String:
		left -= dt
		since += dt
		if left <= 0.0:
			tense = not tense
			since = 0.0
			left = rng.randf_range(0.8, 1.2) if tense else rng.randf_range(0.8, 1.5)
		if holding and not tense:
			progress += RISE * dt
		elif holding:
			if since > WARN:
				grip -= STRAIN * dt
		else:
			progress = maxf(0.0, progress - SLIP * dt)
			grip = minf(1.0, grip + REST * dt)
		if grip <= 0.0:
			return "lost"
		return "catch" if progress >= 1.0 else ""


## 캔 것을 GameState에 넣는다
static func keep(gs: Object, id: String, count := 1) -> void:
	if id.is_empty() or not ITEMS.has(id):
		return
	gs.seafood[id] = int(gs.seafood.get(id, 0)) + count
