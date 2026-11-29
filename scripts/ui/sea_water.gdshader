shader_type canvas_item;
// 배경 그림의 바다만 물결치게 한다 (새로 그리지 않고 받은 그림을 움직인다).
//
// 11-29 사용자: 바다를 위아래로 밀었더니 방파제까지 움직였다. 물결만 표현해 달라.
// - 움직이는 곳은 물 마스크(water_mask, tools/make_water_mask.py)가 흰 곳뿐이다. 색으로 고르지 않는다
//   (테트라포드 남색 외곽선, 젖은 바닥이 물로 잡히던 문제)
// - 위아래로는 밀지 않는다. 옆으로만 1~3px 느리게 일렁인다 (가까울수록 조금 더)
// - 그림 속 흰 물결 줄이 먼바다에서 발밑 쪽으로 차례로 밝아졌다 잦아든다: 물결이 밀려오는 느낌.
//   어두운 물 바탕에는 띠나 무늬를 얹지 않는다
// - 세기(strength)는 날씨마다 다르다 (Spots.wave_strength)

uniform float water_top = 0.345;
uniform float water_bottom = 0.70;
uniform float strength = 1.0;
uniform sampler2D water_mask : filter_linear, repeat_disable;

varying vec4 v_modulate; // 그리기 색(투명도). fragment의 COLOR에는 그림 색이 이미 곱해져 있어서 따로 받는다

void vertex() {
	v_modulate = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec4 base = texture(TEXTURE, uv);
	float m0 = texture(water_mask, uv).r;
	if (m0 <= 0.001) {
		COLOR = base * v_modulate;
	} else {
		float depth = clamp((uv.y - water_top) / (water_bottom - water_top), 0.0, 1.0); // 0 먼 물, 1 가까운 물
		float t = TIME;
		// 옆으로 일렁임: 줄마다 박자가 조금씩 다르다
		float sway = sin(uv.y * mix(420.0, 140.0, depth) - t * 1.3 + sin(uv.x * 7.0 + t * 0.3) * 1.2);
		vec2 off = vec2(sway * mix(0.0012, 0.0034, depth) * strength, 0.0);
		vec2 uv2 = uv + off * m0;
		float m = min(m0, texture(water_mask, uv2).r);
		vec4 col = mix(base, texture(TEXTURE, uv2), m);
		// 밀려오는 물결: 밝은 물결 줄만 차례로 밝아졌다 잦아든다
		float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		float crest = smoothstep(0.55, 0.85, lum) * m;
		float roll = sin(depth * 16.0 - t * 1.6 + sin(uv.x * 6.0 + t * 0.2) * 0.8);
		col.rgb += crest * (roll * 0.5 + 0.15) * 0.32 * strength;
		// 잔 반짝임: 물결 줄 위에서 자리마다 다른 박자로
		float cell = hash(floor(uv * vec2(110.0, 300.0)));
		float tw = pow(0.5 + 0.5 * sin(t * (1.4 + cell * 2.2) + cell * 6.28), 6.0);
		col.rgb += crest * tw * 0.25;
		COLOR = col * v_modulate;
	}
}
