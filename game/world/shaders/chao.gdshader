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
// D-263: o grão das fotos CC0 do chão em duas imagens só (para o celular):
// t_grao = claro/escuro da grama (R), terra (G), concreto (B) e asfalto (A);
// relevo_chao = inclinação do relevo da grama (RG) e da terra (BA).
// tools/texturas/empacotar_chao.py
uniform sampler2D t_grao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relevo_chao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float com_grao = 0.0;
uniform float relevo_on = 1.0;

// Paleta (cores lisas)
const vec3 TERRA_A = vec3(0.40, 0.31, 0.22);
const vec3 TERRA_B = vec3(0.46, 0.36, 0.26);
const vec3 MATO_A = vec3(0.18, 0.25, 0.1);   // D-263: verde um pouco mais fundo
const vec3 MATO_B = vec3(0.25, 0.31, 0.12);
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

#include "res://game/world/shaders/mar_comum.gdshaderinc"
uniform float mar_beira = -95.0;   // D-358: onde a água encontra a areia (igual à agua.gdshader)
uniform float mar_subida = 5.0;

// D-358: pegadas na areia: trilhas tortas da calçada até o mar (pé esquerdo,
// pé direito), mais fundas na areia seca. 1 dentro da pegada.
float pegadas(vec2 p, float px) {
	float tudo = 0.0;
	for (int k = 0; k < 4; k++) {
		float fk = float(k);
		float x0 = -70.0 + fk * 41.0 + sin(fk * 3.7) * 9.0;
		float cx = x0 + sin(p.y * 0.045 + fk * 1.9) * 6.0 + sin(p.y * 0.13 + fk) * 1.2;
		float u = p.x - cx;
		if (abs(u) > 0.6) { continue; }
		float passo = 0.72 + 0.06 * fk;
		float n = floor(p.y / passo);
		float lado = mod(n, 2.0) * 2.0 - 1.0;
		vec2 c = vec2(lado * 0.13 + (hash(vec2(n, fk)) - 0.5) * 0.06, (n + 0.5) * passo);
		vec2 q = vec2(u, p.y) - c;
		// o pé: oval com o calcanhar mais estreito, um pouco virado para fora
		float ang = lado * 0.12;
		q = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * q;
		float larg = mix(0.045, 0.06, smoothstep(-0.12, 0.08, q.y));
		float d = length(vec2(q.x / larg, q.y / 0.13)) - 1.0;
		tudo = max(tudo, 1.0 - smoothstep(-0.2, 0.15, d));
	}
	return tudo * visivel(0.15, px);
}


void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float px = max(length(fwidth(p)), 1e-4);   // tamanho do pixel no chão (m)
	float macro = ruido(p * 0.025);            // manchas largas (40 m): de longe não vira chuvisco
	float meso = ruido(p * 0.11 + vec2(5.0, 1.0));

	// D-263: o grão das fotos, em duas escalas giradas (não aparece a
	// repetição), sumindo com a distância
	vec4 gr = vec4(0.5);
	vec4 rl = vec4(0.5);
	float perto = visivel(3.0, px);
	if (com_grao > 0.5) {
		vec2 u1 = p / 1.9;
		vec2 u2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 5.3;
		gr = mix(texture(t_grao, u1), texture(t_grao, u2), 0.4);
		if (relevo_on > 0.5) rl = texture(relevo_chao, u1);
	}
	// D-249: quase tudo gramado (como os terrenos do Manda Busca), com
	// manchas e trilhas de terra batida; a mesma conta decide onde nascem as
	// graminhas 3D (grama_viva.gdshader: gramado()). D-263: a beira do
	// gramado fica recortada (folhas avançando na terra), não uma linha lisa
	float borda_mato = (ruido(p * 1.7) - 0.5) * 0.05 + (gr.r - 0.5) * 0.04 * perto;
	float mato = 1.0 - smoothstep(0.61, 0.64, ruido(p * 0.045 + vec2(7.0, 3.0)) + borda_mato);
	vec3 terra = mix(TERRA_A, TERRA_B, macro);
	terra = mix(terra, terra * 0.88, smoothstep(0.5, 0.62, meso) * 0.8);
	terra *= 1.0 + (gr.g - 0.5) * 0.9 * perto;
	// barro: manchas úmidas mais escuras, com um brilho leve
	float umido = smoothstep(0.62, 0.74, ruido(p * 0.13 + vec2(3.0, 11.0))) * (0.6 + 0.4 * ruido(p * 0.9));
	terra = mix(terra, terra * vec3(0.6, 0.52, 0.45), umido * 0.85);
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
	// D-263: o grão da foto (folhinhas, sombra entre elas); onde escurece,
	// verde mais fundo e frio; onde clareia, a ponta amarelada
	float gg = (gr.r - 0.5) * perto;
	grama *= 1.0 + gg * 0.85;
	grama = mix(grama, grama * vec3(1.12, 1.08, 0.8), clamp(gg * 2.0, 0.0, 1.0) * 0.5);
	vec3 cor = mix(terra, grama, mato);
	float rug = mix(mix(0.95, 0.7, umido), 0.95, mato);
	// relevo da grama e da terra (o resto do chão é liso)
	vec2 inc = mix(rl.ba, rl.rg, mato);
	float fundo = 0.65 * perto * com_grao * relevo_on;

	// D-133: no cruzamento o asfalto ganha da calçada
	vec4 r = na_rua(rua_x1, p, true);
	vec4 r2 = na_rua(rua_x2, p, true);
	if (prioridade(r2.x) > prioridade(r.x)) { r = r2; }
	vec4 r3 = na_rua(rua_z1, p, false);
	if (prioridade(r3.x) > prioridade(r.x)) { r = r3; }
	vec4 r4 = na_rua(rua_z2, p, false);
	if (prioridade(r4.x) > prioridade(r.x)) { r = r4; }

	if (praia > 0.5 && p.y < calcadao_z) {
		fundo = 0.0;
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
			// D-358: a areia acompanha a onda: s = m acima da beira; a água
			// cobre até `ponta`; o que ela acabou de deixar fica espelhado
			float s_ = p.y - mar_beira;
			float ph = 0.0;
			float alcance = 0.0;
			float ponta = -10.0;
			bool perto_mar = s_ < mar_subida * 2.2 + 4.0;   // as contas da onda só perto da água
			if (perto_mar) {
				ponta = mar_lavada(p.x, TIME, mar_subida, ph, alcance);
			}
			float umida = 1.0 - smoothstep(mar_subida * 1.05, mar_subida * 1.05 + 3.5 + ruido(p * 0.15) * 2.0, s_);
			float molhada = max(umida, smoothstep(-80.0, -95.0, p.y) * 0.5);
			// espelho d'água recém-deixado: logo atrás da água que volta
			float recente = 0.0;
			if (ph > 0.28 && s_ < alcance + 0.3) {
				float atras_m = s_ - ponta;
				recente = (1.0 - smoothstep(0.0, 1.0 + alcance * 0.5, atras_m)) * smoothstep(-0.05, 0.1, atras_m);
				recente *= 1.0 - smoothstep(0.85, 1.0, ph);
			}
			vec3 seca = mix(AREIA_A, AREIA_B, macro);
			seca *= 0.93 + 0.14 * meso;
			vec3 nm = vec3(0.5, 0.5, 1.0);
			float nm_forca = 0.0;
			if (areia_com_foto > 0.5) {
				vec2 uv1 = p / 2.3;
				vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 7.1;
				float g1 = dot(texture(areia_foto, uv1).rgb, vec3(0.3, 0.59, 0.11)) / 0.19;
				float g2 = dot(texture(areia_foto, uv2).rgb, vec3(0.3, 0.59, 0.11)) / 0.19;
				float grao = 1.0 + (g1 * 0.55 + g2 * 0.45 - 1.0) * 1.5 * visivel(1.2, px);
				seca *= clamp(grao, 0.55, 1.4);
				nm = texture(areia_relevo, uv1).rgb;
				nm_forca = 0.8 * visivel(1.5, px) * (1.0 - molhada * 0.6);
			}
			// D-263: marolas do vento na areia seca (sombra e luz bem leves) e
			// marcas de pisada mais escuras perto do calçadão
			float marola = sin(dot(p, vec2(0.35, 1.0)) * 5.5 + ruido(p * 0.4) * 7.0);
			seca *= 1.0 + 0.05 * marola * visivel(0.4, px) * (1.0 - molhada);
			float pisada = pedrinhas(p + vec2(0.3, 0.0), 0.9, 0.35, px) * smoothstep(-60.0, -42.0, p.y);
			seca *= 1.0 - 0.06 * pisada;
			// D-358: pegadas (fundas na seca; a onda apaga as da parte molhada)
			float pe = 0.0;
			if (px < 0.08 && s_ > mar_subida) {
				pe = pegadas(p, px) * smoothstep(mar_subida * 1.0, mar_subida * 1.4, s_);
			}
			seca *= 1.0 - 0.18 * pe;
			vec3 mol_cor = seca * vec3(0.66, 0.62, 0.56);   // a mesma areia, molhada (mais escura, com o grão)
			cor = mix(seca, mol_cor, molhada);
			cor *= 1.0 - 0.12 * pe * molhada;
			// D-358: marquinhas que a água deixa na areia molhada (ondinhas
			// paralelas à praia) e as linhas onde as ondas mais altas pararam,
			// com conchinhas, pedrinhas e espuma seca
			float ver_marca = visivel(0.12, px) * umida * (1.0 - recente);
			float marca = ver_marca > 0.0 ? sin(s_ * 38.0 + ruido(p * 1.3) * 5.0 + ruido(p * 0.2) * 9.0) : 0.0;
			nm.xy += vec2(0.0, marca * 0.1 * ver_marca);
			nm_forca = max(nm_forca, 0.6 * ver_marca);
			float linhas = 0.0;
			for (int k = 0; k < (perto_mar && px < 0.1 ? 3 : 0); k++) {
				float fk = float(k);
				float onde = mar_subida * (0.55 + 0.22 * fk) + (ruido(vec2(p.x * 0.05 + fk * 7.0, fk)) - 0.5) * 2.4 + sin(p.x * 0.3 + fk) * 0.25;
				float l = 1.0 - smoothstep(0.0, 0.05 + px, abs(s_ - onde) - 0.03);
				linhas = max(linhas, l * (0.5 + 0.5 * step(0.35, ruido(p * vec2(3.0, 0.5) + fk))));
			}
			cor = mix(cor, cor * 0.72, linhas * 0.55 * visivel(0.08, px));
			// conchinhas e pedrinhas (mais perto da linha das ondas)
			float faixa_c = smoothstep(-1.0, 2.0, s_) * (1.0 - smoothstep(mar_subida * 1.4, mar_subida * 3.5, s_));
			vec2 cc = floor(p / 0.35);
			float hc = hash(cc + 17.0);
			if (px < 0.05 && hc < 0.09 * faixa_c + 0.012) {
				vec2 centro = (cc + 0.25 + 0.5 * vec2(hash(cc + 3.1), hash(cc + 7.7))) * 0.35;
				vec2 q = p - centro;
				float ra = 0.018 + 0.028 * hash(cc + 1.3);
				float ang = hash(cc + 5.0) * 6.28;
				q = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * q;
				float d = length(q / vec2(ra, ra * (0.65 + 0.35 * hash(cc + 9.0)))) - 1.0;
				float tem = (1.0 - smoothstep(-0.15, 0.1, d)) * visivel(ra * 2.5, px);
				float tipo = hash(cc + 11.0);
				vec3 cor_c = tipo < 0.4 ? vec3(0.92, 0.86, 0.8) : (tipo < 0.6 ? vec3(0.9, 0.7, 0.62) : (tipo < 0.8 ? vec3(0.4, 0.38, 0.36) : vec3(0.62, 0.6, 0.55)));
				// as listras da concha (as do tipo claro)
				cor_c *= tipo < 0.6 ? 0.85 + 0.15 * sin(atan(q.y, q.x) * 9.0) : 1.0;
				cor = mix(cor, cor_c * (1.0 - 0.25 * molhada), tem);
				nm.xy += (q / ra) * 0.25 * tem;
				nm_forca = max(nm_forca, 0.7 * tem);
			}
			// a marca da maré: uma faixa um pouco mais clara onde a areia molha
			float mare = abs(p.y + 80.0 + sin(p.x * 0.07) * 1.5) - 0.35;
			cor = mix(cor, cor * 1.08, dentro(mare, px) * 0.6);
			// espelho: escurece e fica liso e brilhante (reflete o céu e o sol)
			cor = mix(cor, mol_cor * 0.95 + vec3(0.015, 0.03, 0.05), recente * 0.4);
			nm_forca *= 1.0 - recente * 0.85;
			rug = mix(mix(0.95, 0.5, molhada), 0.12, recente);
			NORMAL_MAP = nm;
			NORMAL_MAP_DEPTH = nm_forca;
		}
	} else if (r.x > 1.5) {
		// calçada: lajotas de 1 m com junta fina, um tom por lajota, e o
		// meio-fio claro com a sarjeta escura encostada no asfalto
		vec2 lj = floor(p);
		cor = CALCADA * (0.96 + 0.08 * hash(lj)) * (0.97 + 0.06 * macro);
		// D-263: grão do concreto, manchas de chuva e de uso, e uma trinca
		// fina em algumas lajotas; sujeira acumulando na junta
		cor *= 1.0 + (gr.b - 0.5) * 0.55 * perto;
		float mancha = ruido(p * 0.55) * ruido(p * 1.9 + 4.0);
		cor *= 1.0 - 0.2 * smoothstep(0.25, 0.6, mancha);
		float trinca = 1.0 - smoothstep(0.0, 0.012 + px * 0.5, abs(ruido(p * 1.1 + lj * 3.7) - 0.5));
		cor *= 1.0 - 0.45 * trinca * step(hash(lj + 9.0), 0.3) * visivel(0.2, px);
		cor = mix(cor, JUNTA * 0.8, grade(p, 1.0, 0.012, px));
		fundo = 0.0;
		float borda = r.z - r.w;   // m depois do asfalto
		cor = mix(cor, MEIO_FIO, dentro(borda - 0.16, px));
		cor = mix(cor, SARJETA, dentro(borda - 0.03, px) * 0.8);
		rug = 0.9;
	} else if (r.x > 0.5) {
		cor = ASFALTO * (0.95 + 0.1 * macro);
		// D-263: grão do asfalto, manchas de óleo no meio de cada mão (onde o
		// carro pinga) e a trilha dos pneus um pouco mais clara e lisa
		cor *= 1.0 + (gr.a - 0.5) * 0.6 * perto;
		float mao = abs(r.z - r.w * 0.5);    // distância ao meio da mão
		float oleo = exp(-mao * mao * 4.0) * smoothstep(0.45, 0.75, ruido(p * 0.35 + 2.0));
		cor *= 1.0 - 0.35 * oleo;
		float pneu = exp(-pow(abs(mao - 0.85) * 3.0, 2.0));
		cor *= 1.0 + 0.07 * pneu;
		fundo = 0.0;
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
		// D-268: o cimento batido ficava cinza-claro quase branco no sol (parecia
		// neve): agora um cinza mais quente e mais fundo, cada placa de um jeito
		// (umas de cimento velho escuro, umas de cimentado vermelho), manchas de
		// água e de uso, mais terra à mostra
		float barro = smoothstep(0.46, 0.53, ruido(p * 0.08 + vec2(2.0, 9.0)));
		vec2 placa = floor(p / 2.5);
		float hp = hash(placa + 31.0);
		vec3 base_c = CIMENTO * vec3(0.86, 0.84, 0.82);
		if (hp < 0.05) base_c = vec3(0.44, 0.3, 0.25);         // cimentado vermelho (poucas, desbotadas)
		else if (hp < 0.3) base_c = CIMENTO * vec3(0.76, 0.75, 0.73);   // cimento velho
		vec3 cimento = base_c * (0.95 + 0.1 * macro) * (0.95 + 0.1 * hash(placa));
		float mancha_agua = smoothstep(0.55, 0.75, ruido(p * 0.35 + vec2(4.0, 1.0)));
		cimento *= 1.0 - mancha_agua * 0.16;
		cimento *= 1.0 + (gr.b - 0.5) * 0.5 * perto;   // D-263
		cimento = mix(cimento, cimento * 0.6, grade(p, 2.5, 0.03, px));   // junta suja
		cor = mix(cimento, terra, barro * 0.85);
		cor = mix(cor, grama, (1.0 - smoothstep(0.35, 0.42, ruido(p * 0.045 + vec2(7.0, 3.0)))) * 0.3);
	}
	if (fundo > 0.001) {
		NORMAL_MAP = vec3(inc, 1.0);
		NORMAL_MAP_DEPTH = fundo;
	}
	ALBEDO = cor;
	ROUGHNESS = rug;
	// D-233: chão fosco
	SPECULAR = mix(0.2, 0.45, clamp((0.9 - rug) * 2.0, 0.0, 1.0));
	if (rug < 0.2) { SPECULAR = 0.6; }   // D-358: areia espelhada pela onda
}
