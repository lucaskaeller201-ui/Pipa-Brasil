shader_type spatial;
// D-256: material único dos veículos (carro, moto e bicicleta), um desenho por
// peça. Moto e bicicleta (malha nossa): a cor vem dos pontos da malha e o alfa
// diz o material — 1 = pintura (lisa, com o brilho do céu), 0,75 = cromado,
// 0,6 = alumínio escovado, 0,5 = borracha (pneu, manopla, banco), 0,3 =
// plástico, 0,15 = farol e lanterna (acesos de leve), 0,05 = vidro.
// Carro (Car Kit da Kenney, CC0): a cor vem da paleta da Kenney (8 × 4
// quadros) e o quadro diz o material (medido nos modelos: 0,3 vidros, 1,3
// faróis, 2,3 lanternas, 2,2 pneus, 3,2 a parte de baixo); o quadro da
// lataria de cada modelo ganha a cor do carro.

uniform sampler2D paleta : source_color, filter_linear, repeat_disable;
uniform bool usa_paleta = false;
uniform vec3 pintura : source_color = vec3(0.8, 0.1, 0.1);
uniform vec2 celula_pintura = vec2(6.0, 1.0);

float lum(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

void fragment() {
	vec3 base;
	float id;
	if (usa_paleta) {
		vec4 t = texture(paleta, UV);
		base = t.rgb;
		vec2 cel = floor(UV * vec2(8.0, 4.0));
		id = 0.3;
		if (cel == celula_pintura) {
			// a lataria: a cor do carro, com o degradê da paleta (sem o pastel)
			vec3 media = texture(paleta, (celula_pintura + vec2(0.25, 0.5)) / vec2(8.0, 4.0)).rgb;
			base = pintura * clamp(lum(t.rgb) / max(lum(media), 0.02), 0.75, 1.15);
			id = 1.0;
		} else if (cel == vec2(0.0, 3.0)) {
			id = 0.05;   // vidros
		} else if (cel == vec2(1.0, 3.0) || cel == vec2(2.0, 3.0)) {
			id = 0.15;   // faróis (frente) e lanternas (atrás)
		} else if (cel == vec2(3.0, 2.0)) {
			base = vec3(0.07, 0.072, 0.08);   // para-choques e saias: plástico preto (era lilás claro)
		} else if (cel == vec2(2.0, 2.0)) {
			id = 0.5;    // pneus e caixas de roda
		} else if (cel.y == 2.0 && (cel.x == 4.0 || cel.x == 5.0)) {
			id = 0.75;   // rodas e frisos
		} else if (cel.y == 1.0 || cel == vec2(6.0, 2.0)) {
			id = 1.0;    // outras partes pintadas (faixas, teto, spoiler)
		}
	} else {
		base = COLOR.rgb;
		id = COLOR.a;
	}
	float rough = 0.55;
	float metal = 0.0;
	float spec = 0.5;
	vec3 emis = vec3(0.0);
	if (id > 0.9) {
		// pintura automotiva: verniz liso (reflete o céu de lado)
		rough = 0.2;
		metal = 0.15;
		spec = 0.65;
	} else if (id > 0.7) {
		base = max(base, vec3(0.55));
		rough = 0.16;
		metal = 0.95;
	} else if (id > 0.55) {
		rough = 0.35;
		metal = 0.8;
	} else if (id > 0.4) {
		base *= 0.85;
		rough = 0.9;
		spec = 0.25;
	} else if (id > 0.25) {
		rough = 0.5;
		spec = 0.4;
	} else if (id > 0.1) {
		rough = 0.15;
		spec = 0.8;
		emis = base * 0.35;
	} else {
		// vidro escuro: quase só o reflexo
		base = base * 0.12 + vec3(0.01, 0.015, 0.02);
		rough = 0.04;
		spec = 1.0;
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emis;
}
