shader_type spatial;
render_mode fog_disabled;   // a névoa da cidade apagava a pedra e a mata (ficava um bege só)
// D-226: morros da Praia como os do Rio: paredão de pedra (granito cinza
// com veios escuros de chuva) onde é íngreme, mata verde onde dá para
// segurar terra (encosta mais deitada e o pé do morro).

uniform vec3 pedra : source_color = vec3(0.62, 0.61, 0.58);   // D-233: granito mais claro (contra o sol ficava quase preto)
uniform vec3 pedra_escura : source_color = vec3(0.38, 0.36, 0.33);
uniform vec3 mata : source_color = vec3(0.13, 0.27, 0.1);
uniform vec3 mata_clara : source_color = vec3(0.28, 0.42, 0.16);
uniform vec3 ar : source_color = vec3(0.7, 0.75, 0.85);   // cor do ar longe (a névoa do horizonte)
uniform float ar_forca = 0.42;

varying vec3 n_mundo;
varying vec3 p_mundo;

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

// D-266: copas de árvore vistas de longe: cada célula é uma copa (centro
// claro, borda escura entre uma copa e outra)
float copas(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(fract(sin(dot(i + g, vec2(127.1, 311.7))) * 43758.5453), fract(sin(dot(i + g, vec2(269.5, 183.3))) * 43758.5453));
			d = min(d, length(g + o * 0.8 + 0.1 - f));
		}
	}
	return d;
}

void vertex() {
	n_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float deitado = n_mundo.y;   // 1 = plano, 0 = paredão
	float az = atan(p_mundo.x, p_mundo.z);
	float r1 = ruido(vec2(az * 70.0, p_mundo.y * 0.015));
	float r2 = ruido(p_mundo.xz * 0.04 + p_mundo.y * 0.02);
	// mata: encosta deitada ou pé do morro; o limite é recortado pelo ruído
	float tem_mata = smoothstep(0.38, 0.56, deitado + (r2 - 0.5) * 0.4);
	tem_mata = max(tem_mata, smoothstep(75.0, 40.0, p_mundo.y + (r2 - 0.5) * 60.0));
	// veios de chuva escorrendo no granito (listras na vertical)
	float veio = smoothstep(0.55, 0.85, r1);
	vec3 rocha = mix(pedra, pedra_escura, veio * 0.5 + (1.0 - deitado) * 0.12);
	rocha *= 0.9 + r2 * 0.2;
	// D-266: placas de granito descascando (faixas inclinadas mais claras) e
	// manchas de líquen escuro onde a água escorre menos
	float placa = smoothstep(0.62, 0.7, ruido(vec2(az * 14.0 + p_mundo.y * 0.02, p_mundo.y * 0.05)));
	rocha = mix(rocha, rocha * 1.14, placa * (1.0 - deitado));
	float liquen = smoothstep(0.6, 0.75, ruido(p_mundo.xz * 0.09 + p_mundo.y * 0.07));
	rocha = mix(rocha, vec3(0.3, 0.32, 0.26), liquen * 0.45);
	vec3 verde = mix(mata, mata_clara, ruido(p_mundo.xz * 0.12));
	// D-266: a mata em copas (antes era uma mancha verde lisa)
	vec2 pc = (p_mundo.xz + vec2(p_mundo.y * 0.7, -p_mundo.y * 0.4)) * 0.16;
	float cp = copas(pc);
	float cp2 = copas(pc * 2.3 + 7.0);
	verde *= mix(1.22, 0.58, smoothstep(0.15, 0.85, cp)) * mix(1.06, 0.9, smoothstep(0.3, 0.8, cp2));
	verde = mix(verde, verde * vec3(1.15, 1.08, 0.8), step(0.86, fract(sin(dot(floor(pc), vec2(12.9, 78.2))) * 4375.5)));   // umas copas mais amarelas
	// D-358: rente ao mar é costão de pedra (a mata não desce até a água), a
	// pedra molhada escurece e o mar bate em espuma (a ilha não "flutua")
	float costao = smoothstep(4.0, 10.0, p_mundo.y + (r2 - 0.5) * 6.0);
	tem_mata *= costao;
	float molhada = 1.0 - smoothstep(0.4, 2.6, p_mundo.y + (r1 - 0.5) * 1.2 - 0.5 * sin(TIME * 0.9 + az * 7.0));
	rocha = mix(rocha, rocha * vec3(0.38, 0.4, 0.4), molhada);
	vec3 cor = mix(rocha, verde, tem_mata);
	float bate = 1.0 - smoothstep(0.0, 0.9, p_mundo.y - 0.05 - 0.45 * (0.5 + 0.5 * sin(TIME * 0.9 + az * 7.0)) - (r1 - 0.5) * 0.6);
	cor = mix(cor, vec3(0.92, 0.95, 0.96), bate * 0.9);
	// um véu de ar (de longe as cores ficam mais claras e azuladas), mais no pé
	float veu = ar_forca * (1.0 - 0.4 * smoothstep(0.0, 160.0, p_mundo.y));
	ALBEDO = cor * (1.0 - veu);
	// de longe a sombra nunca fica preta: o ar entre você e o morro clareia
	EMISSION = ar * veu * 0.9 + cor * 0.14;
	ROUGHNESS = mix(0.75, 0.95, tem_mata);
	SPECULAR = 0.25;   // D-233
}
