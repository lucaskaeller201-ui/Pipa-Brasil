shader_type spatial;
// D-352: madeira da cerca (sem textura, leve no iPhone): veios ao longo da
// tábua (UV.x ao longo, UV.y de lado a lado), nós escuros de vez em quando,
// a cor de cada tábua vem da malha (COLOR: tábua nova, velha, acinzentada).
render_mode diffuse_lambert, specular_disabled;

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rv(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), u.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 uv = UV;
	float torto = rv(vec2(uv.x * 0.9, uv.y * 2.0)) * 2.5;
	float veio = sin((uv.y * 9.0 + torto) * 6.2832) * 0.5 + 0.5;
	veio = pow(veio, 3.0);
	float fibra = rv(vec2(uv.x * 40.0, uv.y * 60.0));
	vec2 cel = floor(uv * vec2(1.6, 1.0));
	vec2 dentro = fract(uv * vec2(1.6, 1.0)) - vec2(0.5);
	float no = step(0.8, h1(cel + 3.1)) * smoothstep(0.16, 0.05, length(dentro * vec2(1.6, 3.0)));
	vec3 c = COLOR.rgb;
	c *= 0.82 + 0.18 * fibra;
	c = mix(c, c * 0.62, veio * 0.55);
	c = mix(c, c * 0.35, no);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
