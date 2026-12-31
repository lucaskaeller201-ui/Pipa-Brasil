shader_type spatial;
// D-358: coqueiro balançando com o vento. O tronco enverga (mais no alto) com
// as rajadas e as folhas tremem nas pontas. É só o desenho: os obstáculos
// (onde a linha enrosca) continuam onde estavam.
render_mode cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta = vec3(1.28, 1.42, 1.0);   // o verde um pouco mais vivo (D-233), já linear
uniform float corte : hint_range(0.0, 1.0) = 0.45;
uniform float balanco = 1.0;
uniform vec2 vento = vec2(0.55, 0.83);
uniform vec3 pe_local = vec3(0.0);   // o pé do tronco, no espaço da malha

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = (MODEL_MATRIX * vec4(pe_local, 1.0)).xyz;
	float h = max(w.y - o.y, 0.0);
	float k = clamp(h / 9.0, 0.0, 1.3);
	float fase = dot(o.xz, vec2(0.13, 0.17));
	vec2 vd = normalize(vento);
	// enverga para onde o vento vai, com rajadas (nunca para de mexer)
	float rajada = 0.35 + sin(TIME * 0.9 + fase) * 0.45 + sin(TIME * 1.7 + fase * 1.3) * 0.2;
	vec3 dw = vec3(vd.x, 0.0, vd.y) * rajada * 0.32 * k * k * balanco;
	// as folhas tremem, mais nas pontas (longe do meio da copa)
	float folha = smoothstep(5.0, 8.0, h);
	float tremor = sin(TIME * 4.3 + dot(w.xz, vec2(1.7, 1.3)) + w.y * 0.8) * 0.07
		+ sin(TIME * 7.3 + dot(w.xz, vec2(-2.1, 1.1))) * 0.035;
	dw += vec3(tremor * 0.6, tremor, -tremor * 0.4) * folha * balanco;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * dw;
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * tinta;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = corte;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
