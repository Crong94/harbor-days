class_name Walkers
extends RefCounted
## 마을 지도 위를 걷는 주민 (2026-11-11 사용자 선택: 지도 위 주민 걷기).
## 그림: assets/art/sd_guest/<id>_walk.png 한 줄 8칸 (1, 2 앞 / 3, 4 뒤 / 5~8 오른쪽 옆 한 걸음. 왼쪽은 좌우 뒤집기)
## 12-10 사용자: 돌아다니는 주민이 적고 반경도 좁고, 가게 안에 있어야 할 사람이 밖에 있어 어색하다
##   → 하루 일과(trips)대로 다닌다. 가게 주인은 문 연 동안 안에 있고(핀을 눌러 만난다) 새벽 장보기와 퇴근길에만 나온다.
##     대신 낚시꾼, 해녀, 직장인, 학생, 여행객이 마을 끝에서 끝까지 오간다
## trips: hours [시작 분, 끝 분), nodes: 들르는 길 갈림점(Locations.ROAD_NODES). 사이는 가장 짧은 길로 잇는다. 그래서 길로만 다닌다 (12-03)
##   길 끝이 건물 문 앞(INDOOR)이면 들어갔다가 잠시 뒤 다시 나온다. needs: 켜져 있어야 나오는 flags (없으면 늘)
## 누르면 lines 중 하나를 말한다 (지도 아래 알림)

const SPEED := 0.012 # 걷는 빠르기 (지도 너비 비율 / 초)
const PAUSE := 1.6 # 길 끝에서 서 있는 시간 (초)
const INDOOR_PAUSE := 5.0 # 길 끝이 건물이면 안에 머무는 시간 (초)
const FADE := 0.5 # 문으로 들어가고 나올 때 흐려지는 시간 (초)
const STEP_FPS := 6.0 # 걸음 그림 넘기는 빠르기
const INDOOR := ["d_tackle", "d_store", "d_diner", "d_hall", "d_market", "d_grandma", "d_school", "d_guesthouse", "d_lab"]

const LIST := [
	{"id": "junho", "name": "준호", "trips": [
			{"hours": [6 * 60, 7 * 60 + 30], "nodes": ["d_tackle", "d_breakwater"]},
			{"hours": [19 * 60 + 30, 21 * 60], "nodes": ["d_tackle", "h1", "n1"]},
			{"hours": [21 * 60, 23 * 60], "nodes": ["d_tackle", "h1", "n1", "d_breakwater"], "night": ["밤엔 볼락이죠. 집어등 켜 놓은 것 보이죠?", "가게 닫고 걷는 이 시간이 제일 좋아요."]}],
		"lines": ["형, 물색 보러 나왔어요. 오늘 물때 좋대요!", "가게 비운 거 아니에요. 바람만 쐬고 들어가요.", "방파제 끝 테트라포드는 미끄러우니까 조심해요."]},
	{"id": "gyeongja", "name": "경자", "trips": [
			{"hours": [6 * 60, 7 * 60 + 30], "nodes": ["d_store", "d_market"]},
			{"hours": [19 * 60, 20 * 60 + 30], "nodes": ["d_store", "d_diner"]}],
		"lines": ["모이 떨어지면 말만 해. 바로 갖다줄게.", "물건은 새벽에 봐야 싱싱하다.", "가게 문 닫았으니 나도 밥 좀 먹자."]},
	{"id": "bokja", "name": "복자", "trips": [
			{"hours": [5 * 60 + 30, 7 * 60], "nodes": ["d_diner", "d_market"]},
			{"hours": [21 * 60, 23 * 60], "nodes": ["d_diner", "st_w2", "ring_w"], "night": ["니도 이제 끝났나. 욕봤다.", "오늘 손님 많던데? 우리 집까지 냄새가 나더라."]}],
		"lines": ["{player|아/야}! 밥은 먹고 다니나?", "우리 집 반찬 남으믄 갖다주꾸마.", "손님 많았다매? 소문 다 났다."]},
	{"id": "mansu", "name": "만수", "trips": [
			{"hours": [5 * 60, 12 * 60], "nodes": ["bw0", "d_breakwater"]},
			{"hours": [13 * 60, 18 * 60], "nodes": ["d_bus", "h1", "n1", "bw1"]},
			{"hours": [21 * 60, 23 * 60], "nodes": ["d_bus", "h1", "n1", "bw1"], "night": ["밤바다는 귀로 보는 기다. 가만히 들어 봐라.", "달이 밝으면 볼락이 뜬다. 채비를 얕게 해 봐라."]}],
		"lines": ["바다는 서두르는 사람한테 고기 안 준다.", "물 들어올 때 노 저어라.", "흠. 오늘은 바람이 동쪽이네."]},
	{"id": "sundeok", "name": "순덕 할머니", "trips": [
			{"hours": [8 * 60, 10 * 60], "nodes": ["d_grandma", "hs4", "st_m", "d_store"]},
			{"hours": [16 * 60, 18 * 60], "nodes": ["d_grandma", "ring_w", "ring_n", "ring_e"]},
			{"hours": [21 * 60, 22 * 60], "nodes": ["d_grandma", "hs4", "st_m"], "night": ["아이고 늦게까지 고생혔네. 밥은 먹었는가?", "잠이 안 와서 별 보러 나왔어."]}],
		"lines": ["아이고 우리 {player}. 오늘도 고생 많았어.", "천천히 해. 바다는 안 도망가.", "하루에 한 바퀴는 걸어야 무릎이 안 굳어."]},
	# 해솔은 학교가 끝난 오후에 운동장에서 놀다가 저녁엔 밥집으로 간다. 밥집에서 처음 만난 뒤에 나온다 (Story haesol_first)
	{"id": "haesol", "name": "해솔", "needs": ["met_haesol"], "trips": [
			{"hours": [14 * 60, 17 * 60], "nodes": ["d_school", "yard", "yard_e"]},
			{"hours": [17 * 60, 19 * 60], "nodes": ["d_school", "st_m", "d_diner"]}],
		"lines": ["아저씨! 물고기는 잠잘 때 눈 감아요?", "고등어가 오늘 쥐 잡았어요. 할머니는 칭찬 안 해 줬어요.", "숙제 다 하면 저도 낚시 가르쳐 줘요."]},
	# 이름 없는 마을 사람들 (식당 손님 그림을 같이 쓴다)
	{"id": "guest_fisher", "name": "낚시꾼", "trips": [
			{"hours": [5 * 60 + 30, 13 * 60], "nodes": ["d_bus", "h1", "n1", "d_breakwater"]},
			{"hours": [14 * 60, 20 * 60], "nodes": ["d_breakwater", "n1", "h0", "st_w", "d_tackle"]},
			{"hours": [21 * 60, 23 * 60], "nodes": ["d_bus", "h1", "n1", "d_breakwater"], "night": ["낮엔 꽝이었는데 밤엔 다를 거예요.", "막차 놓쳤어요. 이왕 이렇게 된 거 밤낚시죠."]}],
		"lines": ["첫차 타고 왔는데 벌써 자리가 없네요.", "여기 볼락이 그렇게 잘 나온다면서요?", "오늘은 꽝이에요. 그래도 바다 봤으니 됐죠."]},
	{"id": "guest_haenyeo", "name": "해녀 할머니", "trips": [
			{"hours": [7 * 60, 13 * 60], "nodes": ["ring_nw", "ring_s", "d_beach", "rk2"]},
			{"hours": [13 * 60, 18 * 60], "nodes": ["d_beach", "ring_s", "hs4", "st_m", "st_e", "d_market"]}],
		"lines": ["물질은 욕심내면 못 써. 숨만큼만 하는 거여.", "물 빠지면 갯벌에 가 봐. 조개가 물총을 찍찍 쏘더라.", "오늘 물속이 참 맑더라."]},
	{"id": "guest_office", "name": "읍내 직장인", "trips": [
			{"hours": [7 * 60, 9 * 60], "nodes": ["ring_w", "st_w2", "st_e", "d_bus"]},
			{"hours": [12 * 60, 14 * 60], "nodes": ["d_hall", "d_diner"]},
			{"hours": [18 * 60, 21 * 60], "nodes": ["d_bus", "st_e", "st_w2", "ring_w"]}],
		"lines": ["버스 놓치면 한 시간을 기다려야 해요.", "퇴근하고 바다 냄새 맡으면 좀 살 것 같아요.", "저녁은 사장님 가게에서 먹을까 봐요."]},
	{"id": "guest_student", "name": "읍내 고등학생", "trips": [
			{"hours": [7 * 60, 8 * 60 + 30], "nodes": ["hm1", "hs4", "st_m", "st_e", "d_bus"]},
			{"hours": [16 * 60 + 30, 20 * 60], "nodes": ["d_bus", "st_e", "d_store", "st_m", "hs4", "hm1"]}],
		"lines": ["학교가 읍내라서 맨날 버스 타요.", "경자상회 아이스크림이 제일 싸요.", "시험 끝나면 저도 낚시해 볼래요."]},
	{"id": "guest_tourist", "name": "여행객", "needs": ["first_guest_done"], "trips": [
			{"hours": [9 * 60, 13 * 60], "nodes": ["d_bus", "h1", "n1", "d_lookout"]},
			{"hours": [13 * 60, 19 * 60], "nodes": ["d_lookout", "n1", "h0", "st_w", "st_m", "hs4", "ring_s", "d_beach"]},
			{"hours": [21 * 60, 23 * 60], "nodes": ["d_guesthouse", "n1", "h0", "st_w"], "night": ["도시에선 이런 별 못 봐요.", "가게 불빛이 바다에 비쳐서 예뻤어요."]}],
		"lines": ["전망대에서 본 바다가 정말 예뻤어요.", "이 마을은 지도에도 잘 안 나오던데요.", "여기 맛있는 집 있어요? 생선구이 먹고 싶어요."]},
]


## 걸음과 이동이 맞는 그림 넘기기 빠르기 (11-26: 예전엔 다리가 이동보다 세 배쯤 빨라 미끄러지듯 보였다).
## 옆걸음 4칸이 두 걸음, 한 걸음 폭은 키의 STRIDE배. speed_px: 1초에 가는 화면 px, body_h: 키 px
const STRIDE := 0.32
static func step_fps(speed_px: float, body_h: float) -> float:
	return clampf(4.0 * speed_px / maxf(2.0 * STRIDE * body_h, 1.0), 2.0, 8.0)


## 지금 시각에 나와 있는 주민들 (지금 일과가 있고 needs가 켜진 사람)
static func active(minutes: int, flags := {}) -> Array:
	return LIST.filter(func(w): return not trip_at(w, minutes).is_empty() \
		and (w.get("needs", []) as Array).all(func(f): return flags.get(f, false)))


static func get_walker(id: String) -> Dictionary:
	for w in LIST:
		if w.id == id:
			return w
	return {}


## 그 시각의 일과. 집이나 가게 안에 있으면 {}
static func trip_at(w: Dictionary, minutes: int) -> Dictionary:
	for t in w.get("trips", []):
		if minutes >= int(t.hours[0]) and minutes < int(t.hours[1]):
			return t
	return {}


## 그 시각에 할 말. 밤 산책(night)이 있으면 밤에 맞는 말을 한다
static func lines_at(w: Dictionary, minutes: int) -> Array:
	return trip_at(w, minutes).get("night", w.lines)


## 밤 산책에서 이웃과 인사 (12-22 영업 뒤 마을 둘러보기). 이름 있는 이웃은 하룻밤에 한 번 정이 1 쌓인다. 쌓였으면 true
static func night_greet(gs: Object, id: String, who: String) -> bool:
	if who.is_empty() or not trip_at(get_walker(id), gs.time_minutes).has("night") or int(gs.flags.get("night_met_" + id, 0)) == int(gs.day):
		return false
	gs.flags["night_met_" + id] = int(gs.day)
	Places._add_friend(gs, who, 1)
	return true


## 일과의 길: 갈림점 이름들
static func trip_nodes(trip: Dictionary) -> Array:
	var stops: Array = trip.nodes
	var out: Array = [stops[0]]
	for i in range(1, stops.size()):
		out.append_array(Locations.road_path(stops[i - 1], stops[i]).slice(1))
	return out


## 일과의 길: 지도 너비를 1로 본 좌표 (세로도 너비로 나눈다. 그래야 가로 길과 세로 길의 걷는 빠르기가 같다)
static func trip_path(trip: Dictionary) -> Array:
	return trip_nodes(trip).map(func(n): return (Locations.ROAD_NODES[n] as Vector2) / Locations.MAP_PX.x)


## 길 두 끝이 건물 문 앞인지 [시작, 끝]
static func trip_doors(trip: Dictionary) -> Array:
	return [trip.nodes[0] in INDOOR, trip.nodes[trip.nodes.size() - 1] in INDOOR]


static func path_length(path: Array) -> float:
	var l := 0.0
	for i in range(1, path.size()):
		l += (path[i] as Vector2).distance_to(path[i - 1])
	return l


## 꺾은선 위 거리 d 지점과 그 구간 방향
static func point_on(path: Array, d: float) -> Array:
	for i in range(1, path.size()):
		var a: Vector2 = path[i - 1]
		var b: Vector2 = path[i]
		var seg := a.distance_to(b)
		if d <= seg or i == path.size() - 1:
			return [a.lerp(b, clampf(d / maxf(seg, 0.0001), 0.0, 1.0)), (b - a).normalized()]
		d -= seg
	return [path[0], Vector2.RIGHT]


## t초 때의 자리: {pos, dir(걷는 방향, 서 있으면 ZERO), alpha(건물 안이면 0)}. offset으로 주민마다 출발을 엇갈린다
## doors: 길 [시작, 끝]이 건물 문 앞인지. 문이면 더 오래 머물고 그동안 보이지 않는다
static func pose(path: Array, t: float, offset := 0.0, doors := [false, false]) -> Dictionary:
	var l := path_length(path)
	var walk := l / SPEED
	var rest_a := INDOOR_PAUSE if doors[0] else PAUSE
	var rest_b := INDOOR_PAUSE if doors[1] else PAUSE
	var cycle := 2.0 * walk + rest_a + rest_b
	var c := fposmod(t + offset * cycle, cycle)
	if c < walk:
		var p: Array = point_on(path, c * SPEED)
		return {"pos": p[0], "dir": p[1], "alpha": 1.0}
	c -= walk
	if c < rest_b:
		return {"pos": path[path.size() - 1], "dir": Vector2.ZERO, "alpha": _door_alpha(c, rest_b) if doors[1] else 1.0}
	c -= rest_b
	if c < walk:
		var p2: Array = point_on(path, l - c * SPEED)
		return {"pos": p2[0], "dir": -(p2[1] as Vector2), "alpha": 1.0}
	c -= walk
	return {"pos": path[0], "dir": Vector2.ZERO, "alpha": _door_alpha(c, rest_a) if doors[0] else 1.0}


## 문 앞에서 흐려지며 들어가고, 나올 때 다시 또렷해진다
static func _door_alpha(c: float, rest: float) -> float:
	return clampf(maxf(1.0 - c / FADE, 1.0 - (rest - c) / FADE), 0.0, 1.0)


## 방향과 시간 → 걷기 시트 칸 (0부터)과 좌우 뒤집기. 서 있으면 앞모습 첫 칸
## fps: 걸음 그림 넘기는 빠르기. 0이면 STEP_FPS. 지도는 걷는 빠르기와 키로 맞춰 넣는다 (step_fps)
static func frame(dir: Vector2, t: float, fps := 0.0) -> Array:
	var step := int(t * (fps if fps > 0.0 else STEP_FPS))
	if dir == Vector2.ZERO:
		return [0, false]
	if absf(dir.x) >= absf(dir.y):
		return [4 + step % 4, dir.x < 0.0]
	if dir.y < 0.0:
		return [2 + step % 2, false]
	return [step % 2, false]
