class_name UiKit
extends RefCounted
## 오늘의 바다 디자인 시스템. 모든 화면은 여기 있는 토큰과 컴포넌트만 쓴다.
##
## 방향: 둥글고 귀여운 코지 (docs/UI_디자인_시스템.md)
## - 색은 주인공 SD 그림에서 뽑았다: 외곽선(짙은 남보라), 벙거지 남색, 수건 크림, 줄무늬 하늘색, 볼터치 분홍
## - 모든 상자는 굵고 둥근 외곽선 + 아래쪽만 더 두꺼운 테두리(입체 턱)로 통통하게
## - 그림 위에 뜨는 것(HUD, 대사창, 지도 핀, 토스트)은 남색 반투명 판, 읽을 게 많은 창은 크림 종이
## - 주요 행동은 산호색, 새것과 강조는 햇살 노랑, 정보는 민트
## 글꼴: 제목, 버튼, 숫자는 주아체(둥근 손글씨풍), 본문은 Pretendard

# ─── 색 ─────────────────────────────────────────────

## 외곽선 (SD 그림 선 색)
const OUTLINE := Color("241c33")
## 글자 (종이 위)
const INK := Color("2b2342")
const INK_SOFT := Color("665e80")
const INK_MUTED := Color("a39db6")
## 종이 (크림)
const PAPER := Color("fff7e8")
const PAPER_DEEP := Color("f7e8cd") # 종이 안쪽 칸, 입력창
const PAPER_LINE := Color("e6d3b1") # 종이 안 구분선
## 남색 판 (그림 위). 예전 이름 GLASS를 그대로 쓴다
const GLASS := Color(0.2, 0.18, 0.33, 0.88)
const GLASS_STRONG := Color(0.16, 0.14, 0.27, 0.96)
const GLASS_EDGE := OUTLINE
const FOAM := Color("fff7e8") # 남색 판 위 글자
const FOAM_SOFT := Color(1.0, 0.97, 0.91, 0.74)
## 포인트
const CORAL := Color("ff8a6b")
const CORAL_DEEP := Color("dd6240")
const SEA := Color("4dbfb3") # 민트
const SUN := Color("ffc845")
const SKY := Color("79a8f2") # 수건 줄무늬 하늘색
const PINK := Color("f6a6a6") # 볼터치
const LEAF := Color("8fcf7a")
const DANGER := Color("f0585a")
const SCRIM := Color(0.1, 0.07, 0.18, 0.5) # 모달 뒤 어둡게
const SHADOW := Color(0.14, 0.1, 0.2, 0.3)
## 아직 못 본 것(도감의 못 잡은 물고기)을 그림자처럼 덮는 색. modulate로 쓴다
const SILHOUETTE := Color(0.16, 0.13, 0.26, 0.55)

## 예전 이름 (기존 코드 호환). 새 코드에서는 위 이름을 쓴다
const CREAM := FOAM
const NAVY := INK
const NAVY_DEEP := Color("0e1828")
const MUSTARD := SUN
const TEAL := SEA
const WOOD := Color("8a5a3a")
const WOOD_DARK := Color("3a2a20")
const ERROR := DANGER

## 여울 수첩 색 (여울 레포 Palette). 수첩, 목록, 단추, 하루 서랍에 쓴다
const NIGHT_DEEP := Color("0f1a2b") # 탭 줄 판
const NIGHT_INK := Color("2b2b2b") # 막대 바탕
const NOTE := Color("f4ecd8") # 공책 종이
const NOTE_DARK := Color("d9cba8") # 공책 줄, 종이 아래 턱
const NOTE_RED := Color(0.85, 0.33, 0.31, 0.35) # 공책 왼쪽 여백 줄
const NOTE_INK := Color("2b2b2b")
const NOTE_INK_SOFT := Color("5b5148")
const TEAL_BTN := Color("3f7a8a") # 기본 단추
const GOLD := Color("f2c14e")
const GOLD_DARK := Color("a8761a")
const GOLD_SOFT := Color("f7e3a6") # 쓰는 중 바탕
const GREEN_FRESH := Color("7fd17e") # 오늘 잡음
const BLUE_FRESH := Color("8cc8ff")
const RED_BTN := Color("d9534f")
const PURPLE := Color("6a5a8a")
const GRAY_TEXT := Color("a7adb5")
const GRAY_DARK := Color("5c6269")

# ─── 글자 ───────────────────────────────────────────

const FONT_DIR := "res://assets/fonts/"
const FONTS := {
	"regular": "Pretendard-Regular.otf",
	"medium": "Pretendard-Medium.otf",
	"semibold": "Pretendard-SemiBold.otf",
	"bold": "Pretendard-Bold.otf",
	"extrabold": "Pretendard-ExtraBold.otf",
	"serif": "GowunBatang-Regular.ttf",
	"serif_bold": "GowunBatang-Bold.ttf",
	"cute": "Jua-Regular.ttf",
}

## 글자 단계: [글꼴, 크기]
const TYPE := {
	"display": ["cute", 96], # 게임 제목
	"h1": ["cute", 46], # 장면 제목, 간판
	"h2": ["cute", 32], # 창 제목
	"title": ["cute", 25], # 목록 항목 이름, 대사 이름표
	"body": ["medium", 21], # 대사, 설명
	"label": ["cute", 19], # 버튼 작은 것, 칩
	"number": ["cute", 22], # 숫자 (시계, 크기, 돈)
	"caption": ["regular", 15], # 도움말, 보조 정보
}

## 예전 크기 이름 (호환)
const SIZE_TITLE := 92
const SIZE_HEADING := 30
const SIZE_BODY := 21
const SIZE_SMALL := 16

# ─── 모양 ───────────────────────────────────────────

const RADIUS_SM := 14
const RADIUS_MD := 20
const RADIUS_LG := 28
const RADIUS_PILL := 999
## 굵은 외곽선과 아래쪽 입체 턱 두께
const OUTLINE_W := 3
const LIP := 5

const SPACE_XS := 4
const SPACE_SM := 8
const SPACE_MD := 12
const SPACE_LG := 20
const SPACE_XL := 32

## 움직임 (초)
const MOTION_FAST := 0.14
const MOTION_BASE := 0.24
const MOTION_SLOW := 0.45

const BUTTON_H := 60
const BUTTON_H_SM := 48 # 휴대폰 터치 최소 높이

static var _font_cache := {}


static func font(weight: String) -> Font:
	if not _font_cache.has(weight):
		var f: Font = load(FONT_DIR + FONTS.get(weight, FONTS.regular))
		# 주아체에 없는 기호(· × 화살표 등)는 Pretendard로 대신 그린다.
		# 불러온 글꼴 자체를 바꾸지 않고 FontVariation으로 감싼다
		if weight == "cute":
			var v := FontVariation.new()
			v.base_font = f
			v.fallbacks = [load(FONT_DIR + FONTS.bold)]
			f = v
		_font_cache[weight] = f
	return _font_cache[weight]


## 게임이 끝날 때 글꼴 캐시를 비운다 (대체 글꼴 연결이 남아 종료 경고가 나지 않게). GameState가 부른다
static func clear_fonts() -> void:
	for f in _font_cache.values():
		(f as Font).fallbacks = []
	_font_cache.clear()


# ─── 스타일박스 ─────────────────────────────────────

## 기본 상자. 예전 코드 호환용 인자 순서를 유지한다.
static func box(bg: Color, radius := RADIUS_MD, border := Color.TRANSPARENT, border_w := 0, pad := 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.anti_aliasing = true
	if border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	s.set_content_margin_all(pad)
	return s


## 통통한 상자: 굵은 외곽선 + 아래쪽 입체 턱. 코지 화면의 기본 상자
static func chunky(bg: Color, radius := RADIUS_MD, pad := SPACE_LG, lip := LIP, line := OUTLINE) -> StyleBoxFlat:
	var s := box(bg, radius, line, OUTLINE_W, pad)
	s.border_width_bottom = OUTLINE_W + lip
	s.content_margin_bottom = pad + lip
	return s


## 그림자 높이 1(살짝 뜬 것) 2(창) 3(모달). 코지 화면은 턱이 있어서 그림자는 옅게 둔다
static func elevate(s: StyleBoxFlat, level := 2) -> StyleBoxFlat:
	s.shadow_color = Color(SHADOW, [0.0, 0.12, 0.18, 0.26][clampi(level, 0, 3)])
	s.shadow_size = [0, 4, 10, 20][clampi(level, 0, 3)]
	s.shadow_offset = Vector2(0, [0, 2, 5, 8][clampi(level, 0, 3)])
	return s


static func paper_box(pad := SPACE_LG, radius := RADIUS_LG, level := 2) -> StyleBoxFlat:
	return elevate(chunky(PAPER, radius, pad, LIP + 1), level)


static func glass_box(pad := SPACE_LG, radius := RADIUS_LG, strong := false) -> StyleBoxFlat:
	return chunky(GLASS_STRONG if strong else GLASS, radius, pad, 4)


## 종이 안쪽 칸 (목록 한 줄, 정보 묶음)
static func inset_box(pad := SPACE_MD, radius := RADIUS_MD) -> StyleBoxFlat:
	var s := box(PAPER_DEEP, radius, PAPER_LINE, 2, pad)
	return s


# ─── 패널 ───────────────────────────────────────────

static func paper_panel(pad := SPACE_XL, radius := RADIUS_LG) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", paper_box(pad, radius))
	return p


static func glass_panel(pad := SPACE_LG, radius := RADIUS_LG, strong := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", glass_box(pad, radius, strong))
	return p


## 세로 쌓기 상자
static func vbox(gap := SPACE_MD) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap := SPACE_MD, align := BoxContainer.ALIGNMENT_BEGIN) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.alignment = align
	return h


static func gap(px: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 가로로 남는 자리를 채우는 빈칸
static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 얇은 구분선
static func divider(color := PAPER_LINE) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size.y = 1
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# ─── 글자 ───────────────────────────────────────────

## 글자 단계로 라벨을 만든다. style: display, h1, h2, title, body, label, caption
static func text(t: String, style := "body", color := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var spec: Array = TYPE.get(style, TYPE.body)
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	l.add_theme_font_override("font", font(spec[0]))
	l.add_theme_font_size_override("font_size", spec[1])
	l.add_theme_color_override("font_color", color)
	if style in ["body", "caption"]:
		l.add_theme_constant_override("line_spacing", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 예전 방식 라벨 (호환). 크기에 맞는 굵기를 고른다
static func label(t: String, size := SIZE_BODY, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := text(t, "body", color, align)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_font_override("font", font("bold" if size >= 28 else ("medium" if size >= 19 else "regular")))
	return l


## 그림 위 글자에 은은한 그림자
static func shadowed(l: Label, shadow := Color(0, 0, 0, 0.45), offset := 2) -> Label:
	l.add_theme_color_override("font_shadow_color", shadow)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", offset)
	l.add_theme_constant_override("shadow_outline_size", 6)
	return l


## 그림 위 큰 글자에 굵은 외곽선 (스티커처럼). PERFECT, 지쳤다! 같은 판정 글자
static func outlined(l: Label, width := 10, line := OUTLINE) -> Label:
	l.add_theme_color_override("font_outline_color", line)
	l.add_theme_constant_override("outline_size", width)
	return l


## 줄바꿈 되는 본문
static func paragraph(t: String, style := "body", color := INK, width := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := text(t, style, color, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if width > 0.0:
		l.custom_minimum_size.x = width
	return l


# ─── 버튼 ───────────────────────────────────────────

## kind: "primary" 산호, "secondary" 종이, "glass" 유리(그림 위), "ghost" 글자만
static func action(t: String, kind := "primary", small := false) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(120 if small else 176, BUTTON_H_SM if small else BUTTON_H)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER # 가로 줄 안에서 세로로 늘어나 동그래지지 않게
	b.add_theme_font_override("font", font("cute"))
	b.add_theme_font_size_override("font_size", 20 if small else 24)
	var pad := 18 if small else 28
	var bg: Color
	var fg: Color
	match kind:
		"secondary":
			bg = PAPER
			fg = INK
		"glass":
			bg = GLASS_STRONG
			fg = FOAM
		"mint":
			bg = SEA
			fg = INK # 민트 위 흰 글자는 대비가 2.2:1이라 남색 글자로
		"sun":
			bg = SUN
			fg = INK
		"ghost":
			bg = Color(INK, 0.0)
			fg = INK_SOFT
		_:
			bg = CORAL
			fg = Color.WHITE
	var lip := 3 if small else LIP
	var normal: StyleBoxFlat
	if kind == "ghost":
		normal = box(bg, RADIUS_PILL, Color.TRANSPARENT, 0, pad)
	else:
		normal = chunky(bg, RADIUS_PILL, pad, lip)
	normal.content_margin_top = 0
	normal.content_margin_bottom = lip if kind != "ghost" else 0
	var hover := normal.duplicate()
	hover.bg_color = bg.lightened(0.08) if kind != "ghost" else Color(INK, 0.06)
	# 누르면 턱이 줄어들며 버튼이 내려앉는다
	var pressed := normal.duplicate()
	pressed.bg_color = (bg.darkened(0.06)) if kind != "ghost" else Color(INK, 0.1)
	if kind != "ghost":
		pressed.border_width_bottom = OUTLINE_W
		pressed.border_width_top = OUTLINE_W + lip - 1
		pressed.content_margin_top = lip
		pressed.content_margin_bottom = 0
	var disabled := normal.duplicate()
	disabled.bg_color = Color(bg, bg.a * 0.45) if kind != "primary" else Color(INK_MUTED, 0.5)
	disabled.border_color = Color(OUTLINE, 0.4)
	var focus := box(Color.TRANSPARENT, RADIUS_PILL, SUN, 3, 0)
	focus.set_expand_margin_all(4)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.45) if kind != "primary" else Color(1, 1, 1, 0.75))
	_add_press_motion(b)
	return b


## 예전 방식 버튼 (호환). primary면 산호, 아니면 종이
static func button(t: String, primary := true) -> Button:
	return action(t, "primary" if primary else "secondary")


## 마우스를 올리면 살짝 커지고 누르면 살짝 눌린다
static func _add_press_motion(c: Control) -> void:
	var set_pivot := func(): c.pivot_offset = c.size / 2.0
	c.resized.connect(set_pivot)
	var to := func(s: float):
		if c.is_inside_tree():
			c.create_tween().tween_property(c, "scale", Vector2(s, s), MOTION_FAST).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	c.mouse_entered.connect(func(): if not (c is BaseButton and c.disabled): to.call(1.035))
	c.mouse_exited.connect(func(): to.call(1.0))
	if c is BaseButton:
		c.button_down.connect(func(): to.call(0.97))
		c.button_up.connect(func(): to.call(1.035 if c.is_hovered() else 1.0))


# ─── 칩, 배지 ───────────────────────────────────────

## HUD 칩: 유리 알약 안에 작은 이름과 값. icon은 assets/art/<id>.png가 있을 때만 보인다
static func chip(caption: String, value := "", icon := "", on_glass := true) -> PanelContainer:
	var p := PanelContainer.new()
	var s := chunky(GLASS_STRONG if on_glass else PAPER, RADIUS_PILL, 0, 3)
	s.content_margin_left = 16
	s.content_margin_right = 18
	s.content_margin_top = 6
	s.content_margin_bottom = 9
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := hbox(SPACE_SM)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(h)
	var ic := icon_rect(icon, 24)
	if ic:
		h.add_child(ic)
	if not caption.is_empty():
		h.add_child(text(caption, "caption", FOAM_SOFT if on_glass else INK_SOFT))
	var v := text(value, "number", FOAM if on_glass else INK)
	v.name = "Value"
	v.add_theme_font_size_override("font_size", 21)
	h.add_child(v)
	return p


## 칩 값 바꾸기
static func set_chip(c: PanelContainer, value: String) -> void:
	var v := c.find_child("Value", true, false) as Label
	if v:
		v.text = value


## 탭 줄 (여울 수첩 탭): 짙은 남색 판 안에 글자 칸이 나란히 있다. 안에 tab_button들을 넣는다
static func tab_track() -> PanelContainer:
	var track := PanelContainer.new()
	var s := box(Color(NIGHT_DEEP, 0.86), 30, Color.TRANSPARENT, 0, 7)
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 9
	s.shadow_offset = Vector2(0, 4)
	track.add_theme_stylebox_override("panel", s)
	return track


## 탭 버튼 하나. 고른 탭은 금색 도톰한 칸(아래 턱), 나머지는 회색 글자만. set_pressed_no_signal로 고른 상태를 바꾼다
static func tab_button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 54
	b.add_theme_font_override("font", font("cute"))
	b.add_theme_font_size_override("font_size", 23)
	var off := box(Color(0, 0, 0, 0), 26, Color.TRANSPARENT, 0, 0)
	off.content_margin_bottom = 4
	var on := box(GOLD, 26, Color.TRANSPARENT, 0, 0)
	on.border_color = GOLD_DARK
	on.border_width_bottom = 4
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", off)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", GRAY_TEXT)
	b.add_theme_color_override("font_hover_color", FOAM)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_hover_pressed_color", INK)
	return b


# ─── 여울 수첩 모양 (2026-11-10 사용자 요청: 여울 레포의 수첩 화면을 그대로 따른다) ───
# 외곽선 없이 도톰한 아래 턱으로 입체감을 낸다. 목록 오른쪽 단추와 상태 표시는 크기를 똑같이 맞춘다 (ROW_BTN)

## 인물마다 이름 밑줄 색 (사용자 요청: 등장인물 이름은 알약 대신 다른 모양으로, 2026-11-10)
const SPEAKER_COLORS := {
	"최순덕": Color("f6a6a6"), "순덕": Color("f6a6a6"), "할머니": Color("f6a6a6"),
	"박만수": Color("79a8f2"), "만수": Color("79a8f2"),
	"이준호": Color("ffc845"), "준호": Color("ffc845"),
	"오용팔": Color("8fcf7a"), "용팔": Color("8fcf7a"),
}


static func speaker_color(speaker: String) -> Color:
	return SPEAKER_COLORS.get(speaker, CORAL)


## 등장인물 이름: 상자 없이 굵은 외곽선 글자(스티커 글자)와 그 아래 인물 색 밑줄.
## 대사창 위, 말풍선 위에 쓴다. 색을 주지 않으면 이름으로 정한다
static func name_label(speaker: String, color := Color(0, 0, 0, 0), px := 26) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var c := color if color.a > 0.0 else speaker_color(speaker)
	var l := text(speaker, "title", FOAM)
	l.add_theme_font_size_override("font_size", px)
	outlined(l, 9)
	l.name = "Name"
	v.add_child(l)
	var bar := Panel.new()
	bar.name = "Bar"
	bar.custom_minimum_size = Vector2(0, 9)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", box(c, 3, OUTLINE, 2, 0))
	v.add_child(bar)
	return v


## name_label의 이름과 밑줄 색을 바꾼다
static func set_name_label(v: VBoxContainer, speaker: String) -> void:
	(v.get_node("Name") as Label).text = speaker
	var bar := v.get_node("Bar") as Panel
	bar.add_theme_stylebox_override("panel", box(speaker_color(speaker), 3, OUTLINE, 2, 0))


## 목록 한 줄 오른쪽 단추와 상태 표시 크기 (둘이 늘 같다)
const ROW_BTN := Vector2(112, 52)
const BTN_LIP := 7


## 여울 단추: 색 판 + 아래 짙은 턱 + 그림자, 흰 주아체. 누르면 턱이 줄어 내려앉는다.
## size를 주지 않으면 ROW_BTN 크기 (목록 오른쪽 단추)
static func game_button(t: String, color := TEAL_BTN, size := ROW_BTN, font_px := 21) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = size
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", font("cute"))
	b.add_theme_font_size_override("font_size", font_px)
	b.add_theme_stylebox_override("normal", _btn_face(color, BTN_LIP, true))
	b.add_theme_stylebox_override("hover", _btn_face(color.lightened(0.06), BTN_LIP, true))
	b.add_theme_stylebox_override("pressed", _btn_face(color.darkened(0.1), 3, true))
	b.add_theme_stylebox_override("hover_pressed", _btn_face(color.darkened(0.1), 3, true))
	b.add_theme_stylebox_override("disabled", _btn_face(color.lerp(GRAY_DARK, 0.75), BTN_LIP, false))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.25))
	b.add_theme_constant_override("shadow_offset_y", 2)
	_add_press_motion(b)
	return b


## 여울 단추 얼굴: 아래 테두리가 그림자 겸 두께. 누르면(lip 작게) 위 여백이 늘어 내려간 것처럼 보인다
static func _btn_face(c: Color, lip: int, shadow: bool) -> StyleBoxFlat:
	var s := box(c, 20, Color.TRANSPARENT, 0, 10)
	s.border_color = c.darkened(0.32)
	s.border_width_bottom = lip
	s.content_margin_top = BTN_LIP - lip
	s.content_margin_bottom = 2
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.22)
		s.shadow_size = 6
		s.shadow_offset = Vector2(0, 4)
	return s


## 상태 표시 (쓰는 중, 사용 중 같은 것). 단추와 크기와 모양이 같고, 누를 수 없어서 그림자와 눌림이 없다.
## 기본은 여울의 "쓰는 중"처럼 금빛 글자와 금테
static func status_tag(t: String, bg := GOLD_SOFT, fg := GOLD_DARK, size := ROW_BTN) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, 20, bg.darkened(0.28), 2, 6)
	s.border_width_bottom = BTN_LIP
	s.content_margin_top = 0
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = size
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := text(t, "label", fg, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_size_override("font_size", 20)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## 작은 단계 표시 (여울의 활어, 선어). 막대(fresh_bar) 위에 얹는다
static func stage_chip(t: String, bg: Color, fg := INK) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, 14, Color.TRANSPARENT, 0, 0)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 1
	s.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := text(t, "caption", fg, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", font("semibold"))
	l.add_theme_font_size_override("font_size", 16)
	p.add_child(l)
	return p


## 남은 만큼 차는 짧은 막대 (여울 신선도 막대). value 0~1
static func fresh_bar(value: float, fill: Color, width := 86.0) -> Panel:
	var track := Panel.new()
	track.custom_minimum_size = Vector2(width, 17)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_theme_stylebox_override("panel", box(NIGHT_INK, 9, Color.TRANSPARENT, 0, 0))
	var f := Panel.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_stylebox_override("panel", box(fill, 6, Color.TRANSPARENT, 0, 0))
	track.add_child(f)
	track.resized.connect(func():
		var w := (track.size.x - 6.0) * clampf(value, 0.0, 1.0)
		f.position = Vector2(3, 3)
		f.size = Vector2(maxf(12.0 if value > 0.0 else 0.0, w), track.size.y - 6.0))
	return track


## 공책 종이 판 (여울 수첩): 줄이 그어진 크림 종이와 왼쪽 빨간 여백 줄
static func note_paper(pad_x := 26, pad_y := 22) -> PanelContainer:
	var p := NotePaper.new()
	var s := box(NOTE, 20, Color.TRANSPARENT, 0, 0)
	s.border_color = NOTE_DARK
	s.border_width_bottom = 7
	s.content_margin_left = pad_x + 8
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 16
	s.shadow_offset = Vector2(0, 8)
	p.add_theme_stylebox_override("panel", s)
	return p


## 아래에 붙는 시트를 내용 높이에 맞춘다 (12-24: 내용은 조금인데 빈 종이가 화면 절반이던 것).
## 내용이 길면 top까지만 올라가고 scroll 안에서 넘긴다. sheet는 화면을 채우는 부모 바로 아래에 둔다
static func fit_sheet(sheet: Control, scroll: ScrollContainer, content: Control, top: float, side := 22.0, bottom := 24.0) -> void:
	sheet.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sheet.offset_left = side
	sheet.offset_right = -side
	sheet.offset_top = -bottom
	sheet.offset_bottom = -bottom
	sheet.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var fit := func():
		var frame := sheet.get_combined_minimum_size().y - scroll.custom_minimum_size.y
		var room := sheet.get_parent_area_size().y - bottom - top - frame
		var h := clampf(content.get_combined_minimum_size().y, 0.0, maxf(room, 0.0))
		if not is_equal_approx(h, scroll.custom_minimum_size.y):
			scroll.custom_minimum_size.y = h
	content.minimum_size_changed.connect(fit)
	sheet.minimum_size_changed.connect(fit)
	sheet.resized.connect(fit)
	fit.call_deferred()
	sheet.modulate.a = 0.0
	sheet.create_tween().tween_property(sheet, "modulate:a", 1.0, MOTION_SLOW).set_delay(0.1)


## 공책 종이 위 목록 한 줄 (칸 없이, 뒤의 공책 줄이 비친다). get_child(0)이 HBoxContainer
static func note_row() -> PanelContainer:
	var row := PanelContainer.new()
	var s := StyleBoxEmpty.new()
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	row.add_theme_stylebox_override("panel", s)
	var h := hbox(SPACE_MD)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(h)
	return row


## 작은 배지 (NEW, 사용 중 같은 표시)
static func badge(t: String, bg := SUN, fg := INK) -> PanelContainer:
	var p := PanelContainer.new()
	var s := chunky(bg, RADIUS_PILL, 0, 2)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 2
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	p.add_child(text(t, "label", fg, HORIZONTAL_ALIGNMENT_CENTER))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## 아이콘 그림 (assets/art/<id>.png). 그림이 아직 없으면 null을 돌려줘 자리를 차지하지 않는다
static func icon_rect(id: String, px := 24) -> TextureRect:
	if id.is_empty() or not ArtSlot.has_art(id):
		return null
	var r := TextureRect.new()
	r.texture = load(ArtSlot.art_path(id))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# ─── 입력 ───────────────────────────────────────────

## 채워진 입력창. on_glass면 유리 위, 아니면 종이 위
static func line_edit(placeholder: String, size := 30, color := INK, max_len := 0, on_glass := false) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.max_length = max_len
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_override("font", font("semibold"))
	e.add_theme_font_size_override("font_size", size)
	e.add_theme_color_override("font_color", color)
	e.add_theme_color_override("font_placeholder_color", Color(color, 0.32))
	e.add_theme_color_override("caret_color", CORAL)
	e.add_theme_color_override("selection_color", Color(CORAL, 0.3))
	e.add_theme_constant_override("caret_width", 2)
	var bg := Color(1, 1, 1, 0.1) if on_glass else Color.WHITE
	var normal := box(bg, RADIUS_MD, Color.TRANSPARENT, OUTLINE_W, 14)
	normal.border_color = Color(1, 1, 1, 0.3) if on_glass else OUTLINE
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	var focused := normal.duplicate()
	focused.border_color = CORAL
	focused.bg_color = Color(1, 1, 1, 0.14) if on_glass else Color.WHITE
	e.add_theme_stylebox_override("normal", normal)
	e.add_theme_stylebox_override("focus", focused)
	return e


# ─── 게이지 ─────────────────────────────────────────

## 둥근 막대 게이지를 그린다. zone은 (시작, 끝) 비율로 칠할 표시 구간 (없으면 Vector2.ZERO)
static func draw_bar(ci: CanvasItem, r: Rect2, value: float, fill: Color, on_glass := true, zone := Vector2.ZERO, zone_color := Color(SUN, 0.45)) -> void:
	var rad := int(r.size.y / 2.0)
	var track := box(Color("1d1830") if on_glass else PAPER_DEEP, rad, OUTLINE, OUTLINE_W, 0)
	ci.draw_style_box(track, r)
	var b := float(OUTLINE_W) + 1.0
	if zone != Vector2.ZERO:
		var zr := Rect2(r.position + Vector2(b + (r.size.x - b * 2) * zone.x, b), Vector2((r.size.x - b * 2) * (zone.y - zone.x), r.size.y - b * 2))
		ci.draw_style_box(box(zone_color, int(zr.size.y / 2.0), Color.TRANSPARENT, 0, 0), zr)
	var w := (r.size.x - b * 2) * clampf(value, 0.0, 1.0)
	if w >= 2.0:
		var inner := Rect2(r.position + Vector2(b, b), Vector2(maxf(w, r.size.y - b * 2), r.size.y - b * 2))
		ci.draw_style_box(box(fill, int(inner.size.y / 2.0), Color.TRANSPARENT, 0, 0), inner)
		# 위쪽 반짝임 줄 (통통한 젤리 느낌)
		var hi := Rect2(inner.position + Vector2(inner.size.y * 0.35, inner.size.y * 0.18), Vector2(maxf(inner.size.x - inner.size.y * 0.7, 0.0), maxf(inner.size.y * 0.22, 2.0)))
		if hi.size.x > 2.0:
			ci.draw_style_box(box(Color(1, 1, 1, 0.38), int(hi.size.y / 2.0), Color.TRANSPARENT, 0, 0), hi)


# ─── 화면 도우미 ───────────────────────────────────

## 화면 전체를 덮는 어두운 막 (모달 뒤). 클릭을 막는다
static func scrim(alpha := 0.5) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(SCRIM, alpha)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


## 배경 그림을 화면 가득 (비율 유지, 잘라서 채움). 그림이 없으면 null
static func cover_art(id: String) -> TextureRect:
	if not ArtSlot.has_art(id):
		return null
	var r := TextureRect.new()
	r.texture = load(ArtSlot.art_path(id))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## 위아래로 어두워지는 막 (그림 위 글자를 읽기 쉽게). stops: [[위치 0~1, 투명도], ...]
static func shade(stops: Array, color := NAVY_DEEP) -> TextureRect:
	var g := Gradient.new()
	g.remove_point(1)
	g.set_offset(0, stops[0][0])
	g.set_color(0, Color(color, stops[0][1]))
	for i in range(1, stops.size()):
		g.add_point(stops[i][0], Color(color, stops[i][1]))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 256
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## 장면이 열릴 때 부드럽게 나타나게 한다.
static func fade_in(node: CanvasItem, duration := 0.6) -> void:
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_SINE)


## 아래에서 살짝 떠오르며 나타난다 (창, 카드)
static func rise_in(c: Control, delay := 0.0, distance := 18.0) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(maxf(delay, 0.01))
	tw.tween_callback(func():
		# 줄바꿈 글 높이가 정해진 뒤에 움직인다. 그 전에 옮기면 길게 잡힌 크기로 굳어 아래가 화면 밖으로 나갔다
		for i in 3:
			if not is_instance_valid(c) or not c.is_inside_tree():
				return
			await c.get_tree().process_frame
		if not is_instance_valid(c) or not c.is_inside_tree():
			return
		if c.get_parent() is Container:
			# 컨테이너 안에서는 위치가 다시 정해지므로 흐릿하게 나타나기만 한다
			c.create_tween().tween_property(c, "modulate:a", 1.0, MOTION_SLOW).set_trans(Tween.TRANS_SINE)
			return
		c.position.y += distance
		var t2 := c.create_tween().set_parallel()
		t2.tween_property(c, "modulate:a", 1.0, MOTION_SLOW).set_trans(Tween.TRANS_SINE)
		t2.tween_property(c, "position:y", c.position.y - distance, MOTION_SLOW).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))


## 튕기며 나타난다 (잡은 물고기 카드, 완성 접시)
static func pop_in(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(0.86, 0.86)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.2)


## 화면을 어둡게 한 뒤 다음 장면으로 넘어간다.
static func go_to(from: Node, scene_path: String, duration := 0.5) -> void:
	var tw := from.create_tween()
	tw.tween_property(from, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): from.get_tree().change_scene_to_file(scene_path))


# ─── 전역 테마 ─────────────────────────────────────

## 게임 전체 기본 모양 (기본 글꼴, 스크롤바, 툴팁). GameState가 시작할 때 루트에 건다
# ─── 11-26 UX 부품: 친밀도, 얼굴, 정보 칩, 안내 상자, 구역 머리, 빈 칸 ──────────

## 친밀도 한 줄 (11-26 사용자: 하트 다섯 개가 줄지어 있는 건 별로).
## 하트 하나 + 단계 숫자 + 다음 단계까지 막대. hearts: 지금 단계, frac: 다음 단계까지 0~1
static func heart_meter(hearts: int, frac: float, max_h := 5, bar_w := 96.0, on_dark := false) -> HBoxContainer:
	var h := hbox(6)
	h.alignment = BoxContainer.ALIGNMENT_BEGIN
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := text("♥", "label", CORAL)
	ic.add_theme_font_override("font", font("bold"))
	ic.add_theme_font_size_override("font_size", 24)
	h.add_child(ic)
	var lv := text("%d" % hearts, "number", FOAM if on_dark else INK)
	lv.add_theme_font_size_override("font_size", 24)
	h.add_child(lv)
	if hearts >= max_h:
		h.add_child(text("최고", "label", CORAL_DEEP))
		return h
	var bar := Panel.new()
	bar.custom_minimum_size = Vector2(bar_w, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", box(Color(FOAM, 0.2) if on_dark else Color(INK, 0.1), 6, Color.TRANSPARENT, 0, 0))
	var fill := Panel.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.add_theme_stylebox_override("panel", box(CORAL, 6, Color.TRANSPARENT, 0, 0))
	bar.add_child(fill)
	bar.resized.connect(func():
		fill.position = Vector2.ZERO
		fill.size = Vector2(maxf(12.0 if frac > 0.0 else 0.0, bar.size.x * clampf(frac, 0.0, 1.0)), bar.size.y))
	h.add_child(bar)
	var mx := text("/%d" % max_h, "caption", FOAM_SOFT if on_dark else INK_MUTED)
	h.add_child(mx)
	return h


## 사람 얼굴 동그라미 (대화 일러스트 윗부분을 잘라 쓴다). 그림이 없으면 이름 첫 글자
## 가게 주인 일러스트 (11-29 사용자: 준호, 경자가 애매하게 잘린 것처럼 보인다).
## 허리 위 초상화의 아래 끝을 물건 시트 뒤로 sink px만큼 숨겨서 계산대 뒤에 서 있는 것처럼 보이게 한다.
## 시트보다 먼저 add_child해야 시트가 위에 그려진다. 그림이 없으면 빈 자리(ArtSlot)
static func counter_portrait(id: String, label: String, sheet_top: float, width := 250.0, sink := 40.0, left := 6.0) -> Control:
	if not ArtSlot.has_art(id):
		var slot := ArtSlot.make(id, label, Vector2(190, 250))
		slot.position = Vector2(left + 14.0, sheet_top - 260.0)
		return slot
	var tex: Texture2D = load(ArtSlot.art_path(id))
	var h := width * float(tex.get_height()) / float(tex.get_width())
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = Vector2(left, sheet_top + sink - h)
	r.size = Vector2(width, h)
	return r


static func avatar(speaker: String, px := 64, face := "normal", ring := CORAL) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(px, px)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var st := box(PAPER_DEEP, px / 2, Color.TRANSPARENT, 0, 0)
	frame.add_theme_stylebox_override("panel", st)
	var path := Portraits.path(speaker, face)
	if path.is_empty():
		var l := text(speaker.substr(0, 1), "h2", INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(l)
	else:
		var tex: Texture2D = load(path)
		var at := AtlasTexture.new()
		at.atlas = tex
		var w := float(tex.get_width())
		var side := w * 0.7
		at.region = Rect2(w * 0.15, tex.get_height() * 0.02, side, side)
		var tr := TextureRect.new()
		tr.texture = at
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(tr)
	# 테두리 고리는 잘리지 않게 겉에 따로 얹는다
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(px, px)
	wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var r := Panel.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_stylebox_override("panel", box(Color.TRANSPARENT, px / 2, OUTLINE, 3, 0))
	wrap.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var r2 := Panel.new()
	r2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r2.add_theme_stylebox_override("panel", box(Color.TRANSPARENT, px / 2 - 3, ring, 2, 0))
	wrap.add_child(r2)
	r2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r2.offset_left = 3
	r2.offset_top = 3
	r2.offset_right = -3
	r2.offset_bottom = -3
	return wrap


## 정보 칩 (기호 + 짧은 글). tone: ink 보통, good 민트, warn 햇살, bad 산호, mute 회색
static func info_chip(icon: String, t: String, tone := "ink") -> PanelContainer:
	var bg: Color = {"ink": PAPER_DEEP, "good": Color(SEA, 0.22), "warn": GOLD_SOFT, "bad": Color(CORAL, 0.2), "mute": Color(INK_MUTED, 0.18)}.get(tone, PAPER_DEEP)
	var fg: Color = {"ink": INK, "good": Color("2d7f76"), "warn": GOLD_DARK, "bad": CORAL_DEEP, "mute": INK_SOFT}.get(tone, INK)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := box(bg, RADIUS_PILL, Color(fg, 0.35), 2, 0)
	s.content_margin_left = 12
	s.content_margin_right = 14
	s.content_margin_top = 5
	s.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", s)
	var h := hbox(6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if not icon.is_empty():
		var i := text(icon, "label", fg)
		i.add_theme_font_override("font", font("bold"))
		i.add_theme_font_size_override("font_size", 17)
		h.add_child(i)
	var l := text(t, "label", fg)
	l.add_theme_font_size_override("font_size", 18)
	h.add_child(l)
	return p


## 안내 상자 (왼쪽 굵은 색 띠 + 기호 + 한두 줄). 문단 대신 짧게 (11-26 UX 원칙)
static func callout(t: String, tone := "info", icon := "") -> PanelContainer:
	var col: Color = {"info": SEA, "warn": SUN, "bad": CORAL, "tip": SKY}.get(tone, SEA)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := box(Color(col, 0.14), RADIUS_SM, Color.TRANSPARENT, 0, 0)
	s.border_width_left = 6
	s.border_color = col
	s.content_margin_left = 16
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 11
	p.add_theme_stylebox_override("panel", s)
	var h := hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var ic := text(icon if not icon.is_empty() else {"info": "i", "warn": "!", "bad": "!", "tip": "✓"}.get(tone, "i"), "label", col.darkened(0.35))
	ic.add_theme_font_override("font", font("bold"))
	ic.add_theme_font_size_override("font_size", 20)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(ic)
	var l := paragraph(t, "body", INK)
	l.add_theme_font_size_override("font_size", 18)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return p


## 구역 머리 (작은 주아 글 + 옅은 줄). 긴 목록을 나눌 때
static func section(t: String, right := "") -> HBoxContainer:
	var h := hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := text(t, "label", INK_SOFT)
	l.add_theme_font_size_override("font_size", 19)
	h.add_child(l)
	var line := ColorRect.new()
	line.color = PAPER_LINE
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(line)
	if not right.is_empty():
		h.add_child(text(right, "caption", INK_MUTED))
	return h


## 지도 그림에서 그 장소 둘레를 잘라 낸 썸네일 (건물 그림 그대로). 둥근 모서리
static func map_thumb(pos: Vector2, px := 104, zoom := 0.1) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(px, px)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_theme_stylebox_override("panel", box(PAPER_DEEP, RADIUS_MD, Color.TRANSPARENT, 0, 0))
	if ArtSlot.has_art("map_village"):
		var tex: Texture2D = load(ArtSlot.art_path("map_village"))
		var sz := tex.get_size()
		var side := maxf(sz.x, sz.y) * zoom
		var c := pos * sz + Vector2(0, side * 0.3) # 핀은 지붕 위에 서 있어서 건물은 그 아래에 있다
		var r := Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side))
		r.position = r.position.clamp(Vector2.ZERO, sz - r.size)
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = r
		var tr := TextureRect.new()
		tr.texture = at
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(tr)
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(px, px)
	wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", box(Color.TRANSPARENT, RADIUS_MD, OUTLINE, 3, 0))
	wrap.add_child(ring)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return wrap


## 목록 한 줄 단추 (왼쪽 기호 동그라미 + 제목 + 작은 설명 + 오른쪽 ›). 글만 있는 큰 단추 대신
static func list_button(icon: String, title: String, sub := "", tint := SEA) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 74 if not sub.is_empty() else 62)
	var n := chunky(PAPER, RADIUS_MD, 0, 4)
	n.border_color = Color(OUTLINE, 0.85)
	var hv := n.duplicate()
	hv.bg_color = PAPER_DEEP
	var pr := n.duplicate()
	pr.bg_color = PAPER_DEEP
	pr.border_width_bottom = 2
	var ds := n.duplicate()
	ds.bg_color = Color(PAPER_DEEP, 0.6)
	ds.border_color = Color(OUTLINE, 0.3)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("disabled", ds)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var h := hbox(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -16
	b.add_child(h)
	var dot := PanelContainer.new()
	dot.custom_minimum_size = Vector2(44, 44)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_stylebox_override("panel", box(Color(tint, 0.25), 22, tint, 2, 0))
	var il := text(icon, "label", tint.darkened(0.35), HORIZONTAL_ALIGNMENT_CENTER)
	il.add_theme_font_override("font", font("bold"))
	il.add_theme_font_size_override("font_size", 20)
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot.add_child(il)
	h.add_child(dot)
	var tv := vbox(0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(tv)
	var tl := text(title, "title", INK)
	tl.add_theme_font_size_override("font_size", 22)
	tv.add_child(tl)
	if not sub.is_empty():
		var sl := text(sub, "caption", INK_SOFT)
		sl.add_theme_font_size_override("font_size", 16)
		sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tv.add_child(sl)
	var ar := text("›", "h2", INK_MUTED)
	ar.add_theme_font_override("font", font("bold"))
	h.add_child(ar)
	_add_press_motion(b)
	return b


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font("regular")
	t.default_font_size = 20
	t.set_color("font_color", "Label", INK)
	# 스크롤바: 얇은 알약
	for kind in ["VScrollBar", "HScrollBar"]:
		var track := box(Color(INK, 0.06), RADIUS_PILL, Color.TRANSPARENT, 0, 0)
		track.content_margin_left = 3
		track.content_margin_right = 3
		var grab := box(Color(INK, 0.28), RADIUS_PILL, Color.TRANSPARENT, 0, 0)
		grab.content_margin_left = 3
		grab.content_margin_right = 3
		t.set_stylebox("scroll", kind, track)
		t.set_stylebox("grabber", kind, grab)
		var grab_hi := grab.duplicate()
		grab_hi.bg_color = Color(INK, 0.45)
		t.set_stylebox("grabber_highlight", kind, grab_hi)
		t.set_stylebox("grabber_pressed", kind, grab_hi)
	# 툴팁: 유리
	var tip := glass_box(10, RADIUS_SM, true)
	tip.content_margin_left = 14
	tip.content_margin_right = 14
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", FOAM)
	t.set_font("font", "TooltipLabel", font("medium"))
	t.set_font_size("font_size", "TooltipLabel", 16)
	return t
