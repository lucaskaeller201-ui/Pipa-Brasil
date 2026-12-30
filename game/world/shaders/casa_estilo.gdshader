shader_type spatial;
// D-243: material das casas no estilo novo (CasaEstilo). A cor vem dos pontos
// da malha (uma malha por bloco, um desenho), e o "canal alfa" da cor diz o
// que a peça é: 1 = parede pintada (reboco), 0,8 = telha, 0,6 = madeira,
// 0,5 = plástico/metal, 0,4 = vidro, 0,3 = bloco cerâmico (D-262),
// 0,2 = cimento/calçada, 0,1 = cerâmica de piso. Cada um ganha o
// detalhe da sua foto CC0 (uma leitura de textura, projetada pelo lado
// que a face olha) e a sua aspereza: de perto a parede tem reboco, a telha
// tem grão, o vidro brilha; de longe as versões pequenas da foto (mipmaps)
// viram a cor lisa, sem chuvisco.

uniform sampler2D t_reboco : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_telha : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_concreto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float texturas = 0.0;
uniform vec3 m_reboco = vec3(0.69, 0.66, 0.61);
uniform vec3 m_telha = vec3(0.36, 0.31, 0.23);
uniform vec3 m_concreto = vec3(0.47, 0.43, 0.35);

varying vec3 mundo;
varying vec3 nmundo;
varying vec2 chao_topo;   // D-262: altura do chão (x) e do topo (y) da casa; x enorme = não é casa

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nmundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	chao_topo = UV;
}

float lum(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

// a cor média da foto vem em sRGB; a textura é lida já em linear
float lum_media(vec3 m) {
	return lum(pow(m, vec3(2.2)));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// D-262: ruído suave (manchas e escorridos sem foto nova)
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 base = COLOR.rgb;   // a cor da malha já chega em linear aqui (medido: igual ao StandardMaterial com sRGB)
	float id = COLOR.a;
	vec3 an = abs(nmundo);
	vec2 uv = (an.x > an.y && an.x > an.z) ? mundo.zy : ((an.y > an.z) ? mundo.xz : mundo.xy);
	float det = 1.0;
	float rough = 0.88;
	float spec = 0.3;
	float metal = 0.0;
	if (id > 0.9) {
		// parede pintada: o reboco aparece de leve por baixo da tinta
		if (texturas > 0.5) det = mix(1.0, lum(texture(t_reboco, uv / 2.2).rgb) / lum_media(m_reboco), 0.8);
		rough = 0.92;
	} else if (id > 0.7) {
		// telha de barro: grão e manchas
		if (texturas > 0.5) det = mix(1.0, lum(texture(t_telha, uv / 1.6).rgb) / lum_media(m_telha), 0.85);
		rough = 0.78;
		spec = 0.35;
	} else if (id > 0.55) {
		// madeira pintada: veio fino ao longo da peça
		float veio = sin((uv.x + uv.y * 0.15) * 90.0 + sin(uv.y * 7.0) * 3.0);
		det = 0.93 + 0.07 * veio;
		rough = 0.7;
	} else if (id > 0.45) {
		// plástico (caixa d'água) e metal (maçaneta)
		rough = 0.45;
		spec = 0.5;
	} else if (id > 0.35) {
		// vidro: escuro e liso, reflete o céu
		rough = 0.08;
		spec = 0.9;
		metal = 0.35;
	} else if (id > 0.25) {
		// D-262: bloco cerâmico de 8 furos (29 × 19 cm), fiadas desencontradas,
		// cada bloco num tom de barro, argamassa cinza-areia saindo das juntas
		float u = (an.x > an.z) ? mundo.z : mundo.x;
		float v = mundo.y - (chao_topo.x < 10000.0 ? chao_topo.x : 0.0);
		float fiada = floor(v / 0.2);
		float uu = u / 0.3 + (mod(fiada, 2.0) > 0.5 ? 0.5 : 0.0);
		vec2 cel = vec2(fract(uu), fract(v / 0.2));
		float junta = max(1.0 - smoothstep(0.0, 0.05, cel.y), 1.0 - smoothstep(0.0, 0.045, min(cel.x, 1.0 - cel.x)));
		if (an.y > 0.9) junta = 0.0;
		float tom = hash(vec2(floor(uu), fiada));
		// tom de cada bloco: uns mais queimados (escuros), uns mais claros
		vec3 barro = base * mix(vec3(0.72, 0.7, 0.72), vec3(1.15, 1.12, 1.08), tom);
		barro = mix(barro, vec3(dot(barro, vec3(0.33))), 0.18);   // barro de verdade é menos laranja
		barro *= 0.93 + 0.14 * ruido(vec2(u, v) * 3.0);
		if (texturas > 0.5) barro *= mix(1.0, lum(texture(t_concreto, vec2(u, v) / 1.4).rgb) / lum_media(m_concreto), 0.25);
		vec3 massa = vec3(0.4, 0.37, 0.33) * (0.85 + 0.3 * ruido(vec2(u, v) * 23.0));
		base = mix(barro, massa, junta);
		det = 1.0;
		rough = 0.95;
		spec = 0.2;
	} else if (id < 0.15) {
		// D-256: cerâmica de piso de laje: placas de 45 cm com rejunte, cada
		// placa um tiquinho de outro tom, verniz leve
		vec2 q = uv / 0.45;
		vec2 placa = fract(q);
		float rej = step(placa.x, 0.035) + step(placa.y, 0.035);
		det = 0.93 + 0.12 * hash(floor(q));
		if (texturas > 0.5) det *= mix(1.0, lum(texture(t_concreto, uv / 3.0).rgb) / lum_media(m_concreto), 0.25);
		det *= 1.0 - 0.3 * min(rej, 1.0) * step(0.9, an.y);
		rough = 0.5;
		spec = 0.45;
	} else {
		// cimento e calçada (placas com junta)
		if (texturas > 0.5) det = mix(1.0, lum(texture(t_concreto, uv / 2.0).rgb) / lum_media(m_concreto), 0.6);
		vec2 placa = fract(uv / 1.2);
		float junta = step(placa.x, 0.025) + step(placa.y, 0.025);
		det *= 1.0 - 0.18 * min(junta, 1.0) * step(0.9, an.y);
		rough = 0.95;
	}
	// D-256: nada mais claro que uma tinta branca de verdade (~0,8): o branco
	// "puro" (e o detalhe da foto clareando ainda mais) estourava no sol
	vec3 cor = min(base * clamp(det, 0.65, 1.3), vec3(0.75));
	// D-262: o tempo na casa. Tinta, tijolo, cimento e telha pegam sujeira:
	// respingo de terra até ~70 cm do chão, escorrido de chuva descendo do
	// topo e das janelas, e manchas grandes de umidade. Vidro, madeira e
	// plástico ficam como estão.
	bool envelhece = id > 0.7 || (id > 0.25 && id < 0.35) || id < 0.25;
	if (envelhece) {
		float mancha = ruido(mundo.xz * 0.35 + mundo.y * 0.21) * ruido(vec2(dot(mundo.xz, vec2(0.6, 0.8)), mundo.y) * 0.9);
		float sujo = 0.22 * mancha;
		if (chao_topo.x < 10000.0 && an.y < 0.5) {
			float alt = mundo.y - chao_topo.x;
			float dtopo = max(chao_topo.y - mundo.y, 0.0);
			float h_lado = (an.x > an.z) ? mundo.z : mundo.x;
			// respingo de barro embaixo (a borda sobe e desce com o ruído)
			float resp = 1.0 - smoothstep(0.05, 0.45 + 0.35 * ruido(vec2(h_lado * 1.7, 3.0)), alt);
			cor = mix(cor, cor * vec3(0.66, 0.58, 0.5), resp * 0.8);
			// escorrido: faixas finas verticais, mais fortes perto do topo
			float faixa = ruido(vec2(h_lado * 4.5, mundo.y * 0.12));
			faixa = smoothstep(0.55, 0.95, faixa) * (0.35 + 0.65 * exp(-dtopo * 0.6));
			sujo += 0.3 * faixa;
			// D-352: sombra de canto (o chão e o beiral seguram a luz): a parede
			// escurece rente ao chão e logo embaixo do topo
			cor *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.3, alt)) - 0.14 * (1.0 - smoothstep(0.0, 0.35, dtopo));
		}
		if (id > 0.7 && id < 0.9) {
			// telha: limo e sujeira mais escuros nas manchas
			cor = mix(cor, cor * vec3(0.55, 0.6, 0.45), smoothstep(0.35, 0.8, mancha) * 0.6);
		}
		cor *= 1.0 - sujo;
	}
	// D-267: branco de tinta não passa de ~75% (o branco puro estourava no sol,
	// mais ainda no topo das muretas e das lajes, de frente para o sol)
	float claro = max(cor.r, max(cor.g, cor.b));
	cor *= 1.0 - (nmundo.y > 0.5 ? 0.32 * smoothstep(0.4, 0.9, claro) : 0.25 * smoothstep(0.45, 0.95, claro));
	ALBEDO = cor;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
