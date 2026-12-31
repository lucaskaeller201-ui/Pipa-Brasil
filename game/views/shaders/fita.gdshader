shader_type spatial;
// D-360: as fitinhas da rabiola desenhadas pela placa de vídeo. Cada fita é
// uma instância (o nó no barbante e para onde ela sai); a curva mole, a
// torção, o tremor e o escurecido nas torções são as MESMAS contas de
// LinesView._fita (D-354), feitas aqui ponto a ponto. Antes o processador
// montava cada fita ponto a ponto: com 19 bots era o que mais pesava depois
// da física. Eixos da instância: x = para onde sai (lado), y = normal,
// z = para trás no barbante. INSTANCE_CUSTOM: x = comprimento (m),
// y = semente, z = meia largura (m), w = 1 com brilho (fita com vários pedaços).
render_mode unshaded, cull_disabled, shadows_disabled;

varying vec4 cor;

void vertex() {
	float s = UV.x;
	float lado = UV.y;
	float comp = INSTANCE_CUSTOM.x;
	float sem = INSTANCE_CUSTOM.y;
	float meia = INSTANCE_CUSTOM.z;
	float tempo = TIME;
	vec3 saida = vec3(1.0, 0.0, 0.0);
	vec3 normal = vec3(0.0, 1.0, 0.0);
	vec3 dir = vec3(0.0, 0.0, 1.0);
	vec3 baixo = normalize(transpose(mat3(MODEL_MATRIX)) * vec3(0.0, -1.0, 0.0));
	float torce0 = sem * 2.399;
	float voltas = 1.2 + 0.6 * fract(sem * 0.37);
	float f1 = tempo * 15.0 + sem * 1.7;
	float f2 = tempo * 11.0 + sem * 0.9;
	float hs = fract(sem * 0.53);
	float abre = 0.5 + 0.3 * hs + 0.18 * sin(tempo * 2.3 + sem * 2.3) + 0.08 * sin(tempo * 5.1 + sem);
	abre *= clamp(0.45 / max(comp, 0.01), 0.5, 1.0);
	vec3 fora_plano = normal * (comp * 0.3 * (fract(sem * 0.29) - 0.5));
	float treme = sin(f1 - s * 6.0) * s;
	float treme2 = cos(f2 - s * 4.0) * s;
	float lateral = abre * comp * 1.25 * (s - 0.5 * s * s);
	float atras = comp * (0.3 * s + 0.65 * s * s);
	vec3 p = saida * lateral + dir * atras + fora_plano * s + baixo * (comp * 0.18 * s * s)
		+ saida * (comp * 0.16 * treme) + normal * (comp * 0.24 * treme2);
	float ang = torce0 + s * 6.2831853 * voltas + tempo * 6.0 * s;
	float ca = cos(ang);
	float sa = sin(ang);
	vec3 w = (saida * ca + normal * sa) * (meia * (1.0 - 0.2 * s));
	VERTEX = p + w * lado;
	// escurece de lado (darkened 0,25) e um brilho de papel nas torções
	vec3 c = COLOR.rgb * (1.0 - 0.25 * (1.0 - abs(ca)));
	float s2 = sa * sa;
	c = mix(c, vec3(1.0), s2 * s2 * s2 * 0.12 * INSTANCE_CUSTOM.w);
	cor = vec4(c, COLOR.a);
}

void fragment() {
	ALBEDO = cor.rgb;
}
