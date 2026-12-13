shader_type spatial;
// Morro ao fundo (D-057): casinhas coladas umas nas outras subindo o morro,
// com mato verde no alto. Visto de longe, por código.

varying vec3 mundo;
varying vec3 nmundo;
uniform float topo_verde = 38.0;
uniform bool so_mata = false;   // D-065: morro só de mata (praia), sem casinhas
uniform float areia_ate = -10000.0;   // D-150: abaixo disso é areia (a praia lá embaixo do morro)

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(12.9898, 78.233))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1, 0), vec2(12.9898, 78.233))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(12.9898, 78.233))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1, 1), vec2(12.9898, 78.233))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// D-239: copas de árvore (célula = uma copa: clara no meio, vão escuro na borda)
vec3 copas(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 h = fract(sin(vec2(dot(i + g, vec2(127.1, 311.7)), dot(i + g, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(g + 0.15 + h * 0.7 - f);
			if (d < d1) { d2 = d1; d1 = d; id = h.x; }
			else if (d < d2) { d2 = d; }
		}
	}
	return vec3(d1, d2 - d1, id);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nmundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c;
	if (so_mata) {
		// mata atlântica: copas em tons misturados, mais clara no alto
		vec2 q = mundo.xz * 0.12 + vec2(mundo.y * 0.05);
		float n = ruido(q * 0.3) * 0.6 + ruido(q) * 0.4;
		// D-239: copas de ~8 m (como a mata dos morros do Manda Busca)
		vec3 cp = copas(vec2(mundo.x, mundo.z * 0.7 + mundo.y * 0.7) / 16.0);
		float copa = 1.0 - smoothstep(0.15, 0.95, cp.x) * 0.8 + 0.15 * smoothstep(0.0, 0.3, cp.y);
		c = mix(vec3(0.08, 0.25, 0.08), vec3(0.27, 0.47, 0.14), cp.z * 0.6 + n * 0.4);
		c *= 0.72 + 0.38 * copa;
		c *= 0.9 + 0.2 * clamp(mundo.y / 120.0, 0.0, 1.0);
		// pedra nas encostas íngremes (D-075), como os paredões dos morros do Rio
		float pedra = smoothstep(0.35, 0.6, 1.0 - nmundo.y + (ruido(mundo.xy * 0.05) - 0.5) * 0.3);
		c = mix(c, vec3(0.42, 0.4, 0.37) * (0.8 + 0.35 * n), pedra);
	} else {
		vec2 cel = vec2(mundo.x / 6.0, mundo.y / 4.5 + floor(mundo.z / 12.0) * 0.37);
		vec2 i = floor(cel);
		vec2 f = fract(cel);
		float h = hash(i);
		if (h < 0.2) c = vec3(0.86, 0.82, 0.72);
		else if (h < 0.4) c = vec3(0.7, 0.38, 0.25);
		else if (h < 0.55) c = vec3(0.92, 0.72, 0.45);
		else if (h < 0.7) c = vec3(0.6, 0.66, 0.72);
		else if (h < 0.85) c = vec3(0.78, 0.5, 0.42);
		else c = vec3(0.95, 0.93, 0.88);
		if (f.y > 0.82) c *= 0.55;                      // laje/sombra
		if (f.x > 0.35 && f.x < 0.6 && f.y > 0.3 && f.y < 0.6) c *= 0.35;  // janela
		float verde = smoothstep(topo_verde - 12.0, topo_verde + 6.0, mundo.y + hash(i * 0.37) * 10.0);
		c = mix(c, mix(vec3(0.16, 0.32, 0.14), vec3(0.24, 0.42, 0.18), hash(i * 1.7)), verde);
		c *= 0.8;
	}
	if (mundo.y < areia_ate) {
		// areia da praia (com a faixa molhada mais escura perto da água)
		float molhada = smoothstep(areia_ate - 2.0, areia_ate - 3.4, mundo.y);
		c = mix(vec3(0.86, 0.78, 0.6), vec3(0.62, 0.55, 0.42), molhada) * (0.92 + 0.08 * ruido(mundo.xz * 0.3));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;   // D-233
}
