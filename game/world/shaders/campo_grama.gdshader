shader_type spatial;
// D-268: gramado do campo de várzea. Antes eram faixas de verde liso
// (de longe, um verde-limão chapado). Agora: faixas de corte claras e escuras
// (como campo aparado), grão de grama, manchas de grama mais seca e a terra
// pisada à mostra na pequena área, na marca do pênalti e no meio-campo, onde
// a bola mais rola. Sem textura: só contas.

uniform vec3 centro = vec3(0.0);
uniform vec2 tam = vec2(60.0, 100.0);
uniform float faixas = 10.0;

varying vec3 mundo;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz - centro.xz;
	float px = max(length(fwidth(mundo.xz)), 1e-4);
	// faixas de corte (ao longo do comprimento)
	float k = floor((p.y + (tam.y + 3.0) * 0.5) / ((tam.y + 3.0) / faixas));
	float clara = mod(k, 2.0);
	vec3 g = mix(vec3(0.17, 0.29, 0.11), vec3(0.22, 0.35, 0.13), clara);   // menos "verde-limão" no sol
	// grão (some de longe para não cintilar) e manchas
	float grao = mix(0.5, hash(floor(mundo.xz * 12.0)), 1.0 - smoothstep(0.05, 0.25, px));
	g *= 0.9 + 0.2 * grao;
	float m = ruido(p * 0.09 + 3.0) * 0.6 + ruido(p * 0.3) * 0.4;
	g = mix(g, vec3(0.42, 0.42, 0.2), smoothstep(0.55, 0.85, m) * 0.55);   // grama mais seca
	g *= 0.92 + 0.12 * ruido(p * 0.04);
	// terra pisada: nas duas pequenas áreas, nas marcas do pênalti e no meio
	float pis = 0.0;
	for (int lado = -1; lado <= 1; lado += 2) {
		float zg = float(lado) * tam.y * 0.5;
		vec2 d = vec2(p.x / 9.0, (p.y - zg) / 6.0);
		pis = max(pis, 1.0 - smoothstep(0.55, 1.0, length(d)));
		vec2 d2 = vec2(p.x / 3.5, (p.y - zg + float(lado) * 11.0) / 3.0);
		pis = max(pis, (1.0 - smoothstep(0.4, 1.0, length(d2))) * 0.8);
	}
	pis = max(pis, (1.0 - smoothstep(0.3, 1.0, length(p / vec2(5.0, 4.0)))) * 0.7);
	pis *= smoothstep(0.25, 0.6, ruido(p * 0.6) + pis * 0.3);
	vec3 terra = vec3(0.46, 0.35, 0.24) * (0.9 + 0.2 * ruido(p * 2.0));
	vec3 c = mix(g, terra, clamp(pis, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 1.0, pis);
	SPECULAR = 0.25;
}
