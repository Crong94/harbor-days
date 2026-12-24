class_name ShopGrade
extends RefCounted
## 식당 등급 (2026-12-07 사용자: 등급을 5단계 넘게 나누고, 등급마다 하루 메뉴 가짓수 상한, 새 손님과 이야기, 레시피를 연다).
##
## 등급은 평판(GameState.reputation)으로 정한다. 여섯 단계.
## - 메뉴: 하루에 낼 수 있는 요리 가짓수. 구이는 늘 낼 수 있고 그 밖의 요리(회 포함)를 menu가지까지 (ServicePlan.enforce_cap)
## - 레시피: 세라와 연구로 배울 수 있는 요리가 등급마다 늘어난다 (RECIPE_GRADE). 친한 마을 사람이 알려 주는 것은 등급과 상관없다
## - 손님: 외지 특별 손님(Vip.OUTSIDERS)은 3등급부터 한 사람씩. Vip의 rep 값이 아래 등급 평판과 같다
## - 이야기: 등급이 오르면 flags["grade_<n>"]가 켜지고 가게에 들를 때 짧은 이야기(EVENTS)가 한 번 나온다
## 지금 등급은 GameState.shop_grade (마지막으로 알린 등급). update()가 평판을 보고 올린다. 평판이 내려도 등급은 내려가지 않는다
## 장면이 아닌 규칙만 담아 헤드리스로 시험한다.

## rep: 이 평판부터. menu: 구이 말고 낼 수 있는 요리 가짓수
const GRADES := [
	{"name": "동네 식당", "rep": 0, "menu": 1},
	{"name": "단골 생긴 집", "rep": 25, "menu": 2},
	{"name": "입소문 난 집", "rep": 60, "menu": 3},
	{"name": "마을 맛집", "rep": 90, "menu": 4},
	{"name": "읍내까지 소문난 집", "rep": 120, "menu": 5},
	{"name": "남해 맛집", "rep": 160, "menu": 7},
]

## 세라와 연구로 배울 수 있는 등급. 없는 요리(회처럼 처음부터 아는 것)는 1
const RECIPE_GRADE := {
	"jorim": 1, "pajjim": 1, "jeon": 1,
	"maneul": 2, "kkaennip": 2,
	"baechuguk": 3, "muchim": 3, "jiri": 3,
	"maeuntang": 4,
	"chobap": 5,
	"haemultang": 6,
}


## 지금 등급 (GameState.shop_grade. 그 변수가 없는 시험용 가짜면 평판으로)
static func current(gs: Object) -> int:
	return int(gs.shop_grade) if "shop_grade" in gs else of(int(gs.reputation))


## 평판의 등급 (1부터)
static func of(rep: int) -> int:
	var g := 1
	for i in GRADES.size():
		if rep >= int(GRADES[i].rep):
			g = i + 1
	return g


static func info(grade: int) -> Dictionary:
	return GRADES[clampi(grade, 1, GRADES.size()) - 1]


static func name_of(grade: int) -> String:
	return str(info(grade).name)


## 구이 말고 낼 수 있는 요리 가짓수
static func menu_cap(grade: int) -> int:
	return int(info(grade).menu)


## 다음 등급 평판. 끝 등급이면 -1
static func next_rep(grade: int) -> int:
	return int(GRADES[grade].rep) if grade < GRADES.size() else -1


## 이 등급에 세라와 연구할 수 있나
static func recipe_open(grade: int, recipe_id: String) -> bool:
	return grade >= int(RECIPE_GRADE.get(recipe_id, 1))


## 이 등급에서 새로 열리는 것 (장부와 이야기 끝 안내에 쓴다). ["구이 말고 메뉴 2가지", "연구: 마늘양념구이, 깻잎말이 튀김", "특별 손님: 도윤재"]
static func perks(grade: int) -> Array:
	var out := ["구이 말고 메뉴 %d가지" % menu_cap(grade)]
	if DiningLogic.guests_of_grade(grade) > 0:
		out.append("저녁 손님이 처음보다 %d명 더 와요" % DiningLogic.guests_of_grade(grade))
	var rec := PackedStringArray()
	for id in RECIPE_GRADE:
		if int(RECIPE_GRADE[id]) == grade and grade > 1:
			rec.append(str(Menu.recipe(id).get("name", id)))
	if not rec.is_empty():
		out.append("세라와 연구: " + ", ".join(rec))
	for o in Vip.OUTSIDERS:
		if of(int(o.rep)) == grade:
			out.append("특별 손님: %s" % o.who)
	return out


## 평판을 보고 등급을 올린다. 올랐으면 새 등급, 아니면 0.
## 여러 단계를 한꺼번에 넘으면 마지막 등급 이야기만 남기고 앞의 것은 본 것으로 한다 (예전 저장)
static func update(gs: Object) -> int:
	var g := of(int(gs.reputation))
	var old := int(gs.shop_grade)
	if g <= old:
		return 0
	for k in range(old + 1, g + 1):
		gs.flags["grade_%d" % k] = true
		if k < g:
			gs.flags["ev_grade_%d" % k] = true
	gs.shop_grade = g
	if gs.has_method("note"):
		gs.note("%s %s 되었다. %s" % [gs.line("{shop|이/가}") if gs.has_method("line") else "가게가", Josa.attach(name_of(g), "이/가"), " · ".join(PackedStringArray(perks(g)))], 3)
	return g


## 등급이 오를 때 가게에서 나오는 이야기 (Story.all()에 들어간다)
const EVENTS := [
	{
		"id": "grade_2", "place": "shop", "day": 1, "needs": ["grade_2"],
		"lines": [
			{"speaker": "", "text": "가게 문을 여는데 세라가 수첩을 흔들며 나온다."},
			{"speaker": "최세라", "face": "smile", "text": "사장님, 요즘 같은 얼굴이 자꾸 보여요. 어제 그 아저씨 벌써 세 번째예요."},
			{"speaker": "{player}", "face": "smile", "text": "단골이 생긴 거네요."},
			{"speaker": "최세라", "text": "그러니까 메뉴 하나 더 늘려 봐요. 구이만 내기엔 아까워요."},
			{"speaker": "", "text": "식당 등급이 단골 생긴 집으로 올랐어요. 메뉴판에 구이 말고 두 가지까지 낼 수 있고 세라와 새 요리를 연구할 수 있어요."},
		],
	},
	{
		"id": "grade_3", "place": "shop", "day": 1, "needs": ["grade_3"],
		"lines": [
			{"speaker": "", "text": "복자 사장님이 앞치마를 두른 채로 가게 안을 기웃거린다."},
			{"speaker": "김복자", "text": "읍내 미용실에서 니 가게 얘기를 하더라. 볼락구이가 그렇게 맛있다고."},
			{"speaker": "{player}", "face": "smile", "text": "정말요? 사장님 가게 손님 뺏으면 어떡하죠."},
			{"speaker": "김복자", "face": "smile", "text": "뺏을 만큼 해 보든가. 부산서 횟집 하는 사람도 한번 와 본다 카더라. 준비 잘해라."},
			{"speaker": "", "text": "식당 등급이 입소문 난 집으로 올랐어요. 메뉴가 세 가지로 늘고 외지 특별 손님이 예약을 하기 시작해요."},
		],
	},
	{
		"id": "grade_4", "place": "shop", "day": 1, "needs": ["grade_4"],
		"lines": [
			{"speaker": "", "text": "이장님이 종이 한 장을 들고 왔다."},
			{"speaker": "정태식", "face": "smile", "text": "마을 소식지에 맛집 한 곳을 넣으라고 해서요. 다들 {shop|을/를} 쓰자고 하시네요."},
			{"speaker": "{player}", "text": "저희 가게를요? 연 지 얼마 안 됐는데요."},
			{"speaker": "정태식", "text": "오래된 게 중요한가요. 동네 사람이 맛있다고 하면 그게 맛집이죠. 군청에서도 한번 보러 온답니다."},
			{"speaker": "", "text": "식당 등급이 마을 맛집으로 올랐어요. 메뉴가 네 가지로 늘고 매운탕을 연구할 수 있어요."},
		],
	},
	{
		"id": "grade_5", "place": "shop", "day": 1, "needs": ["grade_5"],
		"lines": [
			{"speaker": "", "text": "버스에서 내린 손님 둘이 가게 간판을 휴대폰으로 찍고 있다."},
			{"speaker": "최세라", "text": "사장님 저 사람들 읍내에서 왔대요. 인터넷에 우리 가게 글이 올라왔나 봐요."},
			{"speaker": "{player}", "face": "smile", "text": "이제 바다만 보고 오는 게 아니네요."},
			{"speaker": "최세라", "face": "smile", "text": "초밥도 한번 해 봐요. 준호 씨가 마늘 얹는 법 알려 줬잖아요."},
			{"speaker": "", "text": "식당 등급이 읍내까지 소문난 집으로 올랐어요. 메뉴가 다섯 가지로 늘고 생선초밥을 연구할 수 있어요."},
		],
	},
	{
		"id": "grade_6", "place": "shop", "day": 1, "needs": ["grade_6"],
		"lines": [
			{"speaker": "", "text": "경자 할머니가 신문 한 귀퉁이를 오려서 들고 왔다."},
			{"speaker": "문경자", "face": "smile", "text": "이거 봐라. 남해 맛집 열 곳에 니 가게가 들었다. 내가 외상장부 다음으로 아끼는 종이다 이거."},
			{"speaker": "{player}", "face": "smile", "text": "할머니 가게에서 처음 무 사던 날이 생각나요."},
			{"speaker": "문경자", "text": "그때 무값 깎아 준 거 잊지 마라. 해물탕 한 그릇으로 갚으면 된다."},
			{"speaker": "", "text": "식당 등급이 남해 맛집으로 올랐어요. 메뉴가 일곱 가지로 늘고 해물탕을 연구할 수 있어요."},
		],
	},
]
