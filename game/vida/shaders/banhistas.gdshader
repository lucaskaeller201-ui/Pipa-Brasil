shader_type spatial;
render_mode cull_disabled;
// D-268: gente na areia da Praia, vista de longe (40 a 120 m das lajes).
// Uma malha por pose (em pé, deitado na canga, sentado), cada pessoa uma
// instância. COLOR.a diz a peça: 1 pele, 0,6 roupa de banho (cor da
// instância), 0,3 canga (cor da canga em INSTANCE_CUSTOM.y), 0,1 cabelo.
// UV.x: -1 perna esquerda, +1 direita (quem anda), UV.y: altura do quadril.
// INSTANCE_CUSTOM: x = tom da pele (0..1), y = matiz da canga, z = fase,
// w = velocidade de quem anda na beira (0 = parado), m/s.
// Quem anda vai e volta ao longo da beira (x), sem conta no processador.

varying vec3 cor;
varying vec3 cor_roupa;
varying float alt_peito;   // D-360: > 0 no tronco de quem usa biquíni (a altura no corpo)

vec3 matiz(float h) {
	vec3 k = clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	return mix(vec3(1.0), k, 0.75) * 0.85;
}

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	vec3 v = VERTEX;
	float anda = cd.w;
	if (anda > 0.01) {
		// passada: a perna gira no quadril
		float ang = sin(TIME * anda * 3.2 + cd.z * 6.0) * 0.45 * UV.x;
		float dy = v.y - UV.y;
		if (abs(UV.x) > 0.5 && dy < 0.0) {
			v.z += -dy * sin(ang);
			v.y = UV.y + dy * cos(ang);
		}
		// vai e volta: 60 m de um lado para o outro, virando nas pontas
		float ciclo = 120.0 / anda;
		float t = mod(TIME + cd.z * ciclo, ciclo) / ciclo;
		float s = t < 0.5 ? t * 2.0 : 2.0 - t * 2.0;
		float volta = t < 0.5 ? 1.0 : -1.0;
		// a pessoa olha para onde anda (gira em y)
		vec3 g = vec3(v.z * volta, v.y, -v.x * volta);
		v = g + vec3((s - 0.5) * 60.0, 0.0, 0.0);
		v.y += abs(sin(TIME * anda * 3.2 + cd.z * 6.0)) * 0.03;
	} else {
		// parado: respira e mexe um pouco
		v.x += sin(TIME * 0.7 + cd.z * 9.0) * 0.015 * v.y;
	}
	VERTEX = v;
	float peca = COLOR.a;
	vec3 pele = mix(vec3(0.93, 0.74, 0.6), vec3(0.36, 0.22, 0.14), cd.x);
	// D-360: metade das pessoas usa biquíni (a parte de cima no peito)
	// (decidido ponto a ponto no fragmento: a malha é grossa para isso)
	bool mulher = fract(cd.z * 13.7) > 0.5;
	alt_peito = (mulher && peca > 0.98 && abs(UV.x) < 0.5) ? UV.y : -1.0;
	cor_roupa = COLOR.rgb;
	if (peca > 0.8) {
		cor = pele;
	} else if (peca > 0.45) {
		cor = COLOR.rgb;   // (a cor da instância vem multiplicada na cor do ponto, que é branca)
	} else if (peca > 0.2) {
		cor = matiz(cd.y);
	} else {
		cor = vec3(0.08, 0.06, 0.05);
	}
}

void fragment() {
	ALBEDO = cor;
	if (alt_peito > 0.0 && alt_peito > 1.19 && alt_peito < 1.32) {
		ALBEDO = cor_roupa;
	}
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
}
