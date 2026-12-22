class_name Flat
extends RefCounted
## 갯벌 채집 (2026-11-19 사용자: 낚시만 하니 심심하다 → 낮에 할 거리)
##
## - 복자 할머니가 알려 준 뒤에 열린다 (Story bokja_flat → flags.flat_open, 지도 "flat")
## - 물이 빠졌을 때(간조 앞뒤, Spots.rocks_windows)이면서 낮(OPEN~CLOSE)에만 들어간다. 물이 들어오면 나와야 한다
## - 12-22 사용자: 구멍을 골라 파는 방식은 징그럽다 → 펄을 손가락으로 긁어 묻힌 것을 찾는다 (구멍 없음)
##   물총이 솟는 곳 아래에 무언가 묻혀 있다. 긁으면(Patch.scrape) 펄이 벗겨지고 드러난다
##   조개: READY만큼 드러나면 톡 눌러 담는다. 보이는데 세게(FAST) 긁으면 놀라 숨는다. 두 번 놀라면 사라진다
##   칠게: 드러나면 옆으로 달아난다. CRAB_SEC 안에 톡
##   낙지: 드러나면 꾹 눌러 당기고 버틸 때는 놓는다 (Pull)
## - 긁을 수 있는 길이가 POWER만큼이다. 긁은 만큼, 그리고 REAL_SEC초마다 물이 들어온다
## - 캔 것은 GameState.seafood {id: 개수}. 새 메뉴 재료(Menu), 선물(Friends)로 쓴다. 이틀 뒤 밤에 상하지 않는다(조개는 해감해 둔다)
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

const OPEN := 6 * 60 # 11-25: 9시면 첫 주에 물 빠진 아침을 거의 놓쳐서 당겼다
const CLOSE := 18 * 60
const REAL_SEC := 2.0 # 이만큼 지날 때마다 게임 1분
const POWER := 3600.0 # 긁을 수 있는 길이(px). 묻힌 것 하나에 3백쯤, 헤매면 더 든다
const POWER_MIN := 48.0 # 힘을 다 쓰면 흐르는 게임 분

const COUNT := 12 # 묻힌 것
const GAP := 118.0 # 묻힌 것끼리 떨어진 거리
const BODY := 34.0 # 드러난 정도를 재는 반지름
const SEEN := 0.3
const READY := 0.7
const CRAB_SEEN := 0.45
const CRAB_SEC := 2.6
const FAST := 1500.0 # px/초. 이보다 빠르면 세게 긁는 것
const ALARM_LEN := 320.0 # 보이는 조개 위를 세게 이만큼 긁으면 놀란다

## id: 이름, 무게(나오는 정도), 값(시장 값 기준, 선물과 메뉴 계산용)
const ITEMS := {
	"bajirak": {"name": "바지락", "weight": 5.0, "value": 600},
	"dongjuk": {"name": "동죽", "weight": 3.0, "value": 500},
	"gul": {"name": "굴", "weight": 2.0, "value": 900},
	"ge": {"name": "칠게", "weight": 2.5, "value": 300},
	"nakji": {"name": "낙지", "weight": 0.9, "value": 4000},
}

## 물총: 되풀이되는 초(자리마다 조금씩 다르다)와 그중 보이는 초
const TELL_SEC := 4.2
const TELL_ON := 0.9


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


## 지금 들어갈 수 있으면 물이 들어오는 시각, 아니면 -1
static func open_until(day: int, minutes: int) -> int:
	for t in open_times(day):
		if minutes >= int(t[0]) and minutes < int(t[1]):
			return int(t[1])
	return -1


## 무엇을 캐는 구멍인지: "shell", "crab", "nakji", 빈 구멍은 ""
static func kind_of(id: String) -> String:
	if id.is_empty():
		return ""
	return {"ge": "crab", "nakji": "nakji"}.get(id, "shell")


## 그날 갯벌에 묻힌 것들. area 안에 서로 GAP 넘게 떨어져 있다. visit: 그날 몇 번째로 들어왔나
## {"item", "pos", "phase": 물총이 시작되는 때(0~1), "alarm": 놀란 정도, "scared": 놀라 숨은 번수, "gone"}
static func board(day: int, visit: int, area: Rect2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("갯벌-%d-%d" % [day, visit])
	var total := 0.0
	for id in ITEMS:
		total += float(ITEMS[id].weight)
	var out := []
	for tries in 2000:
		if out.size() >= COUNT:
			break
		var p := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		if out.any(func(b): return p.distance_to(b.pos) < GAP):
			continue
		var it: String = ITEMS.keys()[0]
		var r := rng.randf() * total
		for id in ITEMS:
			r -= float(ITEMS[id].weight)
			if r <= 0.0:
				it = id
				break
		out.append({"item": it, "pos": p, "phase": rng.randf(), "alarm": 0.0, "scared": 0, "gone": false})
	return out


## t초에 물총이 솟나. 캔 자리는 조용하다
static func tell_on(b: Dictionary, t: float) -> bool:
	if b.gone:
		return false
	var period := TELL_SEC * (0.85 + 0.4 * float(b.phase))
	return fposmod(t + float(b.phase) * period, period) >= period - TELL_ON


## 보이는 조개 위를 speed로 dist만큼 긁었다. 놀라 숨으면 "hide", 두 번째면 "gone"
static func startle(b: Dictionary, dist: float, speed: float) -> String:
	if speed <= FAST:
		return ""
	b.alarm += dist / ALARM_LEN
	if b.alarm < 1.0:
		return ""
	b.alarm = 0.0
	b.scared += 1
	if b.scared >= 2:
		b.gone = true
		return "gone"
	return "hide"


## 펄 바닥. 칸마다 벗겨진 정도(0 그대로 ~ 255 다 벗겨짐)를 담는다. 화면에서는 이 값으로 윗면을 지운다
class Patch:
	const CELL := 10.0
	const BRUSH := 42.0
	const BITE := 26.0 # 한 번 스칠 때마다 가운데가 벗겨지는 양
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
