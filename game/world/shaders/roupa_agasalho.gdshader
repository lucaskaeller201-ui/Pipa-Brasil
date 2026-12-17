shader_type spatial;
// D-280: a roupa básica de esporte: casaco preto com zíper e uma faixa branca
// do lado das mangas, calça preta de moletom com a faixa branca do lado e
// tênis branco de sola escura. Serve em qualquer personagem Rocketbox
// (pipeiros e pipeiras): a parte do corpo vem do osso que mais puxa cada
// vértice (partes[], montado no GDScript pelo nome dos ossos), e não do
// desenho do mapa de roupa (o mapa das mulheres é outro).
// Pele (mãos, pescoço) com o tom escolhido; cabelo e rosto como estão.

uniform sampler2D corpo : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 pele : source_color = vec3(0.8, 0.6, 0.48);
uniform vec3 alvo : source_color = vec3(0.8, 0.6, 0.48);
// a parte de cada osso da pele (índice do "bind"): 0 tronco, 1 braço, 2 mão,
// 3 quadril e perna, 4 pé, 5 cabeça e pescoço
uniform int partes[128];
uniform float sola_ate = -87.0;   // abaixo disto (no pé) é a sola do tênis
uniform float u = 100.0;          // unidades do esqueleto por metro
uniform vec3 casaco : source_color = vec3(0.055, 0.058, 0.066);
uniform vec3 calca : source_color = vec3(0.04, 0.042, 0.048);
uniform vec3 faixa : source_color = vec3(0.92, 0.93, 0.95);
uniform float frente = 1.0;
uniform float depurar = 0.0;   // o lado X que é a frente do corpo

varying float altura;
varying float lado_x;    // o vértice está na esquerda (-) ou na direita (+)
varying vec3 normal_m;   // a normal no espaço do esqueleto
varying float meio_x;    // distância do meio do corpo (para o zíper)

// quanto cada grupo puxa o vértice (liso: a divisa entre o tênis e a calça,
// a manga e a mão sai redonda, sem os dentes dos triângulos)
// x: casaco (tronco e braço), y: calça (quadril e perna), z: pé, w: pele e cabeça
varying vec4 grupos;

vec4 grupo_de(int k) {
	int g = partes[clamp(k, 0, 127)];
	if (g == 0 || g == 1) { return vec4(1.0, 0.0, 0.0, 0.0); }
	if (g == 3) { return vec4(0.0, 1.0, 0.0, 0.0); }
	if (g == 4) { return vec4(0.0, 0.0, 1.0, 0.0); }
	return vec4(0.0, 0.0, 0.0, 1.0);
}

void vertex() {
	grupos = grupo_de(int(BONE_INDICES.x)) * BONE_WEIGHTS.x + grupo_de(int(BONE_INDICES.y)) * BONE_WEIGHTS.y
		+ grupo_de(int(BONE_INDICES.z)) * BONE_WEIGHTS.z + grupo_de(int(BONE_INDICES.w)) * BONE_WEIGHTS.w;
	altura = VERTEX.y;
	// no esqueleto do Rocketbox: Y para cima, Z de um lado ao outro, X para a frente
	lado_x = VERTEX.z;
	meio_x = abs(VERTEX.z);
	normal_m = NORMAL;
}

float e_pele(vec3 c) {
	vec3 cn = c / max(c.r + c.g + c.b, 1e-4);
	vec3 pn = pele / max(pele.r + pele.g + pele.b, 1e-4);
	float w = 1.0 - smoothstep(0.035, 0.09, distance(cn, pn));
	return w * smoothstep(0.02, 0.08, max(c.r, max(c.g, c.b)));
}

vec3 tingir(vec3 c) {
	return mix(c, c * (alvo / max(pele, vec3(1e-3))), e_pele(c));
}

void fragment() {
	vec3 t = texture(corpo, UV).rgb;
	float lum = dot(textureLod(corpo, UV, 2.5).rgb, vec3(0.299, 0.587, 0.114));
	float media = dot(textureLod(corpo, UV, 5.0).rgb, vec3(0.299, 0.587, 0.114));
	float dobra = mix(1.0, clamp(lum / max(media, 0.03), 0.8, 1.2), 0.5);   // só a sombra das dobras grandes
	// o grupo que mais puxa este ponto (0 casaco, 3 calça, 4 pé, 5 pele)
	int p = 5;
	float m = grupos.w;
	if (grupos.x > m) { p = 0; m = grupos.x; }
	if (grupos.y > m) { p = 3; m = grupos.y; }
	if (grupos.z > m) { p = 4; }
	vec3 cor = tingir(t);
	float rug = 0.8;
	// a faixa do lado: onde a normal aponta para fora (de lado)
	bool de_lado = abs(normal_m.z) > 0.965 && sign(normal_m.z) == sign(lado_x);
	if (p == 0) {
		cor = casaco * dobra;
		// o zíper na frente do casaco
		if (normal_m.x * frente > 0.75 && meio_x < 0.005 * u) {
			cor = vec3(0.16, 0.16, 0.17);
			rug = 0.4;
		}
		rug = min(rug, 0.72);
	} else if (p == 3) {
		cor = calca * dobra;
		if (de_lado) {
			cor = faixa * 0.88;
		}
		rug = 0.85;
	} else if (p == 4) {
		cor = altura < sola_ate ? vec3(0.06) : vec3(0.9, 0.9, 0.92) * dobra;   // tênis branco, sola escura
		rug = 0.6;
	}
	if (depurar > 0.5) {
		cor = p == 0 ? vec3(1,0,0) : p == 3 ? vec3(1,1,0) : p == 4 ? vec3(0,1,1) : vec3(1,0,1);
	}
	ALBEDO = cor;
	ROUGHNESS = rug;
}
