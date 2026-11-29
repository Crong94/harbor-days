shader_type canvas_item;
// 배경 그림의 바다 부분만 움직인다 (새로 그리지 않고 받은 그림을 움직인다).
// - water_top ~ water_bottom (그림 세로 비율) 사이에서, 바다색만 움직인다. 테트라포드, 섬, 등대 바위는 그대로
// - 11-29 사용자: 너울이 한 듯 안 한 듯하다 → 띠(밝고 어두운 줄)와 포말 줄을 넣었더니 이질적이라 함.
//   그래서 그림에 무늬를 얹지 않고, 바다 그림 전체가 한 덩어리로 천천히 들렸다 내려앉게 한다.
//   큰 너울 하나가 먼바다에서 발밑으로 지나가듯 위상이 거리에 따라 늦어지고, 가까울수록 크게 오르내린다.
//   옆으로도 아주 느리게 흔들린다. 그림 속 물결 모양은 그대로라 화풍이 깨지지 않는다
// - 세기(strength)는 날씨마다 다르다 (Spots.wave_strength)

uniform float water_top = 0.345;
uniform float water_bottom = 0.70;
uniform float strength = 1.0;

varying vec4 v_modulate; // 그리기 색(투명도). fragment의 COLOR에는 그림 색이 이미 곱해져 있어서 따로 받는다

void vertex() {
	v_modulate = COLOR;
}

// 바다색: 파랑이 빨강보다 진한 정도를 밝기 비율로 본다 (흐린 날 회청색 바다도 물로 친다)
float water_mask(vec4 c) {
	float ratio = (c.b - c.r) / max(c.b, 0.06);
	return smoothstep(0.10, 0.24, ratio);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float band = smoothstep(water_top, water_top + 0.015, uv.y) * (1.0 - smoothstep(water_bottom - 0.02, water_bottom, uv.y));
	float depth = clamp((uv.y - water_top) / (water_bottom - water_top), 0.0, 1.0); // 0 먼 물, 1 가까운 물
	float near = depth * depth;
	// 너울: 느린 두 박자를 겹쳐 규칙적이지 않게. 먼 물이 먼저, 가까운 물이 나중에 오른다
	float t = TIME * 0.75;
	float heave = sin(t - depth * 2.6) * 0.7 + sin(t * 0.61 - depth * 1.7 + 1.3) * 0.3;
	float sway = sin(t * 0.47 - depth * 1.2 + uv.x * 1.5);
	vec2 off = vec2(sway * mix(0.0006, 0.0035, near), heave * mix(0.0008, 0.0085, near)) * strength;
	vec4 base = texture(TEXTURE, uv);
	vec4 moved = texture(TEXTURE, uv + off * band);
	float m = band * water_mask(base) * water_mask(moved);
	vec4 col = mix(base, moved, m);
	// 반짝임: 원래 밝은 물결 픽셀만 자리마다 다른 박자로 은은하게
	float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	float hi = smoothstep(0.62, 0.85, lum) * m;
	float cell = hash(floor(uv * vec2(90.0, 260.0)));
	float tw = 0.5 + 0.5 * sin(TIME * (1.2 + cell * 2.0) + cell * 6.28);
	col.rgb += hi * (tw - 0.45) * 0.3;
	COLOR = col * v_modulate;
}
