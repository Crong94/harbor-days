shader_type canvas_item;
// 펄 윗면. mask(Flat.Patch.data)만큼 벗겨진다. 벗겨진 가장자리는 도톰하게 보이도록 그늘과 밝은 테를 준다

uniform sampler2D mask : filter_linear;
uniform vec2 span = vec2(720.0, 1280.0); // 마스크가 덮는 크기
varying vec2 px;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	px = VERTEX;
}

void fragment() {
	float n = (noise(px / 17.0) - 0.5) * 0.16;
	float m = texture(mask, px / span).r;
	float v = m + n * smoothstep(0.02, 0.3, m);
	vec4 c = texture(TEXTURE, UV);
	// 얇아진 펄은 조금 어둡다. 구멍 가장자리에는 밝은 테
	c.rgb *= 1.0 - 0.16 * smoothstep(0.08, 0.4, v);
	c.rgb += 0.10 * smoothstep(0.38, 0.46, v);
	// 아래쪽 가장자리 바깥은 안쪽으로 그늘을 드리운다
	float hole = smoothstep(0.47, 0.52, v);
	float up = texture(mask, (px - vec2(0.0, 11.0)) / span).r;
	float shade = hole * (1.0 - smoothstep(0.4, 0.62, up)) * 0.38;
	COLOR = vec4(mix(c.rgb, vec3(0.20, 0.13, 0.12), hole), mix(1.0, shade, hole));
}
