class_name MapWalker
extends Control
## 지도 위를 걷는 주민 한 명 (규칙과 길은 Walkers). 걷기 시트 8칸에서 칸을 골라 그린다. 누르면 tapped.
## 발이 이 노드 아래 가운데에 온다. 칸 경계는 k/8 근처에서 가장 빈 열 (GuestSD.find_cuts_n).
## 11-26 사용자: 주민이 떠다니는 것처럼 보인다. 시트마다 발 아래 빈 여백이 10~24%라 발이 그림자보다 떠 있었다.
##   그림이 실제로 차지하는 세로 범위(top~bottom)만 잘라 그려서 발끝이 그림자에 닿게 한다

signal tapped(id: String)

const SHEET := "res://assets/art/sd_guest/%s_walk.png"
static var _cache := {}

var walker_id := ""
var cell := 0
var flip := false


## 주인공은 "player" (assets/art/sd/walk.png, 주민 시트와 같은 8칸)
const PLAYER_SHEET := "res://assets/art/sd/walk.png"


static func sheet_path(id: String) -> String:
	return PLAYER_SHEET if id == "player" else SHEET % id


static func has_sheet(id: String) -> bool:
	return ResourceLoader.exists(sheet_path(id))


static func _sheet(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var tex: Texture2D = load(sheet_path(id))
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
	var ext := opaque_rows(img)
	var e := {"tex": tex, "cuts": GuestSD.find_cuts_n(cols, 8), "top": ext.x, "bottom": ext.y}
	_cache[id] = e
	return e


## 그림이 실제로 그려진 세로 범위 [위, 아래). 11-29 사용자: 주민 크기가 제각각이다.
## 복자, 준호 시트는 가장자리까지 옅은 반투명 얼룩이 있어서 get_used_rect가 키를 크게 잡았고, 그만큼 작게 그려졌다.
## 반쯤 넘게 불투명한 줄만 세어서 모두 박만수(얼룩 없는 시트)와 같은 키로 그린다
static func opaque_rows(img: Image) -> Vector2i:
	var h := img.get_height()
	var top := 0
	while top < h - 1 and not _row_solid(img, top):
		top += 1
	var bottom := h
	while bottom > top + 1 and not _row_solid(img, bottom - 1):
		bottom -= 1
	return Vector2i(top, bottom)


static func _row_solid(img: Image, y: int) -> bool:
	for x in range(0, img.get_width(), 3):
		if img.get_pixel(x, y).a > 0.5:
			return true
	return false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		tapped.emit(walker_id)


func _draw() -> void:
	if not has_sheet(walker_id):
		return
	var e := _sheet(walker_id)
	var tex: Texture2D = e.tex
	var x0: int = e.cuts[cell]
	var x1: int = e.cuts[cell + 1]
	var top := int(e.top)
	var src := Rect2(x0, top, x1 - x0, int(e.bottom) - top)
	var k := size.y / src.size.y
	var dw := src.size.x * k
	# 발밑 그림자 (발끝 바로 아래, 살짝 넓게)
	draw_set_transform(Vector2(size.x / 2.0, size.y - 1.0), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, dw * 0.34, Color(0.08, 0.05, 0.15, 0.24))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if flip:
		draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))
	draw_texture_rect_region(tex, Rect2(size.x / 2.0 - dw / 2.0, 0, dw, size.y), src)
	draw_set_transform_matrix(Transform2D.IDENTITY)
