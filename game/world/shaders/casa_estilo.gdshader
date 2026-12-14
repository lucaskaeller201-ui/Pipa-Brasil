shader_type spatial;
// D-243: material das casas no estilo novo (CasaEstilo). A cor vem dos pontos
// da malha (uma malha por bloco, um desenho), e o "canal alfa" da cor diz o
// que a peça é: 1 = parede pintada (reboco), 0,8 = telha, 0,6 = madeira,
// 0,5 = plástico/metal, 0,4 = vidro, 0,2 = cimento/calçada. Cada um ganha o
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

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nmundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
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
	} else if (id > 0.3) {
		// vidro: escuro e liso, reflete o céu
		rough = 0.08;
		spec = 0.9;
		metal = 0.35;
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
	ALBEDO = min(base * clamp(det, 0.65, 1.3), vec3(0.75));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
}
