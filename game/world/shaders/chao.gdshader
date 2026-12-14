shader_type spatial;
// Chão do bairro (D-057): ruas de asfalto com calçada e faixa, e o resto de
// terra e cimento batido. Coordenadas do mundo.
//
// D-245 (etapa 4 do plano visual): sem fotos. Cores lisas com variação larga
// e suave, e o detalhe desenhado com borda limpa (juntas da calçada,
// meio-fio, remendos no asfalto, pedrinhas na terra, ondinhas na areia). O
// detalhe fino some sozinho com a distância (pela largura do pixel no chão),
// em vez de virar chuvisco. Nenhuma textura: só contas.

uniform vec4 rua_x1 = vec4(-1000.0, 1000.0, 26.0, 34.0);   // xmin, xmax, zmin, zmax
uniform vec4 rua_x2 = vec4(-1000.0, 1000.0, -62.0, -54.0);
uniform vec4 rua_z1 = vec4(-60.0, -52.0, -1000.0, 1000.0);
uniform vec4 rua_z2 = vec4(62.0, 70.0, -1000.0, 1000.0);

uniform float praia = 0.0;       // 1 = mapa da praia (D-063)
uniform float comunidade = 0.0;  // D-152: morro: quintais de cimento batido e terra, quase sem mato
uniform float calcadao_z = -30.0; // começa o calçadão (para o mar é -Z)
uniform float areia_z = -37.0;    // começa a areia
// D-257: a areia volta a ter a foto (Poly Haven coast_sand_01, CC0) só no
// grão: o claro e escuro da foto e o relevo, sobre a cor dourada (a cor lisa
// com listras do D-245 ficou "fria", sem vida). Só a Praia usa.
uniform sampler2D areia_foto : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D areia_relevo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float areia_com_foto = 0.0;

// Paleta (cores lisas)
const vec3 TERRA_A = vec3(0.40, 0.31, 0.22);
const vec3 TERRA_B = vec3(0.46, 0.36, 0.26);
const vec3 MATO_A = vec3(0.2, 0.28, 0.1);
const vec3 MATO_B = vec3(0.27, 0.35, 0.12);
const vec3 GRAMA_SECA = vec3(0.45, 0.44, 0.2);
const vec3 PEDRINHA = vec3(0.50, 0.44, 0.36);
const vec3 ASFALTO = vec3(0.205, 0.205, 0.215);
const vec3 REMENDO = vec3(0.16, 0.16, 0.17);
const vec3 FAIXA = vec3(0.86, 0.70, 0.16);
const vec3 CALCADA = vec3(0.67, 0.65, 0.61);
const vec3 JUNTA = vec3(0.50, 0.49, 0.46);
const vec3 MEIO_FIO = vec3(0.76, 0.75, 0.71);
const vec3 SARJETA = vec3(0.30, 0.30, 0.30);
const vec3 CIMENTO = vec3(0.55, 0.53, 0.50);
// D-257: areia mais quente e dourada (era 0,64/0,52/0,35: bege pálido no sol)
const vec3 AREIA_A = vec3(0.52, 0.38, 0.21);
const vec3 AREIA_B = vec3(0.6, 0.45, 0.26);
const vec3 AREIA_MOLHADA = vec3(0.36, 0.26, 0.15);

varying vec3 mundo;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Borda limpa e sem serrilhado: 1 dentro (d < 0), 0 fora; `px` = tamanho do
// pixel no chão, em metros.
float dentro(float d, float px) {
	return 1.0 - smoothstep(-px, px, d);
}

// Quanto do detalhe de `tamanho` metros ainda dá para ver: some quando o
// pixel fica do tamanho dele (de longe vira a cor média, sem chuvisco).
float visivel(float tamanho, float px) {
	return 1.0 - smoothstep(tamanho * 0.25, tamanho * 0.7, px);
}

// Linhas de uma grade (juntas): 1 na junta. `passo` em metros, `larg` = meia largura.
float grade(vec2 p, float passo, float larg, float px) {
	vec2 q = abs(fract(p / passo + 0.5) - 0.5) * passo;   // distância à junta mais perto
	float d = min(q.x, q.y) - larg;
	return dentro(d, px) * visivel(larg * 4.0, px);
}

// x: 0 fora, 1 asfalto, 2 calçada; y: ao longo da rua; z: distância ao
// centro; w: meia largura do asfalto
vec4 na_rua(vec4 r, vec2 p, bool ao_longo_x) {
	float cal = 1.6;
	if (p.x < r.x - cal || p.x > r.y + cal || p.y < r.z - cal || p.y > r.w + cal) {
		return vec4(0.0);
	}
	bool asf = p.x >= r.x && p.x <= r.y && p.y >= r.z && p.y <= r.w;
	float meio = ao_longo_x ? abs(p.y - (r.z + r.w) * 0.5) : abs(p.x - (r.x + r.y) * 0.5);
	float eixo = ao_longo_x ? p.x : p.y;
	float meia = ao_longo_x ? (r.w - r.z) * 0.5 : (r.y - r.x) * 0.5;
	return vec4(asf ? 1.0 : 2.0, eixo, meio, meia);
}

float prioridade(float t) {
	return t == 1.0 ? 2.0 : (t == 2.0 ? 1.0 : 0.0);
}

// Pedrinhas espalhadas (células de `cel` m, uma pedrinha em parte delas)
float pedrinhas(vec2 p, float cel, float chance, float px) {
	vec2 c = floor(p / cel);
	float h = hash(c);
	if (h > chance) {
		return 0.0;
	}
	vec2 centro = (c + 0.25 + 0.5 * vec2(hash(c + 3.1), hash(c + 7.7))) * cel;
	float raio = cel * (0.04 + 0.05 * hash(c + 1.3));
	return dentro(length(p - centro) - raio, px) * visivel(raio * 2.0, px);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float px = max(length(fwidth(p)), 1e-4);   // tamanho do pixel no chão (m)
	float macro = ruido(p * 0.025);            // manchas largas (40 m): de longe não vira chuvisco
	float meso = ruido(p * 0.11 + vec2(5.0, 1.0));

	// D-249: quase tudo gramado (como os terrenos do Manda Busca), com
	// manchas e trilhas de terra batida; a mesma conta decide onde nascem as
	// graminhas 3D (grama_viva.gdshader: gramado())
	float mato = 1.0 - smoothstep(0.6, 0.66, ruido(p * 0.045 + vec2(7.0, 3.0)));
	vec3 terra = mix(TERRA_A, TERRA_B, macro);
	terra = mix(terra, terra * 0.88, smoothstep(0.5, 0.62, meso) * 0.8);
	terra = mix(terra, PEDRINHA, pedrinhas(p, 1.6, 0.18, px) * (1.0 - mato) * 0.6);
	// grama: verde-oliva com manchas amareladas (capim seco) e tufos mais
	// escuros, e um granulado fino perto (some de longe)
	float seco = smoothstep(0.45, 0.8, ruido(p * 0.07 + vec2(1.0, 8.0)));
	vec3 grama = mix(MATO_A, MATO_B, meso);
	grama = mix(grama, GRAMA_SECA, seco * 0.6);
	// tufos e falhas (de 0,5 a 2 m) e o granulado fino de perto
	float tufos = ruido(p * 0.9) * 0.6 + ruido(p * 2.3) * 0.4;
	grama *= 1.0 + (tufos - 0.5) * 0.35 * visivel(1.6, px);
	float fino = ruido(p * 6.1) * 0.6 + ruido(p * 13.3) * 0.4;
	grama *= 1.0 + (fino - 0.5) * 0.25 * visivel(0.35, px);
	vec3 cor = mix(terra, grama, mato);
	float rug = 0.95;

	// D-133: no cruzamento o asfalto ganha da calçada
	vec4 r = na_rua(rua_x1, p, true);
	vec4 r2 = na_rua(rua_x2, p, true);
	if (prioridade(r2.x) > prioridade(r.x)) { r = r2; }
	vec4 r3 = na_rua(rua_z1, p, false);
	if (prioridade(r3.x) > prioridade(r.x)) { r = r3; }
	vec4 r4 = na_rua(rua_z2, p, false);
	if (prioridade(r4.x) > prioridade(r.x)) { r = r4; }

	if (praia > 0.5 && p.y < calcadao_z) {
		if (p.y > areia_z) {
			// calçadão de pedra portuguesa: as ondas pretas e brancas, de borda limpa
			float ondinha = sin(p.x * 0.55) * 1.1;
			float f = fract((p.y + ondinha) / 1.6);
			float d = abs(f - 0.5) - 0.25;   // < 0 na faixa clara
			float clara = dentro(d * 1.6, px);
			cor = mix(vec3(0.09, 0.09, 0.1), vec3(0.82, 0.79, 0.72), clara);
			rug = 0.6;
		} else {
			// areia dourada, mais escura e molhada perto do mar; montinhos
			// largos (pegadas e vento) e, perto, o grão da foto em duas
			// escalas (não aparece a repetição)
			float molhada = smoothstep(-80.0, -95.0, p.y);
			vec3 seca = mix(AREIA_A, AREIA_B, macro);
			seca *= 0.93 + 0.14 * meso;
			if (areia_com_foto > 0.5) {
				vec2 uv1 = p / 2.3;
				vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 7.1;
				float g1 = dot(texture(areia_foto, uv1).rgb, vec3(0.3, 0.59, 0.11)) / 0.19;
				float g2 = dot(texture(areia_foto, uv2).rgb, vec3(0.3, 0.59, 0.11)) / 0.19;
				float grao = 1.0 + (g1 * 0.55 + g2 * 0.45 - 1.0) * 1.5 * visivel(1.2, px);
				seca *= clamp(grao, 0.55, 1.4);
				vec3 nm = texture(areia_relevo, uv1).rgb;
				NORMAL_MAP = nm;
				NORMAL_MAP_DEPTH = 0.8 * visivel(1.5, px) * (1.0 - molhada * 0.6);
			}
			cor = mix(seca, AREIA_MOLHADA, molhada);
			// a marca da maré: uma faixa um pouco mais clara onde a areia molha
			float mare = abs(p.y + 80.0 + sin(p.x * 0.07) * 1.5) - 0.35;
			cor = mix(cor, cor * 1.08, dentro(mare, px) * 0.6);
			rug = mix(0.95, 0.35, molhada);
		}
	} else if (r.x > 1.5) {
		// calçada: lajotas de 1 m com junta fina, um tom por lajota, e o
		// meio-fio claro com a sarjeta escura encostada no asfalto
		vec2 lj = floor(p);
		cor = CALCADA * (0.96 + 0.08 * hash(lj)) * (0.97 + 0.06 * macro);
		cor = mix(cor, JUNTA, grade(p, 1.0, 0.012, px));
		float borda = r.z - r.w;   // m depois do asfalto
		cor = mix(cor, MEIO_FIO, dentro(borda - 0.16, px));
		cor = mix(cor, SARJETA, dentro(borda - 0.03, px) * 0.8);
		rug = 0.9;
	} else if (r.x > 0.5) {
		cor = ASFALTO * (0.95 + 0.1 * macro);
		// remendos: retângulos mais escuros, de borda limpa
		vec2 cel = floor(p / 7.0);
		if (hash(cel + 11.0) < 0.22) {
			vec2 c = (cel + 0.5) * 7.0 + (vec2(hash(cel), hash(cel + 2.0)) - 0.5) * 2.0;
			vec2 tam = vec2(0.8, 0.6) + vec2(hash(cel + 4.0), hash(cel + 5.0)) * vec2(1.6, 1.2);
			vec2 q = abs(p - c) - tam;
			float d = max(q.x, q.y);
			cor = mix(cor, REMENDO, dentro(d, px) * 0.85);
		}
		// faixa amarela tracejada no meio (16 cm, 2 m pintados a cada 4 m)
		float tra = fract(r.y * 0.25);
		float d_faixa = max(r.z - 0.08, max(0.02 - tra, tra - 0.48) * 4.0);
		cor = mix(cor, FAIXA, dentro(d_faixa, px));
		rug = 0.8;
	} else if (comunidade > 0.5) {
		// D-152: na comunidade quase tudo é cimento batido em placas, com terra
		float barro = smoothstep(0.5, 0.56, ruido(p * 0.08 + vec2(2.0, 9.0)));
		vec3 cimento = CIMENTO * (0.95 + 0.1 * macro) * (0.97 + 0.06 * hash(floor(p / 2.5)));
		cimento = mix(cimento, cimento * 0.78, grade(p, 2.5, 0.02, px));
		cor = mix(cimento, terra, barro * 0.85);
		cor = mix(cor, grama, (1.0 - smoothstep(0.35, 0.42, ruido(p * 0.045 + vec2(7.0, 3.0)))) * 0.3);
	}
	ALBEDO = cor;
	ROUGHNESS = rug;
	// D-233: chão fosco
	SPECULAR = mix(0.2, 0.45, clamp((0.9 - rug) * 2.0, 0.0, 1.0));
}
