shader_type spatial;
// Mar da praia. D-063 começou liso; D-245 turquesa; D-267 ondas que quebram.
//
// D-358: oceano tropical (o Lucas: "Fernando de Noronha, Arraial do Cabo";
// o mar é o destaque do mapa). Tudo no próprio material, leve para o iPhone
// (renderizador Compatibility, sem reflexo de tela e sem profundidade):
// - cor pela profundidade: turquesa cristalino na beira, azul-petróleo e,
//   longe, azul profundo;
// - água rasa "transparente": a foto da areia aparece no fundo, entortada
//   pelas ondas, com as luzinhas do sol dançando (cáusticas);
// - reflexo do céu DE VERDADE: a mesma foto do céu (nuvens e tudo) lida na
//   direção refletida, com Fresnel (de cima vê o fundo, de longe vira espelho);
// - o caminho de brilho do sol, que cintila nas ondinhas;
// - a ondulação vem do mar, cresce perto da beira, fica íngreme e quebra
//   (a malha sobe de verdade), com espuma rendada; depois a água sobe na areia
//   e volta (sincronizada com a areia molhada: mar_comum.gdshaderinc);
// - ondinhas do vento em três escalas que não se repetem.
// A luz do céu entra como EMISSION (já é luz), o corpo da água como ALBEDO
// (recebe o sol, a sombra e a noite como o resto do cenário).
// D-358: a névoa do jogo fica de fora: a água faz o próprio ar, que leva até
// a cor do céu no horizonte (a névoa levava para outra cor e, depois de 2 km,
// onde a câmera para de desenhar, aparecia uma faixa)
render_mode specular_disabled, fog_disabled;

#include "res://game/world/shaders/mar_comum.gdshaderinc"

uniform vec3 fundo : source_color = vec3(0.004, 0.11, 0.27);
uniform vec3 meio : source_color = vec3(0.0, 0.36, 0.52);
uniform vec3 raso : source_color = vec3(0.06, 0.72, 0.70);
uniform vec3 espuma_cor : source_color = vec3(0.93, 0.96, 0.97);
uniform float beira = -95.0;      // z da beira da areia
uniform float subida = 5.0;       // quanto a água sobe na areia (m)
uniform float altura_onda = 0.45; // m da crista perto da arrebentação
uniform float detalhe = 2.0;      // 0 leve, 1 normal, 2 ultra
// luz e céu (copiados do sol e do céu do jogo pela oceano.gd)
uniform vec3 sol_dir = vec3(0.3, 0.8, -0.5);   // para o sol
uniform vec3 sol_cor = vec3(1.0, 0.95, 0.85);  // cor × força
uniform sampler2D ceu_foto : source_color, filter_linear, repeat_enable;
uniform sampler2D ceu_foto_b : source_color, filter_linear, repeat_enable;
uniform float foto_sol_u = 0.5;
uniform float foto_sol_u_b = 0.5;
uniform float energia = 1.0;
uniform float energia_b = 1.0;
uniform float mistura = 0.0;
uniform float escurecer = 0.0;
uniform float usa_foto = 1.0;
uniform vec3 cor_noite : source_color = vec3(0.05, 0.09, 0.22);
uniform vec3 ceu_topo : source_color = vec3(0.13, 0.24, 0.52);
uniform vec3 ceu_horizonte : source_color = vec3(0.6, 0.7, 0.85);
uniform float tempestade = 0.0;
uniform float noite = 0.0;
uniform sampler2D areia_foto : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 areia_tinta : source_color = vec3(0.78, 0.66, 0.46);
uniform vec2 vento = vec2(0.3, 1.0);   // direção do vento (xz)
uniform float nevoa_d = 0.0006;        // densidade da névoa do jogo
// ilhas (x, z, raio em x, raio em z): espuma batendo no costão em volta
uniform vec4 ilhas[4];
uniform vec4 ilhas_alt = vec4(0.0);    // altura de cada ilha (m), para o reflexo

varying vec3 mundo;
varying float onda_y;

// ---------- ruído ----------
float hash2(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(123.34, 234.34, 345.65));
	a += dot(a, a + 34.45);
	return fract(vec2(a.x * a.y, a.y * a.z));
}

// ruído de valor com as derivadas (para a normal das ondinhas)
vec3 ruido_d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = hash2(i);
	float b = hash2(i + vec2(1.0, 0.0));
	float c = hash2(i + vec2(0.0, 1.0));
	float d = hash2(i + vec2(1.0, 1.0));
	float v = a + (b - a) * u.x + (c - a) * u.y + (a - b - c + d) * u.x * u.y;
	vec2 g = du * (vec2(b - a, c - a) + (a - b - c + d) * u.yx);
	return vec3(v, g);
}

float ruido(vec2 p) {
	return ruido_d(p).x;
}

// células: x = distância ao ponto mais perto (F1), y = à borda entre duas (F2-F1)
vec2 celulas_f(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = hash22(i + o);
			h = 0.5 + 0.42 * sin(TIME * 0.6 + 6.2831 * h);
			float d = length(o + h - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d1, d2 - d1);
}

float celulas(vec2 p) {
	return celulas_f(p).y;
}

// ---------- ondas ----------
// perfil da ondulação: costas compridas e frente íngreme virada para a praia
float perfil(float s) {
	float costas = smoothstep(0.0, 0.82, s);
	float frente = 1.0 - smoothstep(0.82, 1.0, s);
	return costas * costas * frente;
}

// quanto a ondulação está crescida a `dist` m da areia: nasce lá fora, cresce
// chegando, quebra na arrebentação e vira só espuma rente à areia
float tamanho_onda(float dist) {
	float cresce = smoothstep(130.0, 14.0, dist);
	float quebra = smoothstep(1.0, 9.0, dist);
	return cresce * (0.2 + 0.8 * quebra);
}

// altura da ondulação principal (m acima do nível)
float swell(vec2 p, float t) {
	float dist = beira - p.y;
	float f = mar_fase(p.x, dist, t);
	float k = floor(f + 0.18);
	float a = altura_onda * tamanho_onda(dist) * mar_forca(k, p.x);
	// a crista varia ao longo dela (não é um cano reto)
	a *= 0.75 + 0.25 * mar_ruido1(p.x * 0.09 + k * 3.1);
	return a * perfil(fract(f));
}

// ondinhas do vento (três trens em direções próximas), sempre >= 0
float vento_y(vec2 p, float t, out vec2 grad) {
	vec2 d1 = normalize(vento);
	vec2 d2 = normalize(vento + vec2(0.55, -0.2));
	vec2 d3 = normalize(vento + vec2(-0.6, 0.15));
	float k1 = 0.55; float k2 = 0.9; float k3 = 1.45;
	float a1 = 0.07; float a2 = 0.04; float a3 = 0.022;
	float s1 = dot(p, d1) * k1 - t * 1.7;
	float s2 = dot(p, d2) * k2 - t * 2.3;
	float s3 = dot(p, d3) * k3 - t * 2.9;
	grad = d1 * (a1 * k1 * cos(s1)) + d2 * (a2 * k2 * cos(s2)) + d3 * (a3 * k3 * cos(s3));
	return a1 * (0.5 + 0.5 * sin(s1)) + a2 * (0.5 + 0.5 * sin(s2)) + a3 * (0.5 + 0.5 * sin(s3));
}

// ---------- céu refletido ----------
vec3 ceu(vec3 d) {
	d.y = max(d.y, 0.002);
	d = normalize(d);
	vec3 L = normalize(sol_dir);
	vec3 c;
	if (usa_foto > 0.5) {
		float az_sol = atan(L.x, -L.z);
		float az = atan(d.x, -d.z);
		float el = asin(clamp(d.y, -1.0, 1.0));
		float v = 1.0 - 2.0 * el / PI;
		float u = fract((az - az_sol) / (2.0 * PI) + foto_sol_u);
		c = textureLod(ceu_foto, vec2(u, clamp(v, 0.0, 1.0)), 0.0).rgb * energia;
		if (mistura > 0.0) {
			float ub = fract((az - az_sol) / (2.0 * PI) + foto_sol_u_b);
			c = mix(c, textureLod(ceu_foto_b, vec2(ub, clamp(v, 0.0, 1.0)), 0.0).rgb * energia_b, mistura);
		}
		// o disco do sol da foto fica de fora: o brilho do sol na água é nosso
		float m = max(c.r, max(c.g, c.b));
		if (m > 1.2) { c *= (1.2 + log(m / 1.2) * 0.3) / m; }
		if (escurecer > 0.0) {
			float alto_n = smoothstep(-0.05, 0.6, d.y);
			c = mix(c, mix(cor_noite * 1.8, cor_noite, alto_n), clamp(escurecer * (1.0 + 0.4 * alto_n), 0.0, 1.0));
		}
	} else {
		c = mix(ceu_horizonte, ceu_topo, smoothstep(0.0, 0.6, d.y));
	}
	// tempestade: o mar reflete o céu fechado (cinza-chumbo)
	c = mix(c, vec3(0.2, 0.22, 0.25) * (1.0 - 0.6 * noite), tempestade);
	return c;
}

// luzinhas do sol no fundo (cáusticas): duas redes de células, tortas pelo
// ruído (sem desenho de favo), que andam; acendem mais onde se cruzam
float causticas(vec2 p, float t) {
	vec2 w = vec2(ruido(p * 2.6 + t * 0.15), ruido(p * 2.6 + 5.2 - t * 0.13)) * 0.38
		+ vec2(ruido(p * 0.6 + t * 0.05), ruido(p * 0.6 + 9.1)) * 0.5;
	float a = celulas(p * 2.1 + w + vec2(t * 0.12, t * 0.07));
	float b = celulas(p * 2.9 - w * 0.8 - vec2(t * 0.07, t * 0.13) + 3.7);
	float ca = 1.0 - smoothstep(0.0, 0.1, a);
	float cb = 1.0 - smoothstep(0.0, 0.12, b);
	return ca * 0.35 + cb * 0.25 + ca * cb * 0.8;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph;
	float alcance;
	// a fileira de pontos da beira (do lado da areia) sobe na areia
	if (w.z > beira - 0.3) {
		w.z = beira + mar_lavada(w.x, TIME, subida, ph, alcance);
	}
	// a malha sobe com a ondulação e as ondinhas (só onde tem pontos perto)
	float dist = beira - w.z;
	float y = 0.0;
	if (dist < 160.0) {
		vec2 g;
		y = swell(w.xz, TIME) + vento_y(w.xz, TIME, g) * smoothstep(0.0, 4.0, dist) * (1.0 - smoothstep(100.0, 155.0, dist));
		// D-358: onde a malha abre (para os lados) a água não sobe (sem vinco);
		// a onda continua lá no desenho (a normal vem do fragmento)
		y *= 1.0 - smoothstep(110.0, 155.0, abs(w.x));
	}
	onda_y = y;
	w.y += y;
	mundo = w;
	// a câmera só desenha até 2 km: os pontos mais longe vêm para 1,9 km pela
	// mesma linha de visão (ficam no mesmo lugar da tela). Assim a água vai até
	// o horizonte, sem a faixa do céu de baixo aparecendo entre os dois
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 ate = w - cam;
	float lg = length(ate);
	if (lg > 1900.0) {
		w = cam + ate * (1900.0 / lg);
	}
	VERTEX = w - MODEL_MATRIX[3].xyz;   // a malha do mar só é deslocada (sem giro nem escala)
}

void fragment() {
	vec2 p = mundo.xz;
	float t = TIME;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 para_cam = cam - mundo;
	float longe = length(para_cam);
	vec3 V = para_cam / longe;
	float px = max(length(fwidth(p)), 1e-4);   // m por ponto da tela
	float dist = beira - p.y;                 // m mar adentro (negativo: em cima da areia)

	// ----- normal: ondulação + vento + ondinhas finas -----
	vec2 g_sw = vec2(0.0);
	if (dist < 135.0) {   // depois disso a ondulação ainda não cresceu (tamanho_onda = 0)
		float e = 0.25;
		float h0 = swell(p, t);
		float hx = swell(p + vec2(e, 0.0), t);
		float hz = swell(p + vec2(0.0, e), t);
		g_sw = vec2(hx - h0, hz - h0) / e;
	}
	vec2 g_v;
	vento_y(p, t, g_v);
	// ondinhas finas do vento: ruído com derivada, em escalas que andam em
	// direções diferentes (não aparece repetição); somem longe (sem tremer)
	vec2 g_fino = vec2(0.0);
	float fino = 1.0 - smoothstep(0.08, 0.6, px);
	if (fino > 0.0) {
		vec2 vd = normalize(vento);
		vec3 n1 = ruido_d(p * 0.7 + vd * t * 0.9);
		vec3 n2 = ruido_d(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 1.9 - vd.yx * t * 1.3 + 7.3);
		g_fino = n1.yz * 0.7 * 0.09 + n2.yz * 1.9 * 0.035;
		if (detalhe > 1.5) {
			vec3 n3 = ruido_d(p * 4.7 + vec2(t * 1.1, -t * 0.7) + 2.1);
			g_fino += n3.yz * 4.7 * 0.012 * (1.0 - smoothstep(0.03, 0.15, px));
		}
		g_fino *= fino;
	}
	// longe, a ondulação também acalma (a malha lá é grossa)
	float liso = 1.0 - smoothstep(0.5, 4.0, px);   // D-268: longe, sem listras tremidas
	vec2 g = g_sw + g_v * (0.35 + 0.65 * liso) + g_fino;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	// longe a superfície vira um espelho mais liso (as ondinhas viram brilho)
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), smoothstep(2.0, 30.0, px) * 0.7));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// ----- corpo da água: profundidade e areia no fundo -----
	float prof = max(dist, 0.0) * 0.07 + max(dist - 25.0, 0.0) * 0.12;   // m de água (praia rasa)
	vec3 corpo = mix(raso, meio, smoothstep(1.2, 6.0, prof));
	corpo = mix(corpo, fundo, smoothstep(6.0, 28.0, prof));
	// a crista fina fica verde-água clara (a luz atravessa a onda)
	float fase = 0.0;
	float lamina_onda = 0.0;
	if (dist < 135.0) {
		fase = fract(mar_fase(p.x, max(dist, 0.0), t));
		lamina_onda = smoothstep(0.55, 0.85, fase) * (1.0 - smoothstep(0.85, 0.95, fase)) * tamanho_onda(max(dist, 0.0));
	}
	float contra_sol = 0.5 + 0.5 * clamp(dot(-V, normalize(vec3(sol_dir.x, 0.0, sol_dir.z))), -1.0, 1.0);
	corpo = mix(corpo, raso * 1.25 + vec3(0.03, 0.06, 0.03), lamina_onda * (0.35 + 0.4 * contra_sol));
	// água rasa: a areia aparece no fundo
	float ver_fundo = exp(-prof * 0.75) * (1.0 - smoothstep(30.0, 60.0, longe) * 0.6);
	if (ver_fundo > 0.01) {
		vec2 torce = g * (0.25 + prof * 0.4);   // a onda entorta o fundo (refração)
		vec2 uv = (p + torce) / 2.3;
		vec3 fundo_areia = texture(areia_foto, uv).rgb;
		fundo_areia = mix(areia_tinta * 0.62, fundo_areia * 0.62 + areia_tinta * 0.2, 1.0 - smoothstep(0.05, 0.4, px));
		// a água tinge o fundo de verde-água (absorve o vermelho primeiro)
		vec3 absorve = exp(-vec3(0.45, 0.09, 0.07) * (prof * 2.2 + 0.3));
		vec3 sob = fundo_areia * absorve;
		if (detalhe > 0.5) {
			// mais fortes com ~0,5-2 m de água (rente à areia e no fundo somem)
			float onde = smoothstep(0.05, 0.5, prof) * (1.0 - smoothstep(1.5, 4.0, prof));
			float luz = causticas(p + torce * 2.0, t) * (1.0 - smoothstep(0.05, 0.35, px)) * onde;
			sob += sob * luz * 1.6 * clamp(sol_dir.y * 1.5, 0.0, 1.0) * (1.0 - tempestade);
		}
		corpo = mix(corpo, sob, ver_fundo * 0.92);
	}

	// de noite o corpo da água escurece (só a lua e o céu escuro)
	corpo *= mix(1.0, 0.3, noite);

	// ----- espuma -----
	float esp = 0.0;
	if (dist < 26.0) {
		float ph;
		float alcance;
		float ponta = mar_lavada(p.x, t, subida, ph, alcance);
		float d_ponta = dist + ponta;   // 0 na ponta da água que sobe
		vec2 corre = vec2(0.0, -t * 0.35);
		// renda de espuma: bolhas em cachos, tortas e de vários tamanhos (não
		// um favo regular); as linhas se quebram onde o ruído manda
		// a espuma é o que sobra entre as bolhas: claro perto das bordas das
		// células (grosso e macio), buracos redondos no meio; o tamanho das
		// bolhas e a grossura mudam pelo ruído (não fica um favo)
		vec2 qw = p * 1.9 + corre + vec2(ruido(p * 0.5 + corre * 0.3), ruido(p * 0.5 + 3.3)) * 1.6;
		float nq = ruido(p * 0.8 + 7.0);
		float f1 = celulas_f(qw).x;
		float rede = smoothstep(0.34 + 0.2 * nq, 0.58 + 0.15 * nq, f1);
		if (detalhe > 0.5) {
			float f1b = celulas_f(qw * 2.6 + 5.0).x;
			rede *= 0.45 + 0.55 * smoothstep(0.2, 0.45, f1b);   // furinhos menores
		}
		float buracos = ruido(p * 0.45 + corre * 0.5) * 0.65 + ruido(p * 1.7 + 4.0) * 0.35;
		rede *= smoothstep(0.3, 0.6, buracos + 0.15 * nq);
		rede = mix(rede, 0.35, smoothstep(0.03, 0.2, px));   // longe vira um véu
		// arrebentação: a frente íngreme da onda vira espuma entre ~2 e 12 m
		float quebra = smoothstep(14.0, 8.0, dist) * smoothstep(0.5, 3.0, dist);
		float frente = smoothstep(0.78, 0.9, fase) * (1.0 - smoothstep(0.97, 1.0, fase));
		float atras = smoothstep(0.0, 0.25, fase) * (1.0 - smoothstep(0.25, 0.7, fase));   // o que sobra depois que passou
		float e_quebra = quebra * (frente * smoothstep(0.35, 0.62, buracos + 0.1) * (0.55 + 0.45 * rede)
			+ atras * rede * smoothstep(0.35, 0.6, buracos) * 0.8);
		// franja branca na ponta da água que sobe na areia
		float franja = (1.0 - smoothstep(0.0, 0.7 + mar_ruido1(p.x * 0.7) * 0.9, d_ponta)) * smoothstep(-px * 2.0, px * 2.0, d_ponta);
		franja *= 0.55 + 0.45 * smoothstep(0.3, 0.6, buracos);
		// renda rala que fica para trás, entre a ponta e a arrebentação
		float faixa = smoothstep(-subida, 0.0, dist) * (1.0 - smoothstep(2.0, 9.0, dist));
		float e_renda = rede * faixa * smoothstep(0.4, 0.7, buracos) * 0.75;
		esp = clamp(max(max(e_quebra, franja), e_renda), 0.0, 1.0);
	} else if (detalhe > 1.5) {
		// carneirinhos lá fora: pouca espuma nos picos do vento
		vec2 gg;
		float pico = vento_y(p, t, gg);
		esp = smoothstep(0.115, 0.13, pico) * smoothstep(0.62, 0.8, ruido(p * 0.07 + t * 0.02)) * 0.6 * (1.0 - smoothstep(0.3, 2.0, px));
		esp *= smoothstep(26.0, 45.0, dist);   // sem emenda com a espuma da beira
	}
	// espuma batendo em volta das ilhas (o costão)
	for (int k = 0; k < 4; k++) {
		vec4 il = ilhas[k];
		if (il.z < 1.0) { continue; }
		vec2 q = (p - il.xy) / il.zw;
		float dm = (length(q) - 1.0) * min(il.z, il.w);   // ~m da beira da ilha
		if (dm < 14.0) {
			float onda_il = 0.5 + 0.5 * sin(t * 0.9 - dm * 0.6 + atan(q.y, q.x) * 7.0);
			float borda = 1.0 - smoothstep(0.0, 2.5 + 3.0 * onda_il, dm + (ruido(p * 0.08) - 0.5) * 8.0);
			float rendas = smoothstep(0.35, 0.65, ruido(p * 0.3 + vec2(t * 0.1, 0.0)));
			esp = max(esp, borda * (0.55 + 0.45 * rendas));
		}
	}
	// longe a espuma vira tom (sem serrilhar)
	esp *= 1.0 - smoothstep(0.6, 3.0, px) * 0.5;

	// ----- Fresnel, reflexo do céu e brilho do sol -----
	float cosv = clamp(dot(n, V), 0.0, 1.0);
	float F = 0.02 + 0.98 * pow(1.0 - cosv, 5.0);
	F = min(F, 0.92) * (1.0 - esp);
	vec3 R = reflect(-V, n);
	vec3 refl = ceu(R);
	// as ilhas aparecem refletidas (escuras) na água entre você e elas
	float rh = length(R.xz);
	if (rh > 1e-3) {
		vec2 Rh = R.xz / rh;
		float subida_r = R.y / rh;   // m que o raio sobe por metro andado
		for (int k = 0; k < 4; k++) {
			vec4 il = ilhas[k];
			float alt = ilhas_alt[k];
			if (il.z < 1.0 || alt < 1.0) { continue; }
			vec2 v = il.xy - p;
			float along = dot(v, Rh);
			if (along <= 0.0) { continue; }
			float r = 0.5 * (il.z + il.w);
			float lado_r = length(v - Rh * along);
			if (lado_r >= r) { continue; }
			float meia = sqrt(r * r - lado_r * lado_r);
			float h_raio = subida_r * max(along - meia * 0.6, 0.0);
			float h_ilha = alt * sqrt(1.0 - (lado_r / r) * (lado_r / r)) * 0.85;
			float cobre = smoothstep(0.0, r * 0.08, r - lado_r) * smoothstep(0.0, 6.0, h_ilha - h_raio);
			vec3 cor_ilha = vec3(0.07, 0.11, 0.07) * (0.35 + 0.65 * clamp(sol_dir.y * 1.4, 0.0, 1.0)) * (1.0 - 0.7 * noite);
			refl = mix(refl, cor_ilha, cobre * 0.75);
		}
	}
	vec3 L = normalize(sol_dir);
	float rl = max(dot(R, L), 0.0);
	// brilho do sol: o disco e o halo largo; nas ondinhas o caminho cintila
	float disco = pow(rl, 900.0) * 9.0 + pow(rl, 90.0) * 0.55 + pow(rl, 12.0) * 0.06;
	float cintila = 1.0;
	if (detalhe > 0.5 && fino > 0.0) {
		// pontinhos de sol que acendem e apagam nas ondinhas (redondos)
		float fa = ruido(p * 4.3 + vec2(t * 1.9, -t * 1.2)) * ruido(p * 7.1 - vec2(t * 1.1, t * 1.7) + 3.0);
		cintila = mix(1.0, 0.35 + 3.0 * smoothstep(0.35, 0.6, fa), fino * 0.75);
	}
	float sol_visivel = smoothstep(-0.05, 0.08, L.y) * (1.0 - tempestade * 0.9);
	vec3 brilho = sol_cor * disco * cintila * sol_visivel * (1.0 - esp);

	// longe, a água encontra o céu no horizonte (o ar entre os dois)
	float ar = max(1.0 - exp(-longe * nevoa_d), smoothstep(1100.0, 1950.0, longe));
	vec3 horiz = ar > 0.01 ? ceu(normalize(vec3(-V.x, 0.0, -V.z))) : vec3(0.0);

	vec3 alb = mix(corpo, espuma_cor, esp) * (1.0 - F);
	alb = mix(alb, vec3(0.0), ar);
	ALBEDO = alb;
	ROUGHNESS = mix(0.4, 0.95, esp);
	EMISSION = (refl * F + brilho) * (1.0 - ar) + horiz * ar * 0.92;
}
