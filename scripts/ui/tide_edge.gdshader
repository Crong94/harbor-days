shader_type canvas_item;
// 갯벌에 차오르는 물 (판정 표시: 이 아래로 잠긴 곳은 못 캔다). 색은 bg_mud_top의 물웅덩이에 맞춘다

uniform float edge = 0.0; // 물 끝 높이(px)
varying vec2 px;

void vertex() {
	px = VERTEX;
}

void fragment() {
	float e = edge + sin(px.x / 92.0 + TIME * 0.8) * 9.0 + sin(px.x / 41.0 - TIME * 1.2) * 4.0 + sin(TIME * 1.3) * 6.0;
	float d = e - px.y; // 0보다 크면 물속
	// 젖은 펄
	vec4 c = vec4(0.36, 0.25, 0.17, 0.30 * smoothstep(-44.0, -4.0, d));
	// 물가 외곽선, 밝은 테, 물
	c = mix(c, vec4(0.56, 0.45, 0.34, 0.9), smoothstep(-5.0, -3.0, d));
	c = mix(c, vec4(0.80, 0.91, 0.99, 0.97), smoothstep(0.0, 1.5, d));
	float rim = 15.0 + sin(px.x / 58.0 + TIME * 0.5) * 6.0;
	c = mix(c, vec4(0.525, 0.73, 0.91, 0.90), smoothstep(rim, rim + 1.5, d));
	// 물속 잔물결
	float row = px.y / 58.0 + sin(px.x / 120.0 + TIME * 0.4) * 0.35 - TIME * 0.12;
	float dash = sin(px.x / 64.0 + floor(row) * 2.4 + TIME * 0.3);
	float line = smoothstep(0.045, 0.02, abs(fract(row) - 0.5)) * smoothstep(0.45, 0.6, dash) * smoothstep(rim + 14.0, rim + 30.0, d);
	c.rgb = mix(c.rgb, vec3(0.80, 0.91, 0.99), line * 0.8);
	COLOR = c;
}
