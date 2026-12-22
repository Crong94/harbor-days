class_name Flat
extends RefCounted
## 갯벌 채집 (2026-11-19 사용자: 낚시만 하니 심심하다 → 낮에 할 거리)
##
## - 복자 할머니가 알려 준 뒤에 열린다 (Story bokja_flat → flags.flat_open, 지도 "flat")
## - 물이 빠졌을 때(간조 앞뒤, Spots.rocks_windows)이면서 낮(OPEN~CLOSE)에만 들어간다. 물이 들어오면 나와야 한다
## - 12-10 사용자: 클릭 몇 번에 해루질이 끝나 허무하다 → 갯벌 그림 위 구멍(SPOTS)을 살펴보고, 무엇이 숨었는지에 따라 다르게 캔다
##   조개: 진짜 숨구멍은 가끔 물총을 쏜다. 호미질 STROKES번, 도는 바늘이 초록 칸에 올 때 누른다. 다 맞히면 두 개
##   칠게: 구멍에서 고개를 내밀 때 낚아챈다. 숨었을 때 건드리면 달아난다
##   낙지: 다리가 꿈틀대는 구멍. 꾹 눌러 당기고 버틸 때는 놓는다 (Pull)
##   아무 기척도 없는 구멍은 빈 구멍이다
## - 한 번 들어가면 구멍 DIGS개까지. 구멍 하나에 DIG_MIN분이 들고, 살펴보는 동안에도 REAL_SEC초마다 1분씩 물이 들어온다
## - 캔 것은 GameState.seafood {id: 개수}. 새 메뉴 재료(Menu), 선물(Friends)로 쓴다. 이틀 뒤 밤에 상하지 않는다(조개는 해감해 둔다)
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

const OPEN := 6 * 60 # 11-25: 9시면 첫 주에 물 빠진 아침을 거의 놓쳐서 당겼다
const CLOSE := 18 * 60
const DIG_MIN := 6
const DIGS := 8 # 다 맞히면 열셋쯤, 보통 여덟쯤 (예전 판 열 번과 비슷하게)
const REAL_SEC := 2.0 # 이만큼 지날 때마다 게임 1분

## 구멍 자리 (갯벌 그림 bg_flat 위 0~1 비율). 그림에 그려진 구멍 자리는 덮고, 물웅덩이와 물길은 피한다
const SPOTS := [
	Vector2(0.733, 0.573), Vector2(0.556, 0.602), Vector2(0.203, 0.628), Vector2(0.936, 0.660), Vector2(0.403, 0.672),
	Vector2(0.117, 0.708), Vector2(0.611, 0.703), Vector2(0.299, 0.754), Vector2(0.925, 0.768), Vector2(0.472, 0.770),
	Vector2(0.660, 0.786), Vector2(0.132, 0.826), Vector2(0.347, 0.846), Vector2(0.556, 0.858), Vector2(0.778, 0.857),
	Vector2(0.930, 0.868),
]

## id: 이름, 무게(나오는 정도), 값(시장 값 기준, 선물과 메뉴 계산용)
const ITEMS := {
	"bajirak": {"name": "바지락", "weight": 5.0, "value": 600},
	"dongjuk": {"name": "동죽", "weight": 3.0, "value": 500},
	"gul": {"name": "굴", "weight": 2.0, "value": 900},
	"ge": {"name": "칠게", "weight": 2.5, "value": 300},
	"nakji": {"name": "낙지", "weight": 0.9, "value": 4000},
}
const ITEM_CHANCE := 0.62

## 조개 캐기: 호미질 번수, 바늘이 한 바퀴 도는 초, 초록 칸 너비(라디안, 갈수록 좁다)
const STROKES := 3
const NEEDLE_SEC := 1.7
const ZONES := [1.5, 1.2, 0.95]

## 낌새: 되풀이되는 초(구멍마다 조금씩 다르다)와 그중 보이는 초
const TELLS := {"shell": [3.6, 0.8], "crab": [3.0, 1.25], "nakji": [4.4, 1.3]}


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


## 그날 갯벌. 구멍마다 {"item": id 또는 "", "small": 작은 구멍 둘(조개 모양)인지, "phase": 낌새가 시작되는 때(0~1), "dug"}
## 빈 구멍도 모양은 똑같다. 낌새(tell_on)로만 가려낸다. visit: 그날 몇 번째로 들어왔나
static func board(day: int, visit := 0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("갯벌-%d-%d" % [day, visit])
	var total := 0.0
	for id in ITEMS:
		total += float(ITEMS[id].weight)
	var out := []
	for i in SPOTS.size():
		var it := ""
		if rng.randf() < ITEM_CHANCE:
			var r := rng.randf() * total
			for id in ITEMS:
				r -= float(ITEMS[id].weight)
				if r <= 0.0:
					it = id
					break
		var small := kind_of(it) == "shell" if it != "" else rng.randf() < 0.6
		out.append({"item": it, "small": small, "phase": rng.randf(), "dug": false})
	return out


## t초에 낌새가 보이나 (물총, 고개 내민 게, 낙지 다리). 빈 구멍과 판 구멍은 늘 조용하다
static func tell_on(spot: Dictionary, t: float) -> bool:
	var k := kind_of(spot.item)
	if k.is_empty() or spot.dug:
		return false
	var period: float = TELLS[k][0] * (0.85 + 0.4 * float(spot.phase))
	return fposmod(t + float(spot.phase) * period, period) >= period - float(TELLS[k][1])


## 바늘 각도(라디안)가 zone에서 시작하는 너비 width 칸 안인지
static func in_zone(needle: float, zone: float, width: float) -> bool:
	return fposmod(needle - zone, TAU) <= width


## 호미질 맞힌 번수 → 조개 개수. 다 맞히면 두 개, 하나만 빗나가면 한 개, 그 아래는 펄 속으로 숨는다
static func shell_count(hits: int) -> int:
	if hits >= STROKES:
		return 2
	return 1 if hits == STROKES - 1 else 0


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
