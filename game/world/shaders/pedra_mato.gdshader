shader_type spatial;
render_mode fog_disabled;   // a névoa da cidade apagava a pedra e a mata (ficava um bege só)
// D-226: morros da Praia como os do Rio: paredão de pedra (granito cinza
// com veios escuros de chuva) onde é íngreme, mata verde onde dá para
// segurar terra (encosta mais deitada e o pé do morro).

uniform vec3 pedra : source_color = vec3(0.62, 0.61, 0.58);   // D-233: granito mais claro (contra o sol ficava quase preto)
uniform vec3 pedra_escura : source_color = vec3(0.38, 0.36, 0.33);
uniform vec3 mata : source_color = vec3(0.1, 0.3, 0.09);
uniform vec3 mata_clara : source_color = vec3(0.3, 0.5, 0.15);
uniform vec3 ar : source_color = vec3(0.7, 0.75, 0.85);   // cor do ar longe (a névoa do horizonte)
uniform float ar_forca = 0.26;   // D-239: era 0,42 (os morros ficavam cinza-lavados)

varying vec3 n_mundo;
varying vec3 p_mundo;
varying vec2 p_cil;   // D-239: posição "desenrolada" na encosta (arco, altura) para as copas

// D-239: copas de árvore (como a mata dos morros do Manda Busca): cada célula
// é uma copa redonda, clara no meio e escura na borda (o vão entre as árvores)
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

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	n_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	p_cil = vec2(atan(VERTEX.x, VERTEX.z) * max(length(VERTEX.xz), 20.0), VERTEX.y);
}

void fragment() {
	float deitado = n_mundo.y;   // 1 = plano, 0 = paredão
	float az = atan(p_mundo.x, p_mundo.z);
	float r1 = ruido(vec2(az * 70.0, p_mundo.y * 0.015));
	float r2 = ruido(p_mundo.xz * 0.04 + p_mundo.y * 0.02);
	// mata: encosta deitada ou pé do morro; o limite é recortado pelo ruído
	float tem_mata = smoothstep(0.1, 0.3, deitado + (r2 - 0.5) * 0.4);   // D-239: mais mata, menos pedra
	tem_mata = max(tem_mata, smoothstep(75.0, 40.0, p_mundo.y + (r2 - 0.5) * 60.0));
	// veios de chuva escorrendo no granito (listras na vertical)
	float veio = smoothstep(0.55, 0.85, r1);
	vec3 rocha = mix(pedra, pedra_escura, veio * 0.5 + (1.0 - deitado) * 0.12);
	rocha *= 0.9 + r2 * 0.2;
	// copas: células de ~7 m; o meio da copa pega luz, a borda fica na sombra
	vec3 cp = copas(p_cil / vec2(16.0, 13.0));   // de longe, copa pequena vira chuvisco
	float copa = 1.0 - smoothstep(0.15, 0.95, cp.x) * 0.8 + 0.15 * smoothstep(0.0, 0.3, cp.y);
	vec3 verde = mix(mata, mata_clara, cp.z * 0.7 + ruido(p_mundo.xz * 0.05) * 0.3);
	verde *= 0.72 + 0.38 * copa;
	vec3 cor = mix(rocha, verde, tem_mata);
	// um véu de ar (de longe as cores ficam mais claras e azuladas), mais no pé
	float veu = ar_forca * (1.0 - 0.4 * smoothstep(0.0, 160.0, p_mundo.y));
	ALBEDO = cor * (1.0 - veu);
	// de longe a sombra nunca fica preta: o ar entre você e o morro clareia
	EMISSION = ar * veu * 0.9 + cor * 0.14;
	ROUGHNESS = mix(0.75, 0.95, tem_mata);
	SPECULAR = 0.25;   // D-233
}
