shader_type spatial;
render_mode cull_back, depth_draw_opaque, skip_vertex_transform, diffuse_lambert_wrap;   // D-142: luz "embrulha" a pele (mais macia, menos de plástico)
// Mãos em primeira pessoa (D-089). Pele realista (mistura de duas fotos de
// pele CC0, para o tom do pipeiro), relevo e oclusão. A projeção própria
// (escala_vm) deixa as mãos com um campo de visão fixo mesmo quando a câmera
// dá zoom na pipa — é o "modelo de visão" dos jogos em primeira pessoa.

uniform sampler2D pele_clara : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D pele_escura : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform float tom : hint_range(0.0, 1.0) = 0.45;   // 0 = pele clara, 1 = escura
uniform vec3 tinta : source_color = vec3(1.0);
// campo de visão próprio: encolhe/estica x e y no espaço da câmera, para a
// mão aparecer como se a câmera tivesse o campo de visão das mãos
uniform float escala_vm = 1.0;
// braço: sem textura (cor média da pele), com um leve sombreado
uniform bool braco = false;
uniform vec3 cor_braco : source_color = vec3(0.62, 0.42, 0.3);

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xy *= escala_vm;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	BINORMAL = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
}

// D-245 (etapa 6 do plano visual): pele lisa (sem poros e rugas da foto, o
// relevo bem de leve) e o braço sem os pontinhos.
uniform float estilizado = 1.0;

void fragment() {
	if (braco) {
		// D-142: braço com pele de verdade: manchinhas, um tom mais vermelho
		// embaixo, poros e pelinhos finos (relevo procedural), brilho de pele
		vec2 q = UV * vec2(9.0, 26.0);
		float n1 = fract(sin(dot(floor(q), vec2(12.9898, 78.233))) * 43758.5453);
		float n2 = fract(sin(dot(floor(q * 3.1), vec2(39.346, 11.135))) * 24634.6345);
		vec3 c = cor_braco * (estilizado > 0.5 ? 0.985 : 0.93 + 0.08 * n1 + 0.04 * n2);
		c = mix(c, c * vec3(1.06, 0.93, 0.9), smoothstep(0.3, 0.7, UV.x));
		ALBEDO = c;
		ROUGHNESS = 0.52 + 0.1 * n2;
		SPECULAR = 0.35;
		NORMAL_MAP = normalize(vec3(0.5 + 0.08 * (n2 - 0.5), 0.5 + 0.08 * (n1 - 0.5), 1.0));
		NORMAL_MAP_DEPTH = estilizado > 0.5 ? 0.0 : 0.3;
		BACKLIGHT = c * vec3(0.3, 0.12, 0.08);
	} else {
		vec3 c = mix(texture(pele_clara, UV).rgb, texture(pele_escura, UV).rgb, tom);
		if (estilizado > 0.5) {
			// D-246: nível 1,5 (o 3 puxava o claro das bordas: mão "branca")
			vec3 c_liso = mix(textureLod(pele_clara, UV, 1.5).rgb, textureLod(pele_escura, UV, 1.5).rgb, tom);
			c = mix(c, c_liso, 0.6) * 0.9;
		}
		// a foto clara é bem alaranjada: tira um pouco da saturação
		c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.7) * tinta;
		vec3 o = texture(orm, UV).rgb;
		ALBEDO = c;
		AO = o.r;
		AO_LIGHT_AFFECT = 0.6;
		ROUGHNESS = clamp(o.g, 0.4, 0.85);
		SPECULAR = 0.35;
		METALLIC = 0.0;
		NORMAL_MAP = texture(relevo, UV).rgb;
		NORMAL_MAP_DEPTH = estilizado > 0.5 ? 0.12 : 0.35;
		// pele deixa passar um pouco de luz (orelha, dedos contra o sol)
		BACKLIGHT = c * vec3(0.35, 0.12, 0.08);
	}
	// luz de contorno do céu, para a mão não sumir contra o fundo
	float aro = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.55, 0.65, 0.8) * aro * (estilizado > 0.5 ? 0.04 : 0.12);   // D-246: contorno mais fraco
}
