class_name RainLayer
extends Control
## 떨어지는 비 (11-29 사용자: 비 오는 날 빗줄기가 배경에 고정돼 있다. 자연스럽게 떨어지게).
## 빗줄기 그림(fx_rain, ChatGPT로 받음. docs/그림_요청_목록.md)을 이어 붙여 두 겹으로 흘린다.
## 뒤 겹은 작고 옅고 느리게, 앞 겹은 크고 진하고 빠르게 (원근). 바람이 셀수록 더 비스듬하다.
## 그림을 새로 그리지 않고 받은 그림을 움직이기만 한다. 그림이 없으면 아무것도 하지 않는다
## 낚시 화면(fishing.gd)과 마을 지도(map.gd)가 비 오는 날 얹는다

const ART := "fx_rain"
## 겹마다 [크기 배율, 투명도, 떨어지는 빠르기(화면 높이 / 초)]
const LAYERS := [[0.55, 0.32, 0.55], [1.0, 0.55, 1.05]]

var wind := 3.0 # m/s. 기울기에 쓴다
var amount := 1.0 # 0~1 (지도는 조금 옅게)
var _tex: Texture2D
var _t := 0.0


static func has_art() -> bool:
	return ArtSlot.has_art(ART)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if has_art():
		_tex = load(ArtSlot.art_path(ART))
	set_process(_tex != null)


## 바람 세기에 따른 기울기 (라디안). 약한 바람 거의 수직, 태풍급 25도쯤
static func slant(wind_ms: float) -> float:
	return deg_to_rad(lerpf(4.0, 26.0, clampf((wind_ms - 1.0) / 15.0, 0.0, 1.0)))


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if _tex == null:
		return
	var a := slant(wind)
	var diag := size.length()
	# 화면을 덮을 만큼 넓은 판을 기울여 놓고, 그 안에서 그림을 아래로 흘린다
	for l in LAYERS:
		var k: float = l[0]
		var tw := float(_tex.get_width())
		var th := float(_tex.get_height())
		var half := diag / 2.0 / k # 겹 배율로 나눈 판 반지름 (그림 픽셀 단위)
		var fall := fposmod(_t * float(l[2]) * size.y * (1.0 + wind * 0.03) / k, th)
		# 판 가운데를 화면 가운데에 두고 기울인 뒤 배율만큼 줄인다. tile=true라 그림이 이어 붙는다
		draw_set_transform(size / 2.0, a, Vector2(k, k))
		var rect := Rect2(-half - tw, -half - th + fall, half * 2.0 + tw * 2.0, half * 2.0 + th * 2.0)
		draw_texture_rect(_tex, rect, true, Color(1, 1, 1, float(l[1]) * amount))
	draw_set_transform_matrix(Transform2D.IDENTITY)
