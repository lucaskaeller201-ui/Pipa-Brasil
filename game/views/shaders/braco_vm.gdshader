shader_type spatial;
render_mode cull_back, depth_draw_opaque, skip_vertex_transform;
// Braços do pipeiro em primeira pessoa (D-116): o próprio personagem
// Rocketbox, com a foto e o relevo dele, no "modelo de visão" (campo de
// visão fixo das mãos, mesmo com a câmera dando zoom na pipa — D-089).

uniform sampler2D foto : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 cor : source_color = vec4(1.0);
uniform bool tem_relevo = false;
uniform float recorte = 0.0;       // > 0: recorte pela transparência
uniform float escala_vm = 1.0;

// D-280: a manga do agasalho (manga.a > 0): o que é tronco e braço (pelos
// ossos, partes[] como no roupa_agasalho) fica da cor da manga
uniform vec4 manga : source_color = vec4(0.0);
uniform int partes[128];
varying float w_manga;

float _e_manga(int k) {
	int g = partes[clamp(k, 0, 127)];
	return (g == 0 || g == 1) ? 1.0 : 0.0;
}

void vertex() {
	w_manga = _e_manga(int(BONE_INDICES.x)) * BONE_WEIGHTS.x + _e_manga(int(BONE_INDICES.y)) * BONE_WEIGHTS.y
		+ _e_manga(int(BONE_INDICES.z)) * BONE_WEIGHTS.z + _e_manga(int(BONE_INDICES.w)) * BONE_WEIGHTS.w;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xy *= escala_vm;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	BINORMAL = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
}

// D-209: pele mais natural (o Lucas achou o braço "pixelado"): a foto do
// corpo inteiro tem 512 px, então no braço de perto a cor vem de um nível
// mais liso da foto, com poros, veias de leve e o brilho do sol.
uniform float pele_detalhe = 1.0;
uniform vec3 tom_mul = vec3(1.0);   // D-226: cor de pele escolhida (multiplica a pele)

float _h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float _ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(_h(i), _h(i + vec2(1.0, 0.0)), f.x), mix(_h(i + vec2(0.0, 1.0)), _h(i + vec2(1.0, 1.0)), f.x), f.y);
}

// D-245 (etapa 6 do plano visual): braço liso, sem poros, veias e relevo
// da foto; a manga com menos textura de pano.
uniform float estilizado = 1.0;

void fragment() {
	vec4 c = texture(foto, UV) * cor;
	vec3 liso = textureLod(foto, UV, 2.0).rgb * cor.rgb;
	if (estilizado > 0.5) {
		// D-246: o nível 2,5 da foto puxava o claro das bordas do mapa (braço
		// "muito branco"): nível 1,5 e só a luz do borrado, com a cor da pele
		liso = textureLod(foto, UV, 1.5).rgb * cor.rgb;
		c.rgb = mix(c.rgb, liso, 0.45);
	}
	// é pele? (avermelhada, nem escura nem cinza)
	float pele = pele_detalhe * smoothstep(0.03, 0.14, liso.r - liso.b) * smoothstep(0.15, 0.32, liso.r) * smoothstep(-0.02, 0.06, liso.r - liso.g);
	vec3 base = mix(c.rgb, mix(c.rgb, liso, estilizado > 0.5 ? 1.0 : 0.65), pele);
	float poros = 0.5;
	if (estilizado < 0.5) {
		// poros e manchinhas
		poros = _ruido(UV * 900.0);   // D-211: um ruído só (mais leve no celular)
		base *= 1.0 + (poros - 0.5) * 0.09 * pele;
		// veias: linhas finas de um ruído "dobrado", um pouco mais azuladas
		vec2 uv_v = UV * vec2(38.0, 18.0);
		float rv = _ruido(uv_v);
		float veia = smoothstep(0.9, 1.0, 1.0 - abs(rv * 2.0 - 1.0)) * pele;
		base = mix(base, base * vec3(0.82, 0.85, 0.96), veia * 0.2);
	}
	base = mix(base, base * tom_mul, pele);
	if (manga.a > 0.5 && w_manga > 0.5) {
		float dob = clamp(dot(liso, vec3(0.333)) / max(dot(textureLod(foto, UV, 4.0).rgb, vec3(0.333)), 0.05), 0.85, 1.15);
		base = manga.rgb * dob / 0.74;   // (o ALBEDO multiplica por 0,74 embaixo)
		pele = 0.0;
	}
	ALBEDO = base * (estilizado > 0.5 ? 0.74 : 0.86);   // a pele saía alaranjada demais contra o céu claro; D-246: mais escura (estava clara/branca)
	if (recorte > 0.0) {
		ALPHA = c.a;
		ALPHA_SCISSOR_THRESHOLD = recorte;
	}
	// o brilho do sol na pele (mais lisa e com mais reflexo que a roupa)
	ROUGHNESS = mix(0.7, 0.48 + poros * 0.1, pele);
	SPECULAR = mix(0.3, 0.5, pele);
	if (tem_relevo && estilizado < 0.5) {
		NORMAL_MAP = texture(relevo, UV).rgb;
		NORMAL_MAP_DEPTH = 0.6;
	}
	BACKLIGHT = c.rgb * vec3(0.16, 0.06, 0.03);
	float aro = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = (vec3(0.55, 0.65, 0.8) * aro * 0.08 + vec3(1.0, 0.55, 0.4) * aro * 0.04 * pele) * (estilizado > 0.5 ? 0.35 : 1.0);   // D-246: contorno mais fraco (embranquecia)
}
