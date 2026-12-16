shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// D-249: copa cheia (arvore_cheia.gd). Tufos de folhas com recorte e um miolo
// fechado; luz de bola (normais para fora do centro), escurece por dentro e
// embaixo (COLOR.r) e balança com o vento (COLOR.g, mais na borda e em cima).

uniform sampler2D folhas : source_color, filter_linear_mipmap, repeat_disable;
uniform float miolo = 0.0;      // 1 = o miolo fechado (sem recorte)
uniform vec3 tinta : source_color = vec3(1.0);
uniform float vento = 1.0;

varying float escuro;
varying float tom;   // D-265: o tom de cada tufo (0..1)

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;   // a árvore balança inteira, com fase própria
	vec3 l = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - w;
	float fase = w.x * 0.37 + w.z * 0.23;
	float b = COLOR.g * vento;
	vec3 desl = vec3(sin(TIME * 1.6 + fase + l.y * 0.4), 0.0, sin(TIME * 1.3 + fase * 1.3 + l.x * 0.4)) * 0.07 * b;
	desl += vec3(sin(TIME * 4.1 + l.x * 2.0 + l.z * 1.7), sin(TIME * 3.7 + l.z * 2.1) * 0.5, 0.0) * 0.025 * b * (1.0 - miolo);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * desl;
	escuro = COLOR.r;
	tom = COLOR.b;
}

void fragment() {
	vec3 c;
	if (miolo > 0.5) {
		// o miolo: a média do verde das folhas, mais escuro (é a sombra de dentro)
		c = textureLod(folhas, vec2(0.5), 6.0).rgb * 0.78;
		ALPHA = 1.0;
	} else {
		vec4 t = texture(folhas, UV);
		c = t.rgb;
		// D-265: tufo visto de lado (de quina) estica a imagem em riscas; some
		// aos poucos (o miolo e os outros tufos cobrem): a borda da copa fica
		// recortada em folhas, sem as "lâminas" verdes
		vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		float de_frente = abs(dot(face, normalize(VIEW)));
		ALPHA = t.a * smoothstep(0.12, 0.38, de_frente) * 1.6;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
	c *= tinta * escuro;
	// D-265: cada tufo num tom (verde mais amarelado ou mais fundo)
	if (miolo < 0.5) {
		c *= mix(vec3(0.9, 0.95, 0.92), vec3(1.1, 1.06, 0.9), tom);
	}
	// o lado de trás do tufo (visto pelos vãos) é o de dentro: mais escuro
	if (!FRONT_FACING) {
		c *= 0.7;
	}
	ALBEDO = c;
	ROUGHNESS = 0.72;   // D-265: folha tem um brilho leve no sol
	SPECULAR = 0.3;
	BACKLIGHT = c * 0.45;   // a luz atravessa a folha
}
