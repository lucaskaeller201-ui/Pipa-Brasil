shader_type spatial;
// Mar da praia (D-063): ondinhas por código, brilho do sol na água e espuma
// perto da areia. Leve: sem textura e sem reflexo em tempo real.
//
// D-245 (etapa 4 do plano visual): turquesa liso, como no Manda Busca. Na
// beira a água é rasa: deixa ver a areia molhada por baixo (mistura com a cor
// da areia, sem transparência de verdade, que pesa no celular), depois
// turquesa claro e, longe, azul mais fundo.
//
// D-267: ondas que chegam e quebram, e a água que sobe na areia e volta.
// - A beira da malha (a fileira de pontos do lado da areia) anda: sobe na
//   areia depressa e volta devagar, cada trecho da praia no seu tempo; a água
//   cobre a areia de verdade (sem transparência e sem descartar pontos).
// - Na ponta da água que sobe, uma franja de espuma recortada; quando volta,
//   fica uma renda de espuma rala.
// - Mar adentro, cristas de onda vindo para a praia (faixas mais claras) que
//   viram espuma na arrebentação.

uniform vec3 fundo : source_color = vec3(0.04, 0.32, 0.46);
uniform vec3 raso : source_color = vec3(0.14, 0.64, 0.64);
uniform vec3 areia : source_color = vec3(0.42, 0.33, 0.22);
uniform float beira = -95.0;     // z da beira da areia
uniform float subida = 5.0;      // D-267: quanto a água sobe na areia (m)

varying vec3 mundo;

float hash1(float n) {
	return fract(sin(n) * 43758.5453);
}

float ruido1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash1(i), hash1(i + 1.0), f);
}

float ruido2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash1(dot(i, vec2(1.0, 57.0)));
	float b = hash1(dot(i + vec2(1.0, 0.0), vec2(1.0, 57.0)));
	float c = hash1(dot(i + vec2(0.0, 1.0), vec2(1.0, 57.0)));
	float d = hash1(dot(i + vec2(1.0, 1.0), vec2(1.0, 57.0)));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float onda(vec2 p, vec2 d, float freq, float vel) {
	return sin(dot(p, d) * freq + TIME * vel);
}

// D-267: quanto a água subiu na areia (m) neste x, agora. Sobe em ~1/3 do
// ciclo e volta no resto (como a onda de verdade); o tempo de cada trecho
// muda devagar ao longo da praia, e umas ondas sobem mais que outras.
float lavada(float x) {
	float ciclo = 7.5;
	float fase_x = ruido1(x * 0.018) * 2.2 + x * 0.004;
	float t = TIME / ciclo + fase_x;
	float k = floor(t);
	float ph = fract(t);
	float sobe = smoothstep(0.0, 0.3, ph);
	float desce = 1.0 - smoothstep(0.3, 1.0, ph);
	float forca = 0.55 + 0.45 * hash1(k * 7.1 + floor(x * 0.02));
	return min(sobe, desce) * subida * forca * (0.75 + 0.25 * ruido1(x * 0.11 + k));
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// a fileira de pontos da beira (do lado da areia) sobe na areia
	if (w.z > beira - 0.5) {
		w.z = beira + lavada(w.x);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	}
	mundo = w;
}

void fragment() {
	vec2 p = mundo.xz;
	float px = max(length(fwidth(p)), 1e-4);
	// inclinação das ondas (derivadas de três senos), mais suave
	float dx = cos(p.x * 0.35 + TIME * 1.1) * 0.35 * 0.12 + cos((p.x + p.y) * 0.9 + TIME * 1.7) * 0.9 * 0.035;
	float dz = cos(p.y * 0.42 + TIME * 1.3) * 0.42 * 0.14 + cos((p.x + p.y) * 0.9 + TIME * 1.7) * 0.9 * 0.035;
	// D-268: longe (cada ponto da tela cobre muitos metros) as ondinhas viravam
	// listras tremidas: somem aos poucos com a distância
	float liso = 1.0 - smoothstep(0.12, 0.9, px);
	dx *= liso;
	dz *= liso;
	float dist = beira - p.y;   // m mar adentro (negativo: água em cima da areia)
	// D-267: cristas vindo para a praia (a cada ~11 m), tortas pelo ruído
	float torto = ruido1(p.x * 0.03) * 6.0 + ruido1(p.x * 0.1) * 1.5;
	float fase = (dist + torto) / 11.0 + TIME * 0.13;
	float crista = smoothstep(0.82, 0.97, fract(fase)) * (1.0 - smoothstep(0.97, 1.0, fract(fase)));
	float perto = smoothstep(55.0, 18.0, dist) * smoothstep(1.0, 6.0, dist);
	dz += crista * perto * 0.35;   // a frente da onda fica inclinada
	vec3 n_mundo = normalize(vec3(-dx, 1.0, -dz));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
	vec3 c = mix(raso, fundo, smoothstep(6.0, 70.0, dist));
	// água rasa na beira: a areia aparece por baixo
	c = mix(mix(areia, raso, 0.55), c, smoothstep(0.0, 7.0, dist));
	// em cima da areia: lâmina d'água (a areia molhada quase toda à mostra)
	float lamina = 1.0 - smoothstep(-0.5, 1.5, dist);
	c = mix(c, mix(areia * 0.85, raso, 0.28), lamina);
	// a crista clareia o verde-água (luz atravessando a onda)
	c = mix(c, raso * 1.35 + vec3(0.04), crista * perto * 0.6);
	// arrebentação: a crista vira espuma entre 4 e 14 m da areia
	float quebra = smoothstep(16.0, 9.0, dist) * smoothstep(2.0, 5.0, dist);
	float esp_quebra = crista * quebra * smoothstep(0.35, 0.65, ruido2(p * vec2(0.5, 1.4) + vec2(0.0, TIME * 0.3)));
	// franja na ponta da água que sobe (onde ela está agora)
	float ponta = -lavada(p.x);
	float d_ponta = dist - ponta;   // 0 na ponta, positivo para o mar
	float franja = 1.0 - smoothstep(0.0, 0.9 + ruido1(p.x * 0.7) * 0.8, d_ponta);
	franja *= smoothstep(-px * 2.0, px * 2.0, d_ponta);
	// renda: espuma rala que fica atrás (manchas que somem devagar)
	float renda = smoothstep(0.55, 0.72, ruido2(p * vec2(0.7, 1.1) + vec2(TIME * 0.05, 0.0)));
	renda *= smoothstep(-subida, 0.0, dist) * (1.0 - smoothstep(2.0, 7.0, dist)) * 0.6;
	float espuma = clamp(max(max(franja, esp_quebra), renda), 0.0, 1.0);
	c = mix(c, vec3(0.95, 0.97, 0.98), espuma);
	ALBEDO = c;
	ROUGHNESS = mix(0.1, 0.9, espuma);
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
