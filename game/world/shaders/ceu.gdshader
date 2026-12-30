shader_type sky;
// Céu de fim de tarde (D-057): degradê, sol com brilho e nuvens que andam.
// Tudo por código (sem textura), roda no navegador (Compatibility).

uniform vec3 topo : source_color = vec3(0.13, 0.24, 0.52);
uniform vec3 horizonte : source_color = vec3(1.0, 0.58, 0.28);
uniform vec3 baixo : source_color = vec3(0.32, 0.22, 0.16);
uniform float cobertura = 0.5;
// D-150: noite de verdade — céu azul de começo de noite (não preto), muitas
// estrelas (várias camadas, piscando de leve, mais no alto), uma faixa leve da
// Via Láctea, e a lua com disco nítido e halo contido (não ofusca).
uniform float noite = 0.0;
uniform float lua_forca = 1.0;
// D-352: tempestade (nuvens de chuva escuras) e o clarão do relâmpago
uniform float tempestade = 0.0;
uniform float relampago = 0.0;
uniform vec3 raio_dir = vec3(0.0, 0.3, -1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// estrelas numa grade de direções: cada célula tem no máximo uma estrela, de
// tamanho e brilho sorteados; `escala` = quantas células por radiano
float estrelas(vec3 d, float escala, float limiar) {
	vec3 p = d * escala;
	vec3 c = floor(p);
	float h = hash3(c);
	if (h < limiar) return 0.0;
	vec3 centro = c + vec3(hash3(c + 1.3), hash3(c + 7.1), hash3(c + 3.7));
	float dist = length(p - centro);
	float tam = mix(0.1, 0.24, hash3(c + 9.9));
	float brilho = pow((h - limiar) / (1.0 - limiar), 2.0);
	float pisca = 0.75 + 0.25 * sin(TIME * (1.5 + 3.0 * hash3(c + 4.4)) + h * 60.0);
	return smoothstep(tam, 0.0, dist) * (0.6 + 2.6 * brilho) * pisca;
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// Densidade das nuvens (D-065): ruído "dobrado" (domain warp) dá formas de
// cúmulo, com bordas fofas, em vez de manchas.
float densidade(vec2 uv, float cob) {
	vec2 w = vec2(fbm(uv * 0.7 + vec2(TIME * 0.004, 0.0)), fbm(uv * 0.7 + vec2(5.2, 1.3)));
	float n = fbm(uv + w * 1.4);
	return smoothstep(1.0 - cob, 1.0 - cob + 0.32, n);
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 cor;
	// D-166: a luz do céu (radiância, 6 lados) é recalculada a cada quadro
	// porque o céu usa TIME (nuvens e estrelas): ali basta o degradê, sem
	// nuvens nem estrelas (era um custo fixo grande por quadro no iPhone)
	if (AT_CUBEMAP_PASS) {
		COLOR = h >= 0.0 ? mix(horizonte, topo, pow(clamp(h, 0.0, 1.0), 0.42)) : baixo;
		COLOR = mix(COLOR, vec3(0.25, 0.27, 0.3) * mix(1.0, 0.3, noite), clamp(tempestade, 0.0, 1.0)) + vec3(0.5, 0.55, 0.7) * relampago * 0.4;
	} else {
		if (h >= 0.0) {
			float t = pow(clamp(h, 0.0, 1.0), 0.42);
			cor = mix(horizonte, topo, t);
			float sol = 0.0;
			vec3 cor_sol = vec3(1.0, 0.8, 0.55);
			if (LIGHT0_ENABLED) {
				sol = max(dot(d, LIGHT0_DIRECTION), 0.0);
				cor_sol = LIGHT0_COLOR;
				if (noite > 0.5) {
					// lua: disco nítido (com manchas leves) e halo pequeno
					float disco = smoothstep(0.99955, 0.99975, sol);
					float manchas = 0.85 + 0.15 * ruido((d.xz - LIGHT0_DIRECTION.xz) * 900.0);
					cor += vec3(0.95, 0.96, 1.0) * disco * 1.6 * lua_forca * manchas;
					cor += cor_sol * (pow(sol, 400.0) * 0.35 + pow(sol, 40.0) * 0.08) * lua_forca;
				} else {
					cor += cor_sol * (pow(sol, 900.0) * 6.0 + pow(sol, 18.0) * 0.45 + pow(sol, 3.0) * 0.12);
				}
			}
			if (noite > 0.5) {
				// estrelas: muitas, mais fortes no alto, somem perto do horizonte e da lua
				float alto = smoothstep(0.02, 0.35, h);
				float perto_lua = LIGHT0_ENABLED ? smoothstep(0.995, 0.97, max(dot(d, LIGHT0_DIRECTION), 0.0)) : 1.0;
				float via = exp(-pow(dot(d, normalize(vec3(0.45, 0.25, 0.86))) * 3.2, 2.0));
				float e = estrelas(d, 150.0, 0.9) + estrelas(d, 300.0, 0.9) * 0.75 + estrelas(d, 560.0, 0.92) * (0.5 + 0.8 * via);
				cor += vec3(0.85, 0.9, 1.0) * e * alto * perto_lua;
				// Via Láctea: faixa de poeira clarinha
				cor += vec3(0.08, 0.09, 0.13) * via * fbm(d.xz * 9.0 + d.y * 3.0) * alto * perto_lua;
			}
			vec2 uv = d.xz / max(h, 0.06) * 0.55 + vec2(TIME * 0.008, TIME * 0.003);
			float nuvem = densidade(uv, cobertura) * smoothstep(0.0, 0.12, h);
			// luz na nuvem: um passo na direção do sol — onde há mais nuvem entre
			// o ponto e o sol, a nuvem fica mais escura (barriga cinza, topo claro)
			vec2 para_sol = normalize(LIGHT0_DIRECTION.xz + vec2(0.0001)) * 0.18;
			float sombra = densidade(uv + para_sol, cobertura);
			vec3 claro = mix(vec3(1.0, 0.7, 0.52), vec3(1.0, 0.98, 0.95), clamp(h * 2.5, 0.0, 1.0));
			if (noite > 0.5) {
				claro = vec3(0.16, 0.2, 0.32);   // nuvem de noite: cinza-azulada, iluminada pela lua
			}
			vec3 escuro = mix(horizonte * 0.55, topo * 0.6 + vec3(0.25), 0.5);
			vec3 cor_nuvem = mix(claro, escuro, clamp(sombra * 0.75 - nuvem * 0.15, 0.0, 1.0));
			// borda prateada perto do sol
			cor_nuvem += cor_sol * pow(sol, 8.0) * (1.0 - nuvem) * 1.2;
			cor = mix(cor, cor_nuvem, nuvem * (noite > 0.5 ? 0.85 : 0.92));
		} else {
			cor = mix(horizonte * 0.75, baixo, clamp(-h * 5.0, 0.0, 1.0));
		}
		if (tempestade > 0.0 || relampago > 0.0) {
			// D-352: o céu fecha de nuvem de chuva (cinza-chumbo, com volumes)
			float hh = max(h, 0.0);
			vec2 p = d.xz / (hh + 0.12) * 0.75 + vec2(TIME * 0.012, TIME * 0.004);
			float n = fbm(p + vec2(fbm(p * 0.6), fbm(p * 0.6 + 4.0)) * 1.5);
			float grossa = smoothstep(0.25, 0.85, n);
			vec3 barriga = mix(vec3(0.30, 0.32, 0.36), vec3(0.11, 0.12, 0.145), grossa);
			barriga = mix(barriga, vec3(0.36, 0.38, 0.41), smoothstep(0.32, 0.0, h) * 0.7);
			barriga *= mix(1.0, 0.3, noite);
			float lado = pow(max(dot(normalize(d), normalize(raio_dir)) * 0.5 + 0.5, 0.0), 3.0);
			barriga += vec3(0.75, 0.8, 1.0) * relampago * (0.25 + 1.4 * lado) * (0.5 + 0.7 * (1.0 - grossa));
			cor = mix(cor, barriga, clamp(tempestade * 1.2, 0.0, 1.0));
		}
		COLOR = cor;
	}
}
