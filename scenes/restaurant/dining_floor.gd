class_name DiningFloor
extends Control
## 저녁 영업 판 (규칙은 DiningLogic). 2026-11-16 다시 짬.
## 사용자: "한 사람은 주방에서 계속 요리하고 다른 한 사람은 서빙만", "주인공은 낚시, 서빙. 요리는 다른 인물이 전담".
##   주방: 요리사 세라가 오른쪽 벽 화구 옆에서 굽는다. 익는 정도는 위쪽 주문표 막대로 보인다.
##   홀: 앉은 손님의 "주문" 말풍선을 눌러 주문을 받고(받는 순서가 굽는 순서), 완성 접시를 눌러 그 손님에게 갖다준다.
##   알바(StaffDB)는 역할마다 알아서 돕는다: 서빙 여울, 안내 지우(문 앞), 주문 태민, 주방 보조 은비(세라 옆), 정리 봉희.
##   2026-12-01 재미 개편: 빨리감기를 없애고 몰림, 주문 받기, 오늘 목표 별 셋, 하트 잇기 칩을 넣었다.
##   조이스틱 없이 누르기만 하고, 사람은 정해진 길로만 걷는다.
## 그림: 식당 4안 (2026-11-18, Shop4). 빈 바탕 shop4/bg_night 위에 주방 장비, 카운터, 스툴, 테이블, 소품을 낱장으로 얹는다. 손님 SD sd_guest/<id>_*.png
##   (앉은 그림 seat_back, seat_side, seat_front), 주인공 sd/walk·serve_walk, 알바 staff/*, 요리 dish/<recipe>.png, 생선 fish_<id>.png
## 물건과 손님은 한 층(_people)에서 key 순서로 그린다 (Shop4Prop). 뒷모습 손님이 앉은 스툴 아랫부분과 칸막이 테이블 아랫부분은 손님 위에 한 번 더 덮는다.
## 가게 꾸미기(ShopDecor)는 4안 빈자리에 간판, 줄전구, 바 위 소품, 벽 장식, 화분을 얹는다 (의자는 편안함만).
## 2026-12-03 전면 개편 (사용자: 세라는 엉뚱한 데서 요리하고 생선만 왔다갔다한다):
##   세라는 오른쪽 벽 화구 왼쪽에 서서 화구를 보고(옆모습 시트 sera_sd_cook_side) 요리한다. 화구 위엔 요리법 도구만.
##   다 되면 세라가 접시에 담아 쟁반에 받쳐 들고(sera_sd_serve_walk) 카운터 모서리 픽업대까지 걸어가 내놓는다 (12-04).
##   생선 아이콘 말풍선은 없앴다. 세라가 들고 오는 접시도 세라나 손님을 누르면 주인공이 픽업대 앞에서 받는다.
##   주문은 위쪽 주문표 줄에 요리 그림 쪽지로 꽂히고 익는 막대가 찬다. 픽업대 접시는 한 번 누르면 주인공이
##   픽업대 앞까지 걸어가 들고 그 손님에게 간다. 다 먹고 간 자리엔 빈 그릇과 동전이 남고, 눌러서 걷고 치운다.
## 끝나면 finished(결과)를 보낸다 (장부가 그대로 쓴다).

signal finished(result: Dictionary)

const BG := "shop4/bg_night"
const BG_SIZE := Vector2(982, 1602)
## 사람 키 (바탕 px, 발끝에서 머리끝). 주인공, 세라, 여울, 걷는 손님이 모두 같다 (11-24 사용자: 너무 크다, 식당 구조에 맞게, 손님도 같은 크기).
## 앉은 손님 머리 크기(시트 182px × SEAT_K)와 서 있는 사람 머리 크기가 비슷해지는 값이다
const BODY := 170.0
var char_h: float: # 화면 px
	get:
		return bg_px(BODY)
## 걷기 시트는 칸 위 여백이 커서 이만큼 키워 그린다 (GuestSD.WALK_SCALE과 같은 값)
const SHEET_WALK_SCALE := 1.2
## 주인공 걷기 시트 한 칸 높이. 시트 안 몸이 칸의 66%라 여울, 세라(몸 키 약 195px)와 같은 키가 되게 크게 그린다
var player_h: float:
	get:
		return char_h * 1.502
## 주인공 서기 시트 3칸 (걷기 시트와 같은 칸 높이, 발 높이). 없으면 걷기 시트의 STAND_CELL
const STAND_SHEET := "sd/stand"
## 서 있을 때 쓰는 걷기 시트 칸. 0번은 앞으로 한 발을 든 칸이라 늘 한 발을 들고 서 있는 것처럼 보였다 (11-19 사용자). 1번은 두 발이 땅에 닿는다
const STAND_CELL := 1
## 앉은 시트 px → 배경 px (그림 세션 확인 그림의 K. 바른 자세 시트를 이 배율로 놓으면 의자 크기와 맞는다)
const SEAT_K := 0.44 # 12-22 0.46에서 줄임: 앉은 손님 머리가 서 있는 직원보다 커 보였다
const GUEST_WALK := 0.93 # 걷는 손님 키 (BODY 대비). 앉았을 때와 머리 크기가 같아지는 값
## 시트 칸 아래 빈 여백 (칸 높이 비율). 발끝이 자리에 닿게 이만큼 내려 그린다
const FOOT := {"sd/walk": 0.146, "sd/stand": 0.146, "sd/serve_walk": 0.146, "staff/yeoul_sd_walk": 0.098, "staff/yeoul_sd_react": 0.012, "staff/sera_sd_react": 0.031,
	# 새 알바 넷 (12-01 그림 세션, 시트에서 잰 발밑 빈 여백)
	"staff/taemin_sd_walk": 0.097, "staff/taemin_sd_react": 0.013, "staff/taemin_sd_work": 0.033,
	"staff/eunbi_sd_walk": 0.095, "staff/eunbi_sd_react": 0.013, "staff/eunbi_sd_work": 0.033,
	"staff/bonghui_sd_walk": 0.097, "staff/bonghui_sd_react": 0.013, "staff/bonghui_sd_work": 0.035,
	"staff/jiwoo_sd_walk": 0.097, "staff/jiwoo_sd_react": 0.013, "staff/jiwoo_sd_work": 0.033}
const SEAT_LIFT := 30.0 # 앉은 그림이 없어 서 있는 그림으로 대신할 때 발을 자리보다 이만큼 위에
const DISH := 44.0
const NIGHT_DIM := Color(0.85, 0.85, 0.85)
## 화구 고리 (오른쪽 벽 옆모습 화구 둘 위, 누르는 자리)
## 화구 위 조리 도구 (코지 cook_tool2 그림, 11-24). 요리 갈래(SpecialGuest.style_of)마다 하나
const COOK_TOOLS := {"grill": "cook_tool2/grill", "fry": "cook_tool2/fryer", "soup": "cook_tool2/stockpot", "braise": "cook_tool2/wok", "raw": "cook_tool2/board"}
## 세라 요리법별 조리 시트 (4칸 한 줄. 손에 든 도구만 그려져 있다). 조림은 프라이팬 흔드는 v2 시트를 그대로 쓴다
const SERA_STYLE_SHEETS := {"grill": "staff/sera_sd_cook_grill", "soup": "staff/sera_sd_cook_soup", "fry": "staff/sera_sd_cook_fry", "raw": "staff/sera_sd_cook_raw"}
const COOK_TOOL_W := 58.0
const COOK_TOOL_BG := 70.0 # 화구 위 도구 폭 (바탕 px)
const COOK_TOOL_SINK := 14.0 # 도구 바닥을 화구 자리보다 이만큼 아래에 (바탕 px)
var _tool_cache := {}


func _tool_tex(style: String) -> Texture2D:
	if not _tool_cache.has(style):
		_tool_cache[style] = _load_art(COOK_TOOLS.get(style, COOK_TOOLS.grill))
	return _tool_cache[style]


## 굽는 중 말풍선 (요리사 머리 위, 한 줄에 생선 하나와 익는 막대)
const BUBBLE_W := 176.0
const BUBBLE_ROW_H := 46.0
const BUBBLE_GAP := 6.0
## 쟁반 자리 (시트에서 쟁반의 회색 금속 부분을 찾아 잰 값). 칸마다 [가로: 칸 가운데에서 칸 폭 비율, 쟁반 윗면: 칸 높이 비율, 쟁반 폭: 칸 폭 비율].
## 빈 배열은 쟁반이 몸에 가려 안 보이는 칸(뒷모습)
const TRAY := {
	"sd/serve_walk": [[0.037, 0.562, 0.41], [0.039, 0.562, 0.41], [], [], [0.268, 0.537, 0.43], [0.231, 0.537, 0.47], [0.245, 0.537, 0.47], [0.247, 0.54, 0.43]],
	"staff/yeoul_sd_walk": [[0.059, 0.537, 0.55], [0.051, 0.536, 0.55], [], [], [0.331, 0.537, 0.33], [0.327, 0.537, 0.34], [0.352, 0.532, 0.29], [0.264, 0.539, 0.39]],
	"staff/yeoul_sd_react": [[], [0.12, 0.558, 0.5], []],
	"sd/stand": [[], [0.0, 0.545, 0.38], []],
}

var logic := DiningLogic.new()
## 잔동작 (IdleFidget, 11-26): 주인공, 세라, 서빙 알바, 앉은 손님이 몇 초에 한 번 각자 다른 동작을 한다
var _fid_player := IdleFidget.new(11, ["breath", "look", "hop", "sway"], Vector2(4.5, 9.0))
var _fid_sera := IdleFidget.new(22, ["look", "hop", "sway"], Vector2(5.0, 10.0))
var _fid_guests := {} # 손님 index → IdleFidget
var _guests := {} # guest index → GuestSD
var _faces := {} # 손님 이름 → 그림 id
var _staff := {} # 역할 → StaffDB 정보
var _dish_tex := {} # guest index → Texture2D
var _fish_tex := {} # fish id → Texture2D
var _pops: Array = [] # {t, p, text, color, heart}
var _t := 0.0
var _done := false
var _bg_tex: Texture2D
var _decor_layer: Control # 바, 의자, 장식 (손님 뒤)
var _people: Control # 손님과 가구 덮개 (y 순서로 그린다)
var _props: Array = [] # 4안 물건과 덮개 (Shop4Prop)
var night := true # 저녁 영업. 밤 바탕과 밤 색
var _draw_layer: Control # 사람, 화구, 접시, 말풍선 (손님 앞)
var _decor := [] # [{pos, tex, kind}]
var _taught_order := false # 처음 주문 말풍선이 뜨면 "눌러서 주문 받기" 안내
var _taught_take := false
var _taught_clear := false
var _taught_water := false
var _taught_tray := false
var _seat_dish := {} # 자리 → 먹고 간 요리 그림 (빈 그릇 표시)
const PLATES := ["decor/plate_dirty_fish", "decor/plate_dirty", "decor/plate_dirty_rice"]
var _plates := {}
var _coin_tex: Texture2D = null


## 빈 그릇 자리: 그 손님 앞 바, 선반, 테이블 위. 화면 좌표, 그릇 아래쪽 근처
func _plate_pos(seat: int) -> Vector2:
	return to_screen(DiningLogic.PLATE_SPOTS[seat])


## 빈 그릇 그림 (자리마다 정해진 하나)
func _plate_tex(seat: int) -> Texture2D:
	var id: String = PLATES[seat % PLATES.size()]
	if not _plates.has(id):
		_plates[id] = _load_art(id)
	return _plates[id]
## 요리사 세라 (12-04): 오른쪽 벽 화구 옆에서 옆모습으로 요리하고, 다 되면 담아서(옆모습 6·7번 칸)
## 쟁반에 받쳐 들고 카운터 모서리 픽업대 뒤까지 걸어가 내놓고 돌아온다 (DiningLogic.sera_*).
## 쟁반 든 걷기 시트가 없으면 걷기 시트에 접시를 손 높이로 얹어 그린다
const SERA_REACT_T := 0.9
const SERA_PLATE_T := DiningLogic.SERA_PLATE # 담는 시간
var _sera_react := 0.0
var _sera_react_cell := 0
var _sera_plate := 0.0
var _sera_node: Control # 세라는 손님, 가구와 한 층(_people)에서 카운터 뒤에 그린다
## 세라 옆모습 요리 시트 (4열 2줄, 오른쪽을 봄): 0 석쇠 집게, 1 팬 흔들기, 2 국자, 3 튀김 건지기, 4 회 썰기, 5 소금, 6 담기, 7 접시 들고 돌아서기
const SERA_SIDE := "staff/sera_sd_cook_side"
const SIDE_CELL := {"grill": 0, "braise": 1, "soup": 2, "fry": 3, "raw": 4}
## 세라 쟁반 든 걷기 시트 (걷기 v2와 같은 4열 2줄: 앞 2, 뒤 2, 오른쪽 옆 4)
const SERA_CARRY := "staff/sera_sd_serve_walk"
const SERA_KEY := 18.9
## 세라 걷기 칸별 접시 자리 (_draw_sera_walk). 쟁반 시트는 그림에서 잰 값, 걷기 v2는 손 높이 어림값
const SERA_TRAY_HANDS := [[0.0, 0.5, 0.42], [0.0, 0.5, 0.42], [], [], [0.2, 0.5, 0.42], [0.2, 0.5, 0.42], [0.2, 0.5, 0.42], [0.2, 0.5, 0.42]]
const SERA_TRAY := {"staff/sera_sd_serve_walk": [[0.006, 0.441, 0.214], [0.01, 0.446, 0.213], [], [], [0.156, 0.471, 0.218], [0.155, 0.466, 0.215], [0.167, 0.469, 0.223], [0.16, 0.466, 0.224]]}
var _started := false # start 전(prepare)에는 시간이 흐르지 않는다


## 문 열기 전 (대사가 나오는 동안): 바, 의자, 요리사만 보인다
func prepare() -> void:
	logic.apply_staff(StaffDB.crew(GameState.staff, GameState.staff_days))
	logic.place_staff()
	_staff.clear()
	for role in GameState.staff:
		_staff[role] = StaffDB.get_staff(GameState.staff[role])
	_load_decor()
	show()


func start(day: int, inventory: Array) -> void:
	logic.fry = GameState.flags.has("recipe_fish_fry")
	logic.menu = Menu.menu_list(GameState.flags)
	logic.seafood = GameState.seafood # 새 메뉴 재료는 GameState에서 바로 빠진다
	logic.today = GameState.day
	# 영업 전 메뉴판 (ServicePlan): 생선마다 요리, 오늘 올 단골
	var plan := ServicePlan.plan_of(GameState)
	logic.plan = plan
	logic.flags = GameState.flags
	logic.patience_mult = 1.0
	logic.regular_names = ServicePlan.regulars(GameState)
	logic.more_guests = DiningLogic.guests_of_grade(ShopGrade.current(GameState)) # 등급이 오르면 저녁 손님도 는다
	logic.setup(day, inventory, DayFlow.GUESTS, Bus.visitors(GameState.reputation, day, GameState.flags) + PetDB.extra_guests(GameState))
	logic.place_staff()
	logic.seat_bonus = ShopDecor.seat_comfort(GameState.shop_decor)
	_staff.clear()
	for role in GameState.staff:
		_staff[role] = StaffDB.get_staff(GameState.staff[role])
	logic.pantry = GameState.produce # 요리 재료는 GameState에서 바로 빠진다
	logic.reserve = Pantry.reserve_for(GameState)
	KitchenDB.apply(logic, GameState.kitchen)
	PetDB.apply_service(logic, GameState) # 수달이 있으면 굽는 시간이 준다
	logic.apply_staff(StaffDB.crew(GameState.staff, GameState.staff_days)) # 장비 뒤에 (참을성, 굽는 시간에 곱한다)
	logic.place_staff()
	_load_decor()
	_started = true
	var names := {}
	for s in logic.schedule:
		names[s.name] = true
	var i := 0
	for n in names:
		_faces[n] = GuestSD.face_for(n, i)
		i += 1
	show()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ArtSlot.has_art(BG):
		_bg_tex = load(ArtSlot.art_path(BG))
	_decor_layer = Control.new()
	_decor_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_decor_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decor_layer.draw.connect(_draw_decor)
	add_child(_decor_layer)
	_people = Control.new()
	_people.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_people)
	if _bg_tex:
		_build_shop4()
	_build_kitchen()
	_coin_tex = _load_art("icon_coin")
	_draw_layer = Control.new()
	_draw_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_layer.draw.connect(_draw_floor)
	add_child(_draw_layer)
	hide()


## 4안 물건을 모두 놓는다 (Shop4). 손님과 함께 _place_guests가 key 순서로 줄 세운다
func _build_shop4() -> void:
	var dim := Shop4.NIGHT_TINT if night else Color.WHITE
	for it in Shop4.ITEMS:
		var tex := _load_art(Shop4.path(it[0], night, it[7], GameState.kitchen))
		if tex:
			_add_prop(tex, Shop4.rect_of(it, tex.get_size()), it[4], Color.WHITE if it[6] else dim)
	var stools := []
	for st in Shop4.STOOLS:
		var tex := _load_art(Shop4.DIR + "hall_old_stool_" + st[0])
		stools.append(tex)
		if tex:
			_add_prop(tex, Shop4.stool_rect(st), st[3], dim)
	# 뒷모습 손님 앞에 스툴 아랫부분을 다시 덮는다
	for seat in Shop4.SEAT_STOOL.size():
		var si: int = Shop4.SEAT_STOOL[seat]
		if si >= 0 and stools[si]:
			_add_prop(stools[si], Shop4.stool_rect(Shop4.STOOLS[si]), Shop4.SEAT_KEY[seat] + 0.01, dim, Shop4.stool_cover(Shop4.STOOLS[si]))
	# 칸막이 손님 앞에 2인 테이블 아랫부분
	for it in Shop4.ITEMS:
		if it[0] == "hall_table_2":
			var tex := _load_art(Shop4.path(it[0], night, false))
			if tex:
				var r := Shop4.rect_of(it, tex.get_size())
				_add_prop(tex, r, Shop4.SEAT_KEY[14] + 0.01, dim, [PackedVector2Array([Vector2(r.position.x, Shop4.BOOTH_CUT),
					Vector2(r.end.x, Shop4.BOOTH_CUT), r.end, Vector2(r.position.x, r.end.y)])])
	# 앞벽 들보 (아래쪽 스툴 다리가 들보 뒤로)
	var bm := Shop4.BEAM
	_add_prop(_bg_tex, Rect2(Vector2.ZERO, Shop4.SIZE), Shop4.BEAM_KEY, Color.WHITE,
		[PackedVector2Array([bm.position, Vector2(bm.end.x, bm.position.y), bm.end, Vector2(bm.position.x, bm.end.y)])])


## 세라: 손님, 가구와 한 층에 놓는다
func _build_kitchen() -> void:
	_sera_node = Control.new()
	_sera_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sera_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sera_node.draw.connect(func(): _draw_cook(_sera_node))
	_people.add_child(_sera_node)

## 4안 꾸미기: 간판, 줄전구, 바 위 소품, 벽 장식, 화분을 4안 빈자리에 얹는다 (ShopDecor.EXTRA_SLOTS의 key 순서로 손님과 함께)
var _decor_props: Array = []
func _load_decor4() -> void:
	for p in _decor_props:
		_props.erase(p)
		p.queue_free()
	_decor_props.clear()
	var dim := Shop4.NIGHT_TINT if night else Color.WHITE
	for sl in ShopDecor.slots():
		if not ShopDecor.DRAWN_KINDS.has(sl.kind) or not sl.has("key"):
			continue
		var art := ShopDecor.art_of(ShopDecor.item_in(GameState.shop_decor, sl.id))
		var tex := _load_art(art) if not art.is_empty() else null
		if tex == null:
			continue
		var glow: bool = ShopDecor.DRAW.get(sl.kind, {}).get("glow", false)
		_add_prop(tex, ShopDecor.draw_rect(sl, tex.get_size()), sl.key, Color.WHITE if glow else dim)
		_decor_props.append(_props[-1])


func _add_prop(tex: Texture2D, r: Rect2, key: float, tint: Color, polys: Array = []) -> void:
	var p := Shop4Prop.new()
	p.dining = self
	p.tex = tex
	p.rect = r
	p.key = key
	p.tint = tint
	p.polys = polys
	_people.add_child(p)
	_props.append(p)


func _load_art(id: String) -> Texture2D:
	return load(ArtSlot.art_path(id)) if ArtSlot.has_art(id) else null


## 배경 그림 비율 → 화면 좌표. 배경은 비율 그대로 화면 안에 다 들어오게(폭에 맞춤) 가운데 놓는다.
## 예전엔 화면을 덮게 키워서 세로가 긴 폰에서 양옆 자리와 화구가 잘렸다 (11-19 사용자). 남는 위아래는 어두운 바탕
func floor_rect() -> Rect2:
	var k := minf(size.x / BG_SIZE.x, size.y / BG_SIZE.y)
	var s := BG_SIZE * k
	return Rect2((size - s) / 2.0, s)


func to_screen(p: Vector2) -> Vector2:
	var r := floor_rect()
	return r.position + p * r.size


## 배경 그림 px → 화면 px
func bg_px(v: float) -> float:
	return v * floor_rect().size.x / BG_SIZE.x


# ─── 가구 ───────────────────────────────────────────

func _load_decor() -> void:
	_decor.clear()
	if not _props.is_empty():
		_load_decor4()
		_decor_layer.queue_redraw()
		return
	for sl in ShopDecor.slots():
		if not ShopDecor.DRAWN_KINDS.has(sl.kind):
			continue # 3안 바탕에 이미 그려진 가구
		var art := ShopDecor.art_of(ShopDecor.item_in(GameState.shop_decor, sl.id))
		var tex := _load_art(art) if not art.is_empty() else null
		if tex:
			_decor.append({"pos": sl.pos, "tex": tex, "kind": sl.kind, "slot": sl,
				"native": ShopDecor.item(ShopDecor.item_in(GameState.shop_decor, sl.id)).get("native", false)})
	_decor_layer.queue_redraw()


## 바, 의자, 장식. 바는 배경 크기 캔버스라 그대로 덮는다. 불빛 말고는 밤 밝기로 조금 누른다
func _draw_decor() -> void:
	_draw_decor_items(_decor_layer, false)


## 가구 그리기. front면 화구, 도구처럼 조리대 위에 놓이는 것만 (요리사 앞)
func _draw_decor_items(ci: Control, front: bool) -> void:
	for d in _decor:
		var tex: Texture2D = d.tex
		var spec: Dictionary = ShopDecor.DRAW.get(d.kind, {"h": 100.0})
		if spec.get("front", false) != front:
			continue
		var col := Color.WHITE if spec.get("glow", false) else NIGHT_DIM
		if spec.get("canvas", false):
			ci.draw_texture_rect(tex, floor_rect(), false, col)
			continue
		var w: float
		var h: float
		var sl: Dictionary = d.slot
		if d.native:
			w = bg_px(tex.get_width())
			h = bg_px(tex.get_height())
		elif sl.has("box"):
			var k := minf(sl.box.x / tex.get_width(), sl.box.y / tex.get_height())
			w = bg_px(tex.get_width() * k)
			h = bg_px(tex.get_height() * k)
		elif sl.has("lamp_h"):
			h = bg_px(sl.lamp_h)
			w = h * tex.get_width() / float(tex.get_height())
		elif spec.has("w"):
			w = bg_px(spec.w)
			h = w * tex.get_height() / float(tex.get_width())
		else:
			h = bg_px(spec.get("h", 100.0))
			w = h * tex.get_width() / float(tex.get_height())
		var at := to_screen(d.pos)
		if spec.get("center", false):
			at.y += h / 2.0
		ci.draw_texture_rect(tex, Rect2(at.x - w / 2.0, at.y - h, w, h), false, col)


# ─── 누르기 ─────────────────────────────────────────

func _gui_input_pos(p: Vector2) -> bool:
	if dock_rect().has_point(p):
		_tap_dock(p)
		return true
	# 픽업대 접시: 가장 가까운 것을 고른다 (다시 누르면 내려놓는다)
	var best := -1
	for i in logic.pass_dishes.size():
		var d := p.distance_to(_pass_pos(i))
		if d <= DISH * 0.9 and (best < 0 or d < p.distance_to(_pass_pos(best))):
			best = i
	if best >= 0:
		# 한 번 누르면 그 접시를 시킨 손님에게 (주인공이 픽업대 앞까지 가서 들고 간다)
		var gd: int = logic.pass_dishes[best]
		if logic._dish_reserved(gd):
			_pop(_pass_pos(best) + Vector2(0, -DISH), "벌써 나르는 중이에요", UiKit.FOAM, false)
		elif logic._task_count() >= DiningLogic.MAX_TASKS:
			_pop(_pass_pos(best) + Vector2(0, -DISH), "지금 맡은 일이 많아요", UiKit.PINK, false)
		elif logic.take(best):
			_taught_take = true
		return true
	# 세라가 들고 오는 접시: 세라를 누르면 픽업대 앞에 가서 받는다
	if logic.sera_dish >= 0 and p.distance_to(to_screen(logic.sera_pos) + Vector2(0, -sera_body_h * 0.5)) < maxf(sera_body_h * 0.6, 48.0):
		_take_coming(to_screen(logic.sera_pos) + Vector2(0, -sera_body_h - 10.0))
		return true
	var gi := _guest_at(p)
	# 빈 그릇과 손님이 붙어 있으면 더 가까운 쪽 (12-22: 그릇을 눌러도 옆 손님이 눌렸다)
	var near := _dirty_at(p)
	if gi >= 0 and near >= 0 and p.distance_to(_plate_pos(near)) < _guest_dist(p, gi):
		gi = -1
	# 주문을 기다리는 손님: 접시를 들고 있어도 먼저 주문을 받으러 간다
	if gi >= 0 and logic.wants_order(gi):
		match logic.order_at(gi):
			"ok":
				_taught_order = true
			"going":
				_pop(_bubble_pos(gi) + Vector2(0, -30), "주문을 받으러 가는 중이에요", UiKit.FOAM, false)
			"full":
				_pop(_bubble_pos(gi) + Vector2(0, -30), "지금 맡은 일이 많아요", UiKit.PINK, false)
		return true
	# 고른 접시가 있으면 갖다준다
	if gi >= 0 and logic.selected >= 0:
		match logic.deliver_to(gi):
			"ok":
				_taught_take = true
			"wrong":
				_pop(_bubble_pos(gi) + Vector2(0, -30), "다른 요리를 시켰어요", UiKit.PINK, false)
			"full":
				_pop(_bubble_pos(gi) + Vector2(0, -30), "지금 맡은 일이 많아요", UiKit.PINK, false)
		return true
	var seat := _dirty_at(p)
	if seat >= 0:
		if logic.clear_seat(seat):
			_taught_clear = true
		elif not logic._seat_reserved(seat):
			_pop(_seat_bubble(seat) + Vector2(0, -30), "지금 맡은 일이 많아요", UiKit.PINK, false)
		return true
	if gi >= 0:
		# 그 손님 접시가 픽업대에 나와 있으면 바로 나른다
		var pi := logic.pass_dishes.find(gi)
		if pi >= 0 and not logic._dish_reserved(gi):
			if logic.take(pi):
				_taught_take = true
			else:
				_pop(_bubble_pos(gi) + Vector2(0, -30), "지금 맡은 일이 많아요", UiKit.PINK, false)
		elif logic._dish_reserved(gi):
			_pop(_bubble_pos(gi) + Vector2(0, -30), "가져가는 중이에요", UiKit.FOAM, false)
		elif logic.sera_dish == gi:
			_take_coming(_bubble_pos(gi) + Vector2(0, -30))
		else:
			match logic.water_at(gi):
				"ok":
					_taught_water = true
				"going":
					_pop(_bubble_pos(gi) + Vector2(0, -30), "물을 가져가는 중이에요", UiKit.FOAM, false)
				"full":
					_pop(_bubble_pos(gi) + Vector2(0, -30), "지금 맡은 일이 많아요", UiKit.PINK, false)
				_:
					_pop(_bubble_pos(gi) + Vector2(0, -30), "세라가 만드는 중이에요", UiKit.FOAM, false)
		return true
	return false


## 누른 곳의 앉은 손님 (말풍선이나 몸)
func _guest_at(p: Vector2) -> int:
	var best := -1
	var best_d := 70.0
	for gi in logic.guests.size():
		if logic.guests[gi].state != DiningLogic.GuestState.SEATED:
			continue
		var d := _guest_dist(p, gi)
		if d < best_d:
			best_d = d
			best = gi
	return best


## 누른 곳에서 그 손님(말풍선이나 몸)까지
func _guest_dist(p: Vector2, gi: int) -> float:
	var body := _seat_screen(gi) - Vector2(0, _head_h(gi) * 0.5)
	return minf(p.distance_to(_bubble_pos(gi)) * 0.8, p.distance_to(body))


## 누른 곳의 빈 그릇 자리
func _dirty_at(p: Vector2) -> int:
	var best := -1
	var best_d := 60.0
	for seat in logic.dirty:
		# 그릇이 먼저, 빈 자리(의자 위)는 조금 덜 (12-22: 처음 걸린 그릇이 아니라 가장 가까운 그릇)
		var d := minf(p.distance_to(_plate_pos(seat)), p.distance_to(to_screen(DiningLogic.SEATS[seat]) - Vector2(0, 50)) + 6.0)
		if d < best_d:
			best_d = d
			best = seat
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _done or not _started:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# 터치는 마우스 눌림으로도 들어와서 이것만 받는다 (두 번 눌리지 않게)
		if _gui_input_pos(event.position):
			get_viewport().set_input_as_handled()


## 세라가 들고 오는 접시를 미리 맡는다 (픽업대 앞에서 받는다)
func _take_coming(at: Vector2) -> void:
	match logic.take_coming():
		"ok":
			_taught_take = true
		"full":
			_pop(at, "지금 맡은 일이 많아요", UiKit.PINK, false)


## 내놓는 자리 i번 접시 화면 위치 (주방 바 왼쪽 날개 위)
func _pass_pos(i: int) -> Vector2:
	return to_screen(DiningLogic.PASS_SPOTS[i])


# ─── 진행 ───────────────────────────────────────────

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	for w in logic.walkers:
		w["bow"] = maxf(0.0, float(w.get("bow", 0.0)) - delta)
	_combo_pulse = maxf(0.0, _combo_pulse - delta)
	_focus_t = maxf(0.0, _focus_t - delta)
	_update_dock(delta)
	_update_sera(delta)
	_fid_player.update(delta)
	_fid_sera.update(delta)
	for k in _fids:
		_fids[k].update(delta)
	_host_greet = maxf(0.0, _host_greet - delta)
	for gi in _fid_guests:
		_fid_guests[gi].update(delta)
	if not special_cook.is_empty():
		special_cook.t = minf(float(special_cook.t) + delta, float(special_cook.total))
	if _started and not _done:
		logic.update(delta)
		if autoplay_react >= 0.0:
			logic.autoplay(delta, 0.35, true, autoplay_react)
		_handle_events()
		if logic.is_over():
			_done = true
			finished.emit({"served": logic.served, "missed": logic.missed + logic.angry, "sales": logic.sales,
				"best_combo": logic.best_combo, "tips": logic.tips,
				"angry": logic.angry, "sold_out": logic.turned_away, "hearts": logic.served.filter(func(e): return e.heart).size(),
				"burnt": logic.burnt, "perfect": logic.perfect, "angry_list": logic.angry_list,
				"goals": ServiceGoals.summary(logic.goals, logic), "stars": ServiceGoals.stars(logic.goals, logic)})
	for p in _pops:
		p.t += delta
	_pops = _pops.filter(func(p): return p.t < 1.4)
	_place_guests()
	_draw_layer.queue_redraw()


## 문 닫기까지 흐른 게임 시각 (18:00~21:00)
func clock_minutes() -> float:
	return DayFlow.SHOP_OPEN + (DayFlow.SHOP_CLOSE - DayFlow.SHOP_OPEN) * clampf(logic.time / DiningLogic.OPEN_SECONDS, 0.0, 1.0)


func _handle_events() -> void:
	for e in logic.events:
		match e.type:
			"arrive":
				Sound.play_sfx("door", 0.05, -6.0)
				_host_greet = 1.2
				var gi: int = e.guest
				var g: Dictionary = logic.guests[gi]
				var sd := GuestSD.new()
				var here: Array = _guests.values().map(func(o): return o.guest_id)
				sd.guest_id = GuestSD.fresh_face(g.name, _faces.get(g.name, GuestSD.TEMP_FACES[0]), here)
				sd.size = Vector2(char_h * 0.75, char_h)
				sd.body_h = char_h * GUEST_WALK
				sd.walk = "back"
				sd.flip = false
				if night:
					sd.modulate = Shop4.NIGHT_TINT # 4안 확인 그림처럼 밤에는 손님도 물건과 같은 색
				_people.add_child(sd) # 4안 물건과 함께 key 순서로 (사람과 말풍선 뒤)
				_guests[gi] = sd
				UiKit.fade_in(sd, 0.3)
				_dish_tex[gi] = _load_art(Catalog.dish_art(DiningLogic.dish_art_id(g.fish, g.get("dish", "grill"))))
				if not _fish_tex.has(g.fish):
					_fish_tex[g.fish] = _load_art("fish_" + g.fish)
			"seated":
				var gi: int = e.guest
				if _guests.has(gi):
					var sd: GuestSD = _guests[gi]
					var seat_i: int = logic.guests[gi].seat
					sd.walk = ""
					sd.seat = DiningLogic.SEAT_VIEW[seat_i]
					sd.flip = DiningLogic.SEAT_FLIP[seat_i]
					sd.seat_k = bg_px(SEAT_K)
					sd.set_pose("stand")
				Sound.play_sfx("tap", 0.05, -10.0)
			"cook":
				Sound.play_sfx("sizzle", 0.05, -12.0)
			"ready":
				Sound.play_sfx("tick", 0.05)
			"plated":
				var at := to_screen(DiningLogic.COOK_SPOT) + Vector2(0, -sera_body_h - 16.0)
				sera_plated(e.quality)
				match e.quality:
					"perfect":
						Sound.play_sfx("good", 0.05, -4.0)
						Haptics.play("catch")
						_pop(at, PERFECT_SAY.get(SpecialGuest.style_of(logic.guests[e.guest].get("dish", "grill")), "노릇노릇"), UiKit.SUN, false)
					"good":
						Sound.play_sfx("okay", 0.05, -6.0)
						_pop(at, "잘 익었어요", UiKit.FOAM, false)
					"burnt":
						Sound.play_sfx("bad", 0.0, -6.0)
						Haptics.play("lost")
						_pop(at, "조금 탔어요", UiKit.PINK, false)
			"passed":
				Sound.play_sfx("pop", 0.05, -4.0) # 픽업대에 탁
			"ordered":
				_rail.append(int(e.guest)) # 주방 레일에 받은 순서대로 걸린다
				# 주문을 받았다: 말풍선이 요리 그림으로 바뀐다. 알바가 받았으면 그 이름
				Sound.play_sfx("tick", 0.05, -6.0)
				var who := ""
				if e.get("by", "player") != "player":
					who = StaffDB.get_staff(StaffDB.in_role(GameState.staff, e.by)).get("name", "")
				# 레일에 카드가 걸리는 것으로 보이니 알바가 받았을 때만 글로 알린다
				if not who.is_empty():
					_pop(_bubble_pos(e.guest) + Vector2(0, -34), "%s 주문을 받았어요" % Josa.attach(who, "이/가"), UiKit.FOAM, false)
			"wave":
				# 몰림: 몇 명이 몰려오는지 화면 가운데 크게
				Sound.play_sfx("door", 0.0, -2.0)
				Haptics.play("tap")
				_banner = {"t": 0.0, "text": "손님이 몰려와요" if int(e.wave) > 0 else "영업을 시작해요", "sub": "손님 %d명" % int(e.count)}
			"dirty_table":
				_pop(_bubble_pos(e.guest) + Vector2(0, -34), "그릇이 그대로네요", UiKit.PINK, false)
			"combo_break":
				_pop(_bubble_pos(e.guest) + Vector2(0, 40), "하트 잇기가 끊겼어요", UiKit.INK_MUTED, false)
			"water":
				Sound.play_sfx("okay", 0.05, -8.0)
				_pop(_bubble_pos(e.guest) + Vector2(0, -30), "물 고마워요", UiKit.SKY, false)
			"tray":
				_taught_tray = true
				_pop(to_screen(logic.player) + Vector2(0, -char_h - 6.0), "두 접시 한 번에", UiKit.SUN, false)
			"priority":
				Sound.play_sfx("tap", 0.05, -4.0)
				Haptics.play("tap")
				_sera_say("이것부터 할게요")
			"take", "helper_take":
				Sound.play_sfx("tap", 0.05, -4.0)
				Haptics.play("tap")
			"served":
				var gi: int = e.guest
				Sound.play_sfx("coin", 0.08)
				Haptics.play("catch" if e.heart else "tap")
				if _guests.has(gi):
					var sd2: GuestSD = _guests[gi]
					sd2.set_pose("happy" if e.heart else "eat")
					if e.heart:
						get_tree().create_timer(1.0).timeout.connect(func():
							if is_instance_valid(sd2):
								sd2.set_pose("eat"))
				# 돈은 다 먹고 간 자리에 남고 치울 때 걷는다 (계산). 낼 때는 손님 반응만
				var say: String = "조금 탔네요" if e.quality == "burnt" else ("맛있어요" if e.heart else "잘 먹을게요")
				_pop(_bubble_pos(gi) + Vector2(0, -30), say, UiKit.CORAL if e.heart else UiKit.FOAM, e.heart)
				if int(e.combo) >= 2:
					_combo_pulse = 0.5
				# 하트를 이어 가면 세라가 한마디 (3, 5, 8번째)
				if SERA_CHEER.has(int(e.combo)):
					_sera_say(SERA_CHEER[int(e.combo)])
			"angry":
				var gi: int = e.guest
				Sound.play_sfx("bad", 0.0, -6.0)
				Haptics.play("lost")
				if _guests.has(gi):
					_guests[gi].set_pose("sad")
				# 왜 화났는지 보여 준다: 접시가 나와 있었는데 안 날랐는지, 아직 굽는 중이었는지
				var why: String = {"pass": "음식이 나와 있었는데요", "order": "주문을 받지 않네요"}.get(e.get("reason", ""), "너무 오래 걸려요")
				_pop(_bubble_pos(gi) + Vector2(0, -30), why, UiKit.PINK, false)
				_leave(gi, 0.9)
			"left":
				_seat_dish[logic.guests[e.guest].seat] = _dish_tex.get(e.guest)
				_leave(e.guest, 0.0)
			"cleared":
				# 계산: 자리에 놓인 돈을 걷는다
				var bill := int(e.get("bill", 0))
				if bill > 0:
					Sound.play_sfx("coin", 0.08)
					Haptics.play("tap")
					_pop(_seat_bubble(int(e.seat)) + Vector2(0, -20), "+" + GameState.format_won(bill), UiKit.SUN, false)
				else:
					Sound.play_sfx("tap", 0.05, -6.0)
			"wrong":
				Sound.play_sfx("bad", 0.0, -12.0)
			"select", "queued", "queued_clear", "queued_order", "queued_water":
				Sound.play_sfx("tap", 0.05, -8.0)
			"sold_out":
				Sound.play_sfx("okay", 0.0, -6.0)
				_pop(Vector2(size.x / 2.0, to_screen(Vector2(0.5, 0.24)).y), "재료가 떨어져 오늘 영업을 마쳐요", UiKit.SUN, false)
	logic.events.clear()


func _leave(gi: int, delay: float) -> void:
	if not _guests.has(gi):
		return
	var sd: GuestSD = _guests[gi]
	_guests.erase(gi)
	var tw := sd.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(sd, "modulate:a", 0.0, 0.35)
	tw.tween_callback(sd.queue_free)


func _pop(at: Vector2, text: String, col: Color, heart: bool) -> void:
	# 막 뜬 글자와 겹치면 그 위로
	for p in _pops:
		if float(p.t) < 0.8 and absf(p.p.x - at.x) < 170.0 and absf(p.p.y - at.y) < 32.0:
			at.y = p.p.y - 34.0
	_pops.append({"t": 0.0, "p": at, "text": text, "color": col, "heart": heart})


func _seat_screen(gi: int) -> Vector2:
	return to_screen(DiningLogic.SEATS[logic.guests[gi].seat])


## 앉은 손님 엉덩이 자리에서 머리 꼭대기까지 (화면 px). 그림을 모르면 보통 키
func _head_h(gi: int) -> float:
	if _guests.has(gi):
		var top: float = _guests[gi].seated_top()
		if top > 0.0:
			return top
	return bg_px(140.0)


## 말풍선 놓는 쪽: 0 머리 위, -1 왼쪽, 1 오른쪽. 테이블 손님은 머리 위에 두면 맞은편 손님 얼굴을 가려서 옆으로
## 위 테이블 왼쪽(6번)은 옆으로 두면 창가 손님(5번) 말풍선과 겹쳐서 머리 위로 (12-24)
const BUBBLE_SIDE := [0, 0, 0, 0, 0, 0, 0, 1, -1, 1, -1, 1, -1, 1, 0, 0]


## 주문 말풍선 자리
func _bubble_pos(gi: int) -> Vector2:
	return _bubble_at(logic.guests[gi].seat, _head_h(gi))


func _seat_bubble(seat_i: int) -> Vector2:
	return _bubble_at(seat_i, bg_px(140.0))


func _bubble_at(seat_i: int, head: float) -> Vector2:
	var at := to_screen(DiningLogic.SEATS[seat_i])
	var side: int = BUBBLE_SIDE[seat_i]
	if side == 0:
		return at - Vector2(0, head + 30.0)
	return at + Vector2(side * bg_px(72.0), -head * 0.72)


## 손님을 자리에 놓고, 손님과 가구 덮개를 위에서 아래 순서로 다시 줄 세운다
func _place_guests() -> void:
	var order := []
	for pr in _props:
		order.append([pr.key, pr])
	for gi in _guests:
		var sd: GuestSD = _guests[gi]
		var g: Dictionary = logic.guests[gi]
		if g.state == DiningLogic.GuestState.WALKING:
			var dir: Vector2 = g.dir
			if absf(dir.x) >= absf(dir.y):
				sd.walk = "side"
				sd.flip = dir.x < 0.0
			else:
				sd.walk = "back" if dir.y < 0.0 else "front"
				sd.flip = false
			sd.position = to_screen(g.pos) - Vector2(sd.size.x / 2.0, sd.size.y)
			order.append([float(g.pos.y) * Shop4.SIZE.y, sd])
			continue
		var seat_i: int = g.seat
		var at := _seat_screen(gi)
		if not _fid_guests.has(gi):
			_fid_guests[gi] = IdleFidget.new(100 + gi * 7, ["nod", "sway", "nod", "hop"], Vector2(5.0, 12.0))
		var wiggle: Vector2 = _fid_guests[gi].offset(0.6) if g.state == DiningLogic.GuestState.SEATED else Vector2.ZERO
		if sd.seated() and sd.seat_k > 0.0:
			sd.position = at + wiggle # 원점이 엉덩이 자리
		else:
			sd.position = at - Vector2(sd.size.x / 2.0, sd.size.y + SEAT_LIFT)
		order.append([float(Shop4.SEAT_KEY[seat_i]), sd])
	_place_plates(order)
	if _sera_node:
		order.append([SERA_KEY, _sera_node])
		_sera_node.queue_redraw()
	order.sort_custom(func(a, b): return a[0] < b[0])
	for i in order.size():
		if order[i][1].get_index() != i:
			_people.move_child(order[i][1], i)


# ─── 그리기 ─────────────────────────────────────────
# 화구 고리, 기다림 고리는 판정을 보여 주는 요소라 코드로 그린다. 그림은 모두 받은 그림이다.

func _draw_floor() -> void:
	var ci := _draw_layer
	var font := UiKit.font("cute")
	_draw_decor_items(ci, true) # 화구, 도구
	# 조리대 화구 위 조리 도구: 요리법마다 하나 (구이 석쇠, 튀김 튀김솥, 국물 들통, 조림 웍, 회 도마). 생선은 세라 손에 있다
	for c in _cook_rows():
		var bp := to_screen(DiningLogic.BURNERS[int(c.burner) % DiningLogic.BURNERS.size()])
		var style := SpecialGuest.style_of(_cook_dish(c))
		var tool: Texture2D = _tool_tex(style)
		if tool == null:
			continue
		var jig := sin(_t * (14.0 if style != "soup" else 6.0) + float(c.burner)) * (1.0 if style != "braise" else 2.0)
		var tw := bg_px(COOK_TOOL_BG)
		var th := tw * tool.get_height() / float(tool.get_width())
		ci.draw_texture_rect(tool, Rect2(bp.x - tw / 2.0, bp.y + bg_px(COOK_TOOL_SINK) - th + jig, tw, th), false, Shop4.NIGHT_TINT if night else Color.WHITE)
	# 계산할 돈: 다 먹고 간 자리에 동전이 통통 (치우러 가는 중이면 가만히). 빈 그릇은 손님과 한 층(_place_plates)
	for seat in logic.dirty:
		var bp := _plate_pos(seat)
		var faded := logic._seat_reserved(seat)
		if _coin_tex:
			var cw := 36.0
			var hop := 0.0 if faded else absf(sin(_t * 5.0 + seat)) * -7.0
			ci.draw_texture_rect(_coin_tex, Rect2(bp.x + 6.0, bp.y - 42.0 + hop, cw, cw), false, Color(1, 1, 1, 0.45 if faded else 1.0))
	# 손님 말풍선: 주문한 요리와 기다림 고리
	for gi in logic.guests.size():
		var g: Dictionary = logic.guests[gi]
		if g.state != DiningLogic.GuestState.SEATED:
			continue
		var p := _bubble_pos(gi)
		var left: float = 1.0 - float(g.wait) / float(g.get("patience", logic.patience_of(g.seat)))
		# 손님 종류 이름표 (미식가, 단골 이름)
		var tag: String = ServicePlan.KINDS.get(g.get("kind", "normal"), {}).get("tag", "")
		if g.get("kind", "") == "regular":
			tag = Friends.person(g.name).get("call", g.name)
		if not tag.is_empty():
			_caption_small(ci, font, p + Vector2(0, -44.0), tag, UiKit.SUN if g.get("kind", "") == "regular" else UiKit.FOAM)
		var col := UiKit.LEAF if left > 0.5 else (UiKit.SUN if left > 0.2 else UiKit.DANGER)
		var r := 26.0
		if gi == _focus_gi and _focus_t > 0.0:
			ci.draw_circle(p, r + 14.0 + sin(_t * 12.0) * 4.0, Color(UiKit.SKY, 0.75)) # 레일에서 누른 카드의 손님
		if logic.wants_order(gi):
			# 주문 기다림: 손을 든 듯 통통 튀는 "주문" 말풍선. 받으러 가는 중이면 가라앉는다
			var going := logic.order_reserved(gi)
			var hop := 0.0 if going else absf(sin(_t * 6.0 + gi)) * -6.0
			var q := p + Vector2(0, hop)
			if not going:
				ci.draw_circle(q, r + 10.0 + sin(_t * 9.0) * 2.0, Color(UiKit.CORAL, 0.45))
			ci.draw_circle(q, r + 3.0, UiKit.OUTLINE)
			ci.draw_circle(q, r, UiKit.GOLD_SOFT if going else UiKit.PAPER)
			ci.draw_arc(q, r + 5.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(left, 0.0, 1.0), 36, col, 5.0, true)
			var ow := font.get_string_size("주문", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			ci.draw_string(font, q + Vector2(-ow / 2.0, 7.0), "주문", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.INK_SOFT if going else UiKit.CORAL_DEEP)
			continue
		var carried := gi == logic.holding or logic._dish_reserved(gi)
		var can_take: bool = not carried and logic.pass_dishes.has(gi)
		if can_take:
			ci.draw_circle(p, r + 11.0 + sin(_t * 9.0) * 3.0, Color(UiKit.SUN, 0.6))
		elif carried:
			ci.draw_circle(p, r + 9.0 + sin(_t * 8.0) * 2.0, Color(UiKit.SUN, 0.5))
		ci.draw_circle(p, r + 3.0, UiKit.OUTLINE)
		ci.draw_circle(p, r, UiKit.PAPER)
		ci.draw_arc(p, r + 5.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(left, 0.0, 1.0), 36, col, 5.0, true)
		_dish(ci, gi, p, r * 1.55, 1.0)
		if logic.wants_water(gi) and not logic.water_reserved(gi):
			# 오래 기다린 손님: 누르면 물을 갖다준다
			_chip(ci, font, p + Vector2(22.0, 22.0), "물", UiKit.SKY)
	_draw_hall(ci)
	_draw_task_order(ci, font)
	# 픽업대: 완성 접시 (눌러서 갖다준다). 4안은 홀 자리 바로 위라 주인공보다 나중에 그려야 보인다
	for i in logic.pass_dishes.size():
		var gi_d: int = logic.pass_dishes[i]
		var p := _pass_pos(i) + Vector2(0, -8.0)
		var going := logic._dish_reserved(gi_d)
		if not going:
			# 나갈 접시: 따뜻한 빛이 숨 쉬듯 (누를 곳)
			ci.draw_circle(p, DISH * 0.6 + sin(_t * 6.0 + i) * 2.0, Color(UiKit.SUN, 0.35))
		_dish(ci, gi_d, p + Vector2(0, 0.0 if going else sin(_t * 5.0 + i) * 2.0), DISH, 0.55 if going else 1.0)
	# 튀어 오르는 글자
	for p in _pops:
		var k: float = p.t / 1.4
		var at: Vector2 = p.p + Vector2(0, -40.0 * k)
		var a := 1.0 - maxf(0.0, k - 0.6) / 0.4
		var w := font.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		var x := clampf(at.x - w / 2.0 + (16.0 if p.heart else 0.0), 8.0, size.x - w - 8.0)
		ci.draw_string_outline(font, Vector2(x, at.y), p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 9, Color(UiKit.OUTLINE, a))
		ci.draw_string(font, Vector2(x, at.y), p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(p.color, a))
		if p.heart:
			_heart(ci, Vector2(x - 22.0, at.y - 10.0), 12.0, Color(UiKit.CORAL, a))
	if _started and not closed:
		_draw_hud(ci, font)
	if (_started or not special_cook.is_empty()) and not closed:
		_draw_dock(ci, font)
	_draw_banner(ci, font)


## 말풍선 귀퉁이 작은 동그라미 (물, 맡은 차례)
func _chip(ci: Control, font: Font, c: Vector2, t: String, col: Color) -> void:
	ci.draw_circle(c, 16.0, UiKit.OUTLINE)
	ci.draw_circle(c, 13.5, col)
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	ci.draw_string(font, c + Vector2(-w / 2.0, 6.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.INK)


## 맡은 일 차례: 둘 이상 맡았으면 가는 순서대로 1, 2, 3
func _draw_task_order(ci: Control, font: Font) -> void:
	if logic._task_count() < 2:
		return
	var line: Array = []
	if not logic.task.is_empty() and not logic.task.get("back", false):
		line.append(logic.task)
	for gi in logic.tray:
		line.append({"type": "serve", "dish": gi})
	line += logic.tasks
	for i in line.size():
		var t: Dictionary = line[i]
		var at := _plate_pos(int(t.seat)) if t.type == "clear" else _bubble_pos(int(t.dish) if t.type == "serve" else int(t.guest))
		_chip(ci, font, at + Vector2(-24.0, -22.0), str(i + 1), UiKit.SEA)


# ─── 위 칸: 오늘 목표 별 셋, 하트 잇기, 몰림 배너 (12-01) ─────────

## 딱 맞게 된 요리에 뜨는 말 (요리 갈래마다)
const PERFECT_SAY := {"grill": "노릇노릇", "fry": "바삭바삭", "raw": "싱싱해요", "soup": "시원하게 끓었어요", "braise": "간이 쏙 뱄어요"}
## 하트를 이으면 세라가 한마디 (이어진 수 → 말)
const SERA_CHEER := {3: "이대로만 가요", 5: "손님들 표정이 밝아요", 8: "오늘 손발이 잘 맞네요"}
var _combo_pulse := 0.0
var _banner := {} # {t, text, sub}
var _host_greet := 0.0
## 제자리 알바 자리 (발끝): 안내는 문 오른쪽 안, 주방 보조는 개수대 앞
const STAND_SPOTS := {"host": Vector2(572 / 982.0, 1234 / 1602.0), "kitchen": Vector2(470 / 982.0, 440 / 1602.0)} # 주방 보조는 뒷벽 개수대 앞에서 손질
## 자동 플레이 (화면 찍기와 시연용). 0 이상이면 그 초만큼 늦게 알아채며 저절로 논다
var autoplay_react := -1.0


## 위 한 줄 (12-22): 오늘 매출 + 목표 셋, 폭이 같은 네 칸. 목표는 막대가 차고, 이루면 금빛, 어기면 흐리게
const HUD_H := 58.0
var closed := false # 장부를 펼치면 위 칸과 레일을 거둔다 (service.gd)
var _till := 0.0 # 화면에 보이는 매출 (걷은 돈까지 또르르 올라간다)


## 걷은 돈: 아직 먹는 중이거나 자리에 놓인 돈은 빼고. 끝나면 모두
func collected() -> int:
	if _done:
		return logic.sales
	var out := logic.sales
	for seat in logic.bills:
		out -= int(logic.bills[seat])
	for g in logic.guests:
		if g.state == DiningLogic.GuestState.EATING:
			out -= int(g.get("paid", 0))
	return maxi(0, out)


func _draw_hud(ci: Control, font: Font) -> void:
	var top := GameHeader.BOTTOM + 8.0
	var gap := 6.0
	var w := (size.x - 20.0 - gap * 3.0) / 4.0
	var r := Rect2(10.0, top, w, HUD_H)
	ci.draw_style_box(UiKit.chunky(UiKit.GLASS_STRONG, 16, 0, 3), r)
	if _coin_tex:
		ci.draw_texture_rect(_coin_tex, Rect2(r.position + Vector2(10.0, 12.0), Vector2(30.0, 30.0)), false)
	ci.draw_string(font, r.position + Vector2(46.0, 21.0), "오늘 매출", HORIZONTAL_ALIGNMENT_LEFT, w - 50.0, 15, UiKit.FOAM_SOFT)
	ci.draw_string(font, r.position + Vector2(46.0, 45.0), GameState.format_won(int(roundf(_till / 100.0) * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, w - 50.0, 21, UiKit.SUN)
	for i in logic.goals.size():
		var g: Dictionary = logic.goals[i]
		var pr := ServiceGoals.progress(g, logic)
		r = Rect2(10.0 + (w + gap) * (i + 1), top, w, HUD_H)
		var bg := UiKit.GOLD_SOFT if pr.done else (UiKit.PAPER_DEEP if pr.failed else UiKit.PAPER)
		ci.draw_style_box(UiKit.chunky(bg, 16, 0, 3), r)
		var fc := UiKit.INK_SOFT if pr.failed else UiKit.INK
		ci.draw_string(font, r.position + Vector2(10.0, 24.0), "★" if pr.done else "☆", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.GOLD_DARK if not pr.failed else UiKit.INK_MUTED)
		ci.draw_string(font, r.position + Vector2(33.0, 23.0), g.get("short", g.text), HORIZONTAL_ALIGNMENT_LEFT, w - 38.0, 17, fc)
		if int(pr.goal) > 0 and not pr.failed:
			var nw := font.get_string_size(pr.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if not pr.done else 0.0
			var bar := Rect2(r.position + Vector2(12.0, 34.0), Vector2(w - 24.0 - (nw + 8.0 if nw > 0.0 else 0.0), 11.0))
			ci.draw_style_box(UiKit.box(Color(UiKit.INK, 0.15), 6), bar)
			var k := 1.0 if pr.done else clampf(float(pr.value) / float(pr.goal), 0.0, 1.0)
			if k > 0.0:
				ci.draw_style_box(UiKit.box(UiKit.SUN if pr.done else UiKit.CORAL, 6), Rect2(bar.position, Vector2(maxf(bar.size.x * k, 11.0), 11.0)))
			if nw > 0.0:
				ci.draw_string(font, r.position + Vector2(w - 11.0 - nw, 46.0), pr.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, fc)
		else:
			ci.draw_string(font, r.position + Vector2(33.0, 45.0), "놓쳤어요" if pr.failed else ("이룸" if pr.done else "지키는 중"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, fc)
	# 하트 잇기: 둘 이상 이으면 오른쪽 위에 칩. 이어질 때 톡 커진다
	if logic.combo >= 2 and not _done:
		var t := "하트 %d번 잇기" % logic.combo
		var k := 1.0 + _combo_pulse * 0.5
		var cw := (font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 54.0)
		var cr := Rect2(size.x - cw * k - 10.0, top + HUD_H + 8.0, cw * k, 44.0 * k)
		ci.draw_style_box(UiKit.chunky(UiKit.CORAL, 20, 0, 3), cr)
		_heart(ci, cr.position + Vector2(24.0 * k, 20.0 * k), 10.0 * k, UiKit.PAPER)
		ci.draw_string(font, cr.position + Vector2(42.0 * k, 30.0 * k), t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), UiKit.PAPER)


## 몰림 배너: 화면 가운데 큰 글자가 1.6초 떴다 사라진다
func _draw_banner(ci: Control, font: Font) -> void:
	if _banner.is_empty():
		return
	_banner.t = float(_banner.t) + get_process_delta_time()
	var t: float = _banner.t
	if t > 1.6:
		_banner = {}
		return
	var a := clampf(minf(t / 0.15, (1.6 - t) / 0.3), 0.0, 1.0)
	var k := 1.0 + maxf(0.0, 0.15 - t) * 2.0
	var at := Vector2(size.x / 2.0, to_screen(Vector2(0.5, 0.42)).y)
	var px := int(44 * k)
	var w := font.get_string_size(_banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var r := Rect2(at.x - w / 2.0 - 30.0, at.y - 62.0, w + 60.0, 112.0)
	ci.draw_style_box(UiKit.chunky(Color(UiKit.SUN, a), 28, 0, 4, Color(UiKit.OUTLINE, a)), r)
	ci.draw_string(font, Vector2(at.x - w / 2.0, at.y), _banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(UiKit.INK, a))
	var sw := font.get_string_size(_banner.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	ci.draw_string(font, Vector2(at.x - sw / 2.0, at.y + 36.0), _banner.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(UiKit.INK_SOFT, a))


## 세라 머리 위에 한마디 (튀어 오르는 글자)
func _sera_say(text: String) -> void:
	_pop(to_screen(logic.sera_pos) + Vector2(-60.0, -sera_body_h - 10.0), "세라: " + text, UiKit.SUN, false)


## 세라가 접시를 담았다: 담기 칸을 보이고, 노릇노릇이면 픽업대에서 돌아와 엄지 척, 타면 곤란한 얼굴 (반응 시트)
func sera_plated(quality: String) -> void:
	_sera_plate = SERA_PLATE_T
	_sera_react = 0.0
	_sera_react_cell = {"perfect": 1, "burnt": 2}.get(quality, -1)


func _update_sera(delta: float) -> void:
	_sera_plate = maxf(0.0, _sera_plate - delta)
	if _sera_react_cell >= 0 and _sera_plate <= 0.0 and logic.sera_dish < 0 and logic.sera_path.is_empty() and _sera_react <= 0.0:
		_sera_react = SERA_REACT_T # 화구로 돌아와 한 번
	if _sera_react > 0.0:
		_sera_react = maxf(0.0, _sera_react - delta)
		if _sera_react <= 0.0:
			_sera_react_cell = -1


func sera_moving() -> bool:
	return not logic.sera_path.is_empty() and logic.sera_wait <= 0.0


## 요리사 세라: 화구 옆에서 요리하고 픽업대까지 접시를 옮긴다. 12-01 사용자: 주인공은 요리하지 않는다
## 담는 중 → v2 담기·내밀기 칸, 반응 중 → 반응 시트, 굽는 중 → 요리법 시트(구이 집게, 국물 국자, 튀김 건지기, 회 칼질), 쉴 땐 v2 쉬기 칸
func _draw_cook(ci: Control) -> void:
	var at := to_screen(logic.sera_pos)
	var cook: String = StaffDB.COOK.sd_cook
	var react: String = StaffDB.COOK.get("sd_react", "")
	if cook == "" or not _has_sheet(cook):
		return
	if sera_moving():
		_draw_sera_walk(ci, at)
		return
	if _has_sheet(SERA_SIDE):
		_draw_cook_side(ci, at)
		return
	if _sera_plate > 0.0:
		_draw_grid(ci, cook, 5 if _sera_plate > SERA_PLATE_T * 0.5 else 6, at, sera_body_h, false)
		return
	if _sera_react > 0.0 and react != "" and _has_sheet(react):
		_draw_cell(ci, react, 3, _sera_react_cell, at, char_h * 1.058, false)
		return
	var style_sheet: String = SERA_STYLE_SHEETS.get(_sera_style(), "")
	if style_sheet != "" and _has_sheet(style_sheet):
		_draw_grid(ci, style_sheet, int(_t * 2.5) % 4, at, sera_body_h, false)
		return
	var cell := _sera_cook_cell()
	if cell == 7: # 쉬는 중: 가끔 둘러보거나 콩 뛴다
		_draw_grid(ci, cook, cell, at + _fid_sera.offset(), sera_body_h, _fid_sera.flipped())
		return
	_draw_grid(ci, cook, cell, at, sera_body_h, false)


## 걷는 세라: 접시를 들었으면 쟁반 든 걷기 시트에 그 접시를 얹고, 빈손이면 걷기 v2 시트
func _draw_sera_walk(ci: Control, at: Vector2) -> void:
	var dir: Vector2 = logic.sera_dir
	var cell := GuestSD.walk_cell(dir, _t)
	var flip := cell >= 4 and dir.x < 0.0
	var gi: int = logic.sera_dish
	var walk: String = StaffDB.COOK.get("sd_walk", "")
	var sheet := SERA_CARRY if gi >= 0 and _has_sheet(SERA_CARRY) else walk
	if sheet == "" or not _has_sheet(sheet):
		return
	_draw_grid(ci, sheet, cell, at, sera_body_h, flip)
	if gi < 0:
		return
	# 접시 자리 [가로: 발끝에서 그 칸 키 비율(오른쪽 볼 때 +), 윗면: 발끝에서 키 비율, 폭: 키 비율]. 빈 배열은 몸에 가리는 칸
	var spec: Array = SERA_TRAY.get(sheet, SERA_TRAY_HANDS)[cell]
	if spec.is_empty():
		return
	var e := _grid_info(sheet)
	var h: float = (e.boxes[cell] as Rect2).size.y * sera_body_h / float(e.tallest)
	var dw := maxf(float(spec[2]) * h * 1.1, 14.0)
	_dish(ci, gi, Vector2(at.x + float(spec[0]) * h * (-1.0 if flip else 1.0), at.y - float(spec[1]) * h + dw * 0.05), dw, 1.0)


## 옆모습 시트로 그리기: 굽는 동안 요리법 칸과 소금 칸을 오가며 살짝 들썩, 다 되면 담기 → 접시 들고 돌아서기, 쉴 땐 정면 쉬기 칸
func _draw_cook_side(ci: Control, at: Vector2) -> void:
	var react: String = StaffDB.COOK.get("sd_react", "")
	if _sera_plate > 0.0:
		_draw_grid(ci, SERA_SIDE, 6 if _sera_plate > SERA_PLATE_T * 0.5 else 7, at, sera_body_h, false)
		return
	if _sera_react > 0.0 and react != "" and _has_sheet(react):
		_draw_cell(ci, react, 3, _sera_react_cell, at, char_h * 1.058, false)
		return
	var style := _sera_style()
	if style == "":
		_draw_grid(ci, StaffDB.COOK.sd_cook, 7, at + _fid_sera.offset(), sera_body_h, _fid_sera.flipped())
		return
	var cell: int = SIDE_CELL.get(style, 0)
	if style != "raw" and int(_t / 1.6) % 4 == 3:
		cell = 5 # 가끔 소금
	var bob := Vector2(0, -absf(sin(_t * 7.0)) * 2.0)
	_draw_grid(ci, SERA_SIDE, cell, at + bob, sera_body_h, false)


# ─── 주방 레일 (12-22) ───────────────────────────────
# 받은 주문이 엄지가 닿는 아래쪽에 큰 요리 카드로 걸린다 (예전 주문표 줄은 왼쪽 위에 작게 있어 누를 수 없었다).
# 대기(흐림) → 요리 중(막대가 찬다) → 다 됨(노랗게 튀어 오름. 누르면 나른다) → 나르는 중(흐림).
# 카드는 받은 순서대로 서 있고 상태가 바뀌어도 자리를 바꾸지 않는다 (누르려는 순간 움직이지 않게)

const DOCK_H := 226.0
const CARD := Vector2(130.0, 158.0)
const CARD_GAP := 8.0
var _rail: Array = [] # 받은 순서 (guest index)
var _rail_x := {} # guest index → 지금 가로 자리 (앞 카드가 빠지면 스르르 당겨진다)
var _rail_pop := {} # guest index → 다 되어 튀어 오르는 정도 (1에서 0으로)
var _focus_gi := -1 # 레일에서 누른 카드의 손님 (홀에서 파란 고리)
var _focus_t := 0.0


func dock_rect() -> Rect2:
	if not _started and special_cook.is_empty():
		return Rect2()
	return Rect2(10.0, size.y - DOCK_H - 12.0, size.x - 20.0, DOCK_H)


## 레일 카드 상태: wait, cook, ready(누를 수 있음), going(나르는 중)
func card_state(gi: int) -> String:
	if logic._dish_reserved(gi):
		return "going"
	if logic.pass_dishes.has(gi) or logic.sera_dish == gi:
		return "ready"
	return "wait" if logic.queue.has(gi) else "cook"


func _update_dock(delta: float) -> void:
	_till = move_toward(_till, float(collected()), maxf(20000.0, absf(collected() - _till) * 4.0) * delta)
	_rail = _rail.filter(func(gi): return logic.guests[gi].state == DiningLogic.GuestState.SEATED)
	for i in _rail.size():
		var gi: int = _rail[i]
		var to := _card_x(i)
		_rail_x[gi] = lerpf(float(_rail_x.get(gi, to + 60.0)), to, 1.0 - exp(-14.0 * delta))
		if card_state(gi) == "ready" and not _rail_pop.has(gi):
			_rail_pop[gi] = 1.0
		elif _rail_pop.has(gi):
			_rail_pop[gi] = maxf(0.0, float(_rail_pop[gi]) - delta * 3.0)


## 카드 폭: 다섯 장까지는 그대로, 더 많으면 줄여서 다 보이게
func _card_w() -> float:
	return minf(CARD.x, (dock_rect().size.x - 24.0 + CARD_GAP) / maxf(_rail.size(), 1.0) - CARD_GAP)


func _card_x(i: int) -> float:
	return dock_rect().position.x + 12.0 + i * (_card_w() + CARD_GAP)


func _card_rect(gi: int) -> Rect2:
	var d := dock_rect()
	return Rect2(float(_rail_x.get(gi, _card_x(_rail.find(gi)))), d.position.y + 54.0, _card_w(), CARD.y)


func _tap_dock(p: Vector2) -> void:
	for gi in _rail:
		if not _card_rect(gi).grow(4.0).has_point(p):
			continue
		var at := _card_rect(gi).get_center() - Vector2(0, 90.0)
		match card_state(gi):
			"ready":
				var pi := logic.pass_dishes.find(gi)
				if pi < 0:
					_take_coming(at)
				elif logic.take(pi):
					_taught_take = true
				else:
					_pop(at, "지금 맡은 일이 많아요", UiKit.PINK, false)
			"wait" when logic.rush(gi):
				pass # 세라가 다음에 이것부터 만든다
			_:
				# 아직 못 나르는 카드: 어느 손님 것인지 짚어 준다
				_focus_gi = gi
				_focus_t = 1.2
				Sound.play_sfx("tap", 0.05, -10.0)
		return


## 레일 위 한 줄: 처음에는 까닭까지, 배운 뒤에는 짧게
func _dock_hint() -> String:
	if _done:
		return "오늘 영업을 마쳤어요"
	if logic.time_left() <= 0.0:
		return "마감 시간이에요. 남은 손님만 받아요"
	if not _taught_order and logic.guests.any(func(g): return g.state == DiningLogic.GuestState.SEATED and not g.get("ordered", true)):
		return "손님 위 \"주문\" 말풍선을 누르면 주문을 받아요"
	if not _taught_take and not logic.pass_dishes.is_empty():
		return "다 된 요리예요. 노란 카드를 누르면 날라요"
	if not _taught_tray and logic.pass_dishes.size() >= 2:
		return "카드 두 장을 이어 누르면 한 번에 날라요"
	if not _taught_water and logic.guests.any(func(g): return logic.wants_water(logic.guests.find(g))):
		return "\"물\" 표시 손님을 누르면 물을 드리고 기다림이 줄어요"
	if not _taught_clear and not logic.dirty.is_empty():
		return "동전을 누르면 돈을 걷고 자리를 치워요"
	return ServicePlan.hint(logic)


func _draw_dock(ci: Control, font: Font) -> void:
	var d := dock_rect()
	ci.draw_style_box(UiKit.chunky(UiKit.GLASS_STRONG, 26, 0, 4), d)
	var hint := _dock_hint() if _started else "세라가 특별한 한 상을 만들고 있어요"
	ci.draw_string(font, d.position + Vector2(18.0, 35.0), hint, HORIZONTAL_ALIGNMENT_LEFT, d.size.x - 170.0, 22, UiKit.FOAM)
	if _started:
		# 맡은 일 세 칸: 꽉 차면 더 못 맡는다
		var n := logic._task_count()
		var x := d.end.x - 18.0 - DiningLogic.MAX_TASKS * 22.0
		var tw := font.get_string_size("맡은 일", HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		ci.draw_string(font, Vector2(x - tw - 8.0, d.position.y + 33.0), "맡은 일", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiKit.FOAM_SOFT)
		for i in DiningLogic.MAX_TASKS:
			var c := Vector2(x + 11.0 + i * 22.0, d.position.y + 27.0)
			ci.draw_circle(c, 8.0, UiKit.SEA if i < n else Color(UiKit.FOAM, 0.22))
	# 카드가 걸리는 줄
	ci.draw_style_box(UiKit.box(Color(UiKit.FOAM, 0.16), 4), Rect2(d.position.x + 14.0, d.position.y + 48.0, d.size.x - 28.0, 6.0))
	if not special_cook.is_empty():
		_draw_card(ci, font, Rect2(d.position + Vector2(12.0, 54.0), CARD), "cook", clampf(DiningLogic.doneness(special_cook), 0.0, 1.0), UiKit.SKY, -1)
	elif _rail.is_empty() and not _done and logic.time_left() > 0.0:
		var t := "주문을 받으면 여기에 걸려요"
		if logic.guests.is_empty() or not logic.guests.any(func(g): return g.state == DiningLogic.GuestState.SEATED or g.state == DiningLogic.GuestState.WALKING):
			t = "앞으로 올 손님 %d명" % logic.schedule.size() if not logic.schedule.is_empty() else "오늘 손님은 다 왔어요"
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		ci.draw_string(font, Vector2(d.get_center().x - w / 2.0, d.position.y + 138.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UiKit.FOAM_SOFT)
	for gi in _rail:
		var st := card_state(gi)
		var frac := 0.0
		var col := UiKit.SKY
		for c in logic.cooking:
			if int(c.guest) == gi:
				frac = clampf(DiningLogic.doneness(c), 0.0, 1.0)
				var over := float(c.t) - float(c.total)
				if over >= 0.0:
					col = UiKit.SUN if over <= DiningLogic.GOLD else (UiKit.CORAL if over <= DiningLogic.BURN - 1.5 else UiKit.DANGER)
		var r := _card_rect(gi)
		if st == "ready":
			r.position.y -= float(_rail_pop.get(gi, 0.0)) * 26.0 + absf(sin(_t * 4.0 + gi)) * 5.0
		_draw_card(ci, font, r, st, frac, col, gi)


func _draw_card(ci: Control, font: Font, r: Rect2, st: String, frac: float, col: Color, gi: int) -> void:
	var can_rush: bool = st == "wait" and logic.queue.find(gi) > 0 # 누르면 먼저 만든다
	var a := 1.0 if can_rush else (0.6 if st == "wait" or st == "going" else 1.0)
	# 곧 화날 손님 것은 붉은 테두리
	var g: Dictionary = logic.guests[gi] if gi >= 0 else {}
	var hurry: bool = gi >= 0 and st != "going" and 1.0 - float(g.wait) / float(g.get("patience", 32.0)) < 0.25
	var line := UiKit.DANGER if hurry and int(_t * 4.0) % 2 == 0 else UiKit.OUTLINE
	ci.draw_style_box(UiKit.chunky(Color(UiKit.SUN if st == "ready" else UiKit.PAPER, a), 18, 0, 5, line), r)
	var dw := r.size.x - 18.0
	var c := r.position + Vector2(r.size.x / 2.0, 58.0)
	if gi >= 0:
		_dish(ci, gi, c, dw, a)
	else:
		var tex := _load_art(Catalog.dish_art(DiningLogic.dish_art_id(special_cook.fish, special_cook.dish)))
		if tex:
			var h := dw * tex.get_height() / float(tex.get_width())
			ci.draw_texture_rect(tex, Rect2(c.x - dw / 2.0, c.y - h / 2.0, dw, h), false)
	if st == "cook":
		var bar := Rect2(r.position.x + 12.0, r.end.y - 30.0, r.size.x - 24.0, 14.0)
		ci.draw_style_box(UiKit.box(Color(UiKit.INK, 0.15), 7), bar)
		if frac > 0.02:
			ci.draw_style_box(UiKit.box(col, 7), Rect2(bar.position, Vector2(maxf(bar.size.x * frac, 14.0), bar.size.y)))
		return
	var t: String = {"ready": "나르기", "going": "나르는 중", "wait": "다음 차례"}[st]
	if can_rush:
		t = "먼저 하기"
	var px := 22 if st == "ready" else 18
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	ci.draw_string(font, Vector2(r.get_center().x - tw / 2.0, r.end.y - 18.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiKit.INK if st == "ready" else (UiKit.CORAL_DEEP if can_rush else UiKit.INK_SOFT))


# ─── 빈 그릇 (12-22: 손님과 한 층에 놓아 앞에 앉은 손님 머리를 가리지 않는다) ───

## 자리마다 빈 그릇을 그리는 순서 (Shop4 key): 카운터, 창가 바, 위 테이블, 아래 테이블, 칸막이 테이블 바로 위
const PLATE_KEY := [26.0, 26.0, 26.0, 26.0, 1301.0, 1301.0, 795.0, 795.0, 795.0, 795.0, 1047.0, 1047.0, 1047.0, 1047.0, 1197.0, 1197.0]
var _plate_nodes := {} # 자리 → TextureRect


func _place_plates(order: Array) -> void:
	for seat in _plate_nodes.keys():
		if not logic.dirty.has(seat):
			_plate_nodes[seat].queue_free()
			_plate_nodes.erase(seat)
	for seat in logic.dirty:
		if not _plate_nodes.has(seat):
			var tr := TextureRect.new()
			tr.texture = _plate_tex(seat) if _plate_tex(seat) else _seat_dish.get(seat)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_people.add_child(tr)
			_plate_nodes[seat] = tr
		var node: TextureRect = _plate_nodes[seat]
		if node.texture:
			var h := 50.0 * node.texture.get_height() / float(node.texture.get_width())
			node.size = Vector2(50.0, h)
			node.position = _plate_pos(seat) + Vector2(-25.0, h * 0.4 - h)
		node.modulate.a = 0.45 if logic._seat_reserved(seat) else 1.0
		order.append([PLATE_KEY[seat], node])


## 굽는 중인 것만 화구 순서대로. 특별 손님 한 접시(special_cook)도 끼운다
func _cook_rows() -> Array:
	var out := []
	for b in DiningLogic.STOVES:
		for x in logic.cooking:
			if int(x.burner) == b:
				out.append(x)
	if not special_cook.is_empty():
		out.append(special_cook)
	return out


## 특별 손님 한 접시: 영업이 끝난 뒤 세라가 화구에서 만든다 (service.gd가 정하고 지운다).
## {"burner", "fish", "dish", "t", "total", "guest": -1}
var special_cook := {}


func start_special_cook(fish: String, dish: String, total: float) -> void:
	special_cook = {"burner": 0, "fish": fish, "dish": dish, "t": 0.0, "total": total, "guest": -1}


func _cook_fish(c: Dictionary) -> String:
	return c.fish if c.has("fish") else logic.guests[c.guest].fish


func _cook_dish(c: Dictionary) -> String:
	return c.dish if c.has("dish") else logic.guests[c.guest].get("dish", "grill")


func _fish_art(id: String) -> Texture2D:
	if not _fish_tex.has(id):
		_fish_tex[id] = _load_art("fish_" + id)
	return _fish_tex[id]


## 홀: 주인공, 걷는 알바, 제자리 알바(문 앞 안내, 세라 옆 주방 보조). y 순서로 그린다
func _draw_hall(ci: Control) -> void:
	var people := [{"who": "player", "y": logic.player.y}]
	for w in logic.walkers:
		people.append({"who": "walker", "w": w, "y": float(w.pos.y)})
	for role in STAND_SPOTS:
		var id := StaffDB.in_role(GameState.staff, role)
		if id != "":
			people.append({"who": "stand", "role": role, "id": id, "y": STAND_SPOTS[role].y})
	people.sort_custom(func(a, b): return a.y < b.y)
	for p in people:
		match p.who:
			"walker":
				_draw_walker(ci, p.w)
			"stand":
				_draw_stand_staff(ci, p.role, p.id)
			_:
				_draw_player_walk(ci)


func _draw_player_walk(ci: Control) -> void:
	var pp := to_screen(logic.player)
	var moving := not logic.player_path.is_empty()
	var sheet := "sd/serve_walk" if logic.holding >= 0 or logic.carrying_dirty else "sd/walk"
	if not _has_sheet(sheet):
		return
	if not moving and _has_sheet(STAND_SHEET):
		# 서기 시트: 0 빈손 대기, 1 빈 쟁반 들기, 2 숨쉬기. 빈손일 때만 몇 초에 한 번 잔동작 (예전엔 2.4초마다 숨쉬기만)
		var busy := logic.holding >= 0 or logic.carrying_dirty
		var sc := 1 if busy else (2 if _fid_player.breathing() else 0)
		var fp := pp if busy else pp + _fid_player.offset()
		var ff := not busy and _fid_player.flipped()
		_draw_cell(ci, STAND_SHEET, 3, sc, fp, player_h, ff)
		if logic.holding >= 0:
			_player_tray(ci, STAND_SHEET, 3, sc, fp, false)
		return
	var cell := GuestSD.walk_cell(logic.player_dir, _t) if moving else STAND_CELL
	var flip := cell >= 4 and logic.player_dir.x < 0.0
	_draw_cell(ci, sheet, 8, cell, pp, player_h, flip)
	if logic.holding >= 0:
		_player_tray(ci, sheet, 8, cell, pp, flip)


## 주인공 쟁반: 두 접시면 뒤 접시를 조금 위에 겹쳐 얹는다
func _player_tray(ci: Control, path: String, n: int, i: int, feet: Vector2, flip: bool) -> void:
	for k in logic.tray.size():
		_dish_on_tray(ci, logic.tray[k], path, n, i, feet + Vector2(10.0, -14.0) * (k + 1), player_h, flip)
	_dish_on_tray(ci, logic.holding, path, n, i, feet - Vector2(6.0 if not logic.tray.is_empty() else 0.0, 0.0), player_h, flip)


## 걷는 알바 (서빙, 주문, 정리). 그림이 오기 전에는 이름표로 대신한다
func _draw_walker(ci: Control, w: Dictionary) -> void:
	var st := StaffDB.get_staff(w.id)
	var at := to_screen(w.pos)
	var walk_sheet: String = st.get("sd_walk", "")
	var react: String = st.get("sd_react", "")
	var moving: bool = not w.path.is_empty()
	var fid: IdleFidget = _fid_staff(w.role)
	if moving and walk_sheet != "" and _has_sheet(walk_sheet):
		var cell := GuestSD.walk_cell(w.dir, _t)
		var flip: bool = cell >= 4 and w.dir.x < 0.0
		_draw_cell(ci, walk_sheet, 8, cell, at, char_h * SHEET_WALK_SCALE, flip)
		if int(w.dish) >= 0:
			_dish_on_tray(ci, int(w.dish), walk_sheet, 8, cell, at, char_h * SHEET_WALK_SCALE, flip)
	elif react != "" and _has_sheet(react):
		# 서 있을 때: 대기, 막 일을 마쳤으면 꾸벅 인사
		if float(w.get("bow", 0.0)) > 0.0:
			_draw_cell(ci, react, 3, 2, at, char_h * 1.022, false)
		else:
			_draw_cell(ci, react, 3, 0, at + fid.offset(), char_h * 1.022, fid.flipped())
	else:
		_name_tag(ci, at, str(st.get("name", "")), moving)


## 제자리 알바: 안내(문 앞), 주방 보조(세라 옆). 일하는 4칸 시트가 있으면 그걸, 없으면 반응 시트, 그것도 없으면 이름표
func _draw_stand_staff(ci: Control, role: String, id: String) -> void:
	var st := StaffDB.get_staff(id)
	var at := to_screen(STAND_SPOTS[role])
	var work: String = st.get("sd_work", "")
	var react: String = st.get("sd_react", "")
	var fid: IdleFidget = _fid_staff(role)
	var busy := (role == "kitchen" and not logic.cooking.is_empty()) or (role == "host" and _host_greet > 0.0)
	if work != "" and _has_sheet(work) and busy:
		_draw_cell(ci, work, 4, int(_t * 2.5) % 4, at, char_h * 1.022, role == "kitchen")
	elif react != "" and _has_sheet(react):
		_draw_cell(ci, react, 3, 0, at + fid.offset(), char_h * 1.022, fid.flipped())
	else:
		_name_tag(ci, at, str(st.get("name", "")), busy)


## 그림이 아직 없는 알바 자리: 발밑 그림자와 이름표 (그림 세션이 SD를 받으면 저절로 그림으로 바뀐다)
func _name_tag(ci: Control, feet: Vector2, name: String, busy: bool) -> void:
	_ellipse(ci, feet, 22.0, Color(UiKit.NIGHT_DEEP, 0.45), 6.0)
	var font := UiKit.font("cute")
	var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 20.0
	var r := Rect2(feet.x - w / 2.0, feet.y - 44.0 + (sin(_t * 8.0) * 2.0 if busy else 0.0), w, 30.0)
	ci.draw_style_box(UiKit.chunky(UiKit.SEA if busy else UiKit.PAPER, 14, 0, 3), r)
	ci.draw_string(font, Vector2(r.position.x + 10.0, r.position.y + 21.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UiKit.INK)


var _fids := {}


func _fid_staff(role: String) -> IdleFidget:
	if not _fids.has(role):
		_fids[role] = IdleFidget.new(40 + _fids.size() * 11, ["look", "hop", "sway"], Vector2(5.0, 11.0))
	return _fids[role]


## 든 접시를 그 칸의 쟁반 위에 (TRAY). 뒷모습 칸은 쟁반이 가려서 그리지 않는다
func _dish_on_tray(ci: Control, gi: int, path: String, n: int, i: int, feet: Vector2, cell_h: float, flip: bool) -> void:
	if not TRAY.has(path):
		return
	feet.y += float(FOOT.get(path, 0.0)) * cell_h
	var tr: Array = TRAY[path][i]
	if tr.is_empty():
		return
	var w := _cell_w(path, n, i, cell_h)
	var x := feet.x + float(tr[0]) * w * (-1.0 if flip else 1.0)
	var top := feet.y - cell_h + float(tr[1]) * cell_h
	var dw := maxf(float(tr[2]) * w, 34.0)
	var tex: Texture2D = _dish_tex.get(gi)
	var dh := dw * (tex.get_height() / float(tex.get_width()) if tex else 0.6)
	_dish(ci, gi, Vector2(x, top - dh * 0.28), dw, 1.0)


func _cell_w(path: String, n: int, i: int, cell_h: float) -> float:
	var e := _sheet(path, n)
	return cell_h * (e.cuts[i + 1] - e.cuts[i]) / float(e.tex.get_height())


## 한 줄 시트 (assets/art/<path>.png, n칸). 칸 경계는 가장 빈 열에서 찾는다 (GuestSD.find_cuts_n)
static var _sheet_cache := {}


static func _has_sheet(path: String) -> bool:
	return ResourceLoader.exists("res://assets/art/%s.png" % path)


static func _sheet(path: String, n: int) -> Dictionary:
	var key := "%s/%d" % [path, n]
	if _sheet_cache.has(key):
		return _sheet_cache[key]
	var tex: Texture2D = load("res://assets/art/%s.png" % path)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var cols := PackedFloat32Array()
	cols.resize(img.get_width())
	for x in img.get_width():
		var s := 0.0
		for y in range(0, img.get_height(), 6):
			s += img.get_pixel(x, y).a
		cols[x] = s
	var e := {"tex": tex, "cuts": GuestSD.find_cuts_n(cols, n)}
	_sheet_cache[key] = e
	return e


## 시트의 한 칸을 발이 feet에 오게 그린다. 칸 전체 높이를 cell_h로
func _draw_cell(ci: Control, path: String, n: int, i: int, feet: Vector2, cell_h: float, flip: bool) -> void:
	feet.y += float(FOOT.get(path, 0.0)) * cell_h
	var e := _sheet(path, n)
	var tex: Texture2D = e.tex
	var src := Rect2(e.cuts[i], 0, e.cuts[i + 1] - e.cuts[i], tex.get_height())
	var w := cell_h * src.size.x / src.size.y
	ci.draw_set_transform(feet, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	ci.draw_texture_rect_region(tex, Rect2(-w / 2.0, -cell_h, w, cell_h), src)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func _dish(ci: Control, gi: int, c: Vector2, w: float, alpha: float) -> void:
	var tex: Texture2D = _dish_tex.get(gi)
	if tex == null:
		ci.draw_circle(c, w * 0.3, Color(UiKit.CORAL, alpha))
		return
	var h := w * tex.get_height() / float(tex.get_width())
	ci.draw_texture_rect(tex, Rect2(c.x - w / 2.0, c.y - h / 2.0, w, h), false, Color(1, 1, 1, alpha))


func _heart(ci: Control, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(-r * 0.5, 0), r * 0.55, col)
	ci.draw_circle(c + Vector2(r * 0.5, 0), r * 0.55, col)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.02, r * 0.15), c + Vector2(r * 1.02, r * 0.15), c + Vector2(0, r * 1.25)]), col)


## 바닥에 눕힌 고리 (빈 그릇 자리 표시)
func _ellipse(ci: Control, c: Vector2, r: float, col: Color, width: float) -> void:
	ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.4))
	ci.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, col, width / 0.4 * 0.5, true)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)




## 작은 이름표 글자 (손님 종류)
func _caption_small(ci: Control, font: Font, at: Vector2, t: String, col: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var x := clampf(at.x - w / 2.0, 6.0, size.x - w - 6.0)
	ci.draw_string_outline(font, Vector2(x, at.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 7, UiKit.OUTLINE)
	ci.draw_string(font, Vector2(x, at.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)


# ─── 세라 v2 격자 시트 (11-19) ─────────────────────────

## 세라 몸 높이 (발끝에서 머리끝까지 화면 px). 예전 시트와 같은 키
var sera_body_h: float:
	get:
		return char_h
## 조리 칸 차례: 굽는 동안 올리기 → 뒤집기 → 흔들기 둘 → 소금 → 흔들기 둘. 다 익은 접시가 있으면 담기 → 내밀기. 쉴 땐 기다리기
const SERA_COOK_LOOP := [0, 1, 2, 3, 2, 3, 4, 2, 3]


## 세라가 지금 만드는 요리 갈래 (굽는 것 중 첫 번째). 없으면 빈 문자열
func _sera_style() -> String:
	var rows := _cook_rows()
	return "" if rows.is_empty() else SpecialGuest.style_of(_cook_dish(rows[0]))


## 다 익은 것이 있어 담는 중인지 (v2 시트의 담기·내밀기 칸을 쓴다)
func _sera_plating() -> bool:
	for c in _cook_rows():
		if DiningLogic.doneness(c) >= 1.0:
			return true
	return false


func _sera_cook_cell() -> int:
	if not special_cook.is_empty():
		return (5 if int(_t * 2.0) % 2 == 0 else 6) if DiningLogic.doneness(special_cook) >= 1.0 else SERA_COOK_LOOP[int(_t * 2.5) % SERA_COOK_LOOP.size()]
	if logic.cooking.is_empty():
		return 7
	for c in logic.cooking:
		if DiningLogic.doneness(c) >= 1.0:
			return 5 if int(_t * 2.0) % 2 == 0 else 6
	return SERA_COOK_LOOP[int(_t * 2.5) % SERA_COOK_LOOP.size()]


static var _grid_cache := {}


## 격자 시트(4열 2줄) 칸마다 그림이 차지하는 영역 (알파로 잰다)
static func _grid_info(path: String) -> Dictionary:
	if _grid_cache.has(path):
		return _grid_cache[path]
	var tex: Texture2D = load("res://assets/art/%s.png" % path)
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	# 4열 2줄 격자, 가로로 긴 시트(가로:세로 2.5 이상)는 4칸 한 줄
	var rows := 1 if img.get_width() >= img.get_height() * 2.5 else 2
	var cw := img.get_width() / 4
	var chh := img.get_height() / rows
	var boxes := []
	var tallest := 1.0
	for i in 4 * rows:
		var r := Rect2i((i % 4) * cw, (i / 4) * chh, cw, chh)
		var u := img.get_region(r).get_used_rect()
		boxes.append(Rect2(r.position + u.position, u.size))
		tallest = maxf(tallest, float(u.size.y))
	var e := {"tex": tex, "boxes": boxes, "tallest": tallest}
	_grid_cache[path] = e
	return e


## 격자 칸 i의 그림을 발끝이 feet에 오게 그린다. body_h: 가장 큰 칸의 키가 이 높이가 되게 줄인다
func _draw_grid(ci: Control, path: String, i: int, feet: Vector2, body_h: float, flip: bool) -> void:
	var e := _grid_info(path)
	var box: Rect2 = e.boxes[clampi(i, 0, e.boxes.size() - 1)]
	var k: float = body_h / float(e.tallest)
	var w := box.size.x * k
	var h := box.size.y * k
	ci.draw_set_transform(feet, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	ci.draw_texture_rect_region(e.tex, Rect2(-w / 2.0, -h, w, h), box)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
