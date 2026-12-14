shader_type spatial;
// D-224: roupa de quem solta pipa na laje: camisa de time (só as cores e o
// desenho de cada clube, sem escudo nem marca), short preto e chinelo.
// Vale para os personagens Rocketbox com o mesmo mapa de roupa (Male_Adult
// 01, 09, 11, 16, 20): coluna do meio = tronco, laterais em cima = pernas,
// faixa do meio das laterais = mangas. O pé é separado pela altura (o pé fica
// perto do chão; a mão, que divide o mesmo pedaço do mapa, não).

uniform sampler2D corpo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float tem_relevo = 0.0;
uniform vec3 c1 : source_color = vec3(1.0, 0.0, 0.0);
uniform vec3 c2 : source_color = vec3(0.0);
uniform vec3 c3 : source_color = vec3(1.0);
uniform int estilo = 0;        // 0 lisa, 1 listras em pé, 2 listras deitadas, 3 faixa no peito, 4 faixa diagonal
uniform int n_cores = 2;       // listras com 2 ou 3 cores
uniform float listras = 7.0;
uniform vec3 pele : source_color = vec3(0.8, 0.6, 0.48);
// D-226: tom de pele escolhido (= pele: sem troca)
uniform vec3 alvo : source_color = vec3(0.8, 0.6, 0.48);

// D-245 (etapa 6 do plano visual): roupa de cor lisa com as dobras bem de
// leve, pele lisa (sem poros, pelos e manchas da foto) e sem relevo.
uniform float estilizado = 1.0;

float e_pele(vec3 c) {
	vec3 cn = c / max(c.r + c.g + c.b, 1e-4);
	vec3 pn = pele / max(pele.r + pele.g + pele.b, 1e-4);
	float w = 1.0 - smoothstep(0.035, 0.09, distance(cn, pn));
	return w * smoothstep(0.02, 0.08, max(c.r, max(c.g, c.b)));
}

vec3 tingir(vec3 c) {
	return mix(c, c * (alvo / max(pele, vec3(1e-3))), e_pele(c));
}
// Alturas no espaço do esqueleto (o vértice já vem com o esqueleto; no
// Rocketbox é em centímetros a partir da bacia): calculadas pelos ossos.
uniform float pe_ate = -77.0;     // até aqui é pé (chinelo)
uniform float sola_ate = -87.0;   // sola do chinelo
uniform vec2 tira = vec2(-85.0, -83.5);
uniform float tronco_de = -19.0;  // camisa e manga só acima disto

varying float altura;

void vertex() {
	altura = VERTEX.y;   // já com o esqueleto
}

vec3 desenho(float lu, float lv, bool manga) {
	float ombro = 0.53;   // linha do ombro na coluna do tronco (frente em cima, costas embaixo)
	if (estilo == 1) {
		float i = floor(lu * listras);
		if (n_cores == 3) {
			float k = mod(i, 3.0);
			return k < 0.5 ? c1 : (k < 1.5 ? c2 : c3);
		}
		return mod(i, 2.0) < 0.5 ? c1 : c2;
	}
	if (estilo == 2) {
		float i = floor(lv * listras);
		return mod(i, 2.0) < 0.5 ? c1 : c2;
	}
	if (manga) {
		return c1;
	}
	float d = abs(lv - ombro);
	if (estilo == 3) {
		if (d > 0.12 && d < 0.2) {
			return (d < 0.135 || d > 0.185) ? c3 : c2;
		}
		return c1;
	}
	if (estilo == 4) {
		float s = lu - (lv - ombro) * 1.25 * sign(lv - ombro);
		if (abs(s - 0.5) < 0.09) {
			return c2;
		}
		return c1;
	}
	return c1;
}

void fragment() {
	vec2 uv = UV;
	vec3 t = texture(corpo, uv).rgb;
	vec3 cor = tingir(t);   // braços, mãos e pescoço com o tom escolhido
	float lum = dot(textureLod(corpo, uv, 2.5).rgb, vec3(0.299, 0.587, 0.114));   // borrado: some a estampa original, ficam as dobras
	float media = dot(textureLod(corpo, uv, 5.0).rgb, vec3(0.299, 0.587, 0.114));
	float dobra = clamp(lum / max(media, 0.03), 0.55, 1.35);   // as dobras do pano continuam
	if (estilizado > 0.5) {
		dobra = mix(1.0, clamp(dobra, 0.8, 1.15), 0.55);   // D-245: só a sombra das dobras grandes
		vec3 liso = textureLod(corpo, uv, 2.5).rgb;
		cor = mix(cor, tingir(liso), e_pele(t) * e_pele(liso) * 0.9);
	}
	bool centro = uv.x > 0.302 && uv.x < 0.692 && uv.y < 0.872;
	bool lado = uv.x < 0.3 || uv.x > 0.694;
	float rug = 0.85;
	bool canela = false;   // D-238: pele lisa, sem as dobras da calça original
	if (altura < pe_ate) {
		if (lado && uv.y < 0.46) {
			cor = alvo;                       // canela
			canela = true;
		} else {
			// chinelo: sola preta, pé de pele e a tira preta
			bool na_sola = altura < sola_ate;
			bool na_tira = altura > tira.x && altura < tira.y;
			cor = (na_sola || na_tira) ? vec3(0.025) : alvo * 0.92;
			rug = 0.6;
		}
	} else if (centro && altura > tronco_de) {
		float lu = (uv.x - 0.302) / 0.39;
		float lv = uv.y / 0.872;
		cor = desenho(lu, lv, false) * dobra;
		rug = 0.75;
	} else if (lado && uv.y > 0.44 && uv.y < 0.625 && altura > tronco_de) {
		float lu = uv.x < 0.5 ? uv.x / 0.3 : (uv.x - 0.694) / 0.306;
		float lv = (uv.y - 0.44) / 0.185;
		cor = desenho(lu, lv, true) * dobra;
		if (estilo == 0 && lv > 0.86) {
			cor = c2 * dobra;                 // barra da manga
		}
		rug = 0.75;
	} else if (lado && uv.y < 0.46) {
		if (uv.y < 0.235) {
			cor = vec3(0.03) * dobra + vec3(0.01);   // short preto
			rug = 0.7;
		} else {
			cor = alvo * mix(0.97, 1.01, clamp(dobra - 0.5, 0.0, 1.0));   // canela (D-238: quase sem as dobras)
			canela = true;
			rug = 0.7;
		}
	}
	ALBEDO = cor;
	ROUGHNESS = rug;
	if (tem_relevo > 0.5 && !canela && estilizado < 0.5) {
		NORMAL_MAP = texture(relevo, uv).rgb;
	}
}
