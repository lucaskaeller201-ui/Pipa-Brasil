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

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;   // a árvore balança inteira, com fase própria
	vec3 l = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - w;
	float fase = w.x * 0.37 + w.z * 0.23;
	float b = COLOR.g * vento;
	vec3 desl = vec3(sin(TIME * 1.6 + fase + l.y * 0.4), 0.0, sin(TIME * 1.3 + fase * 1.3 + l.x * 0.4)) * 0.07 * b;
	desl += vec3(sin(TIME * 4.1 + l.x * 2.0 + l.z * 1.7), sin(TIME * 3.7 + l.z * 2.1) * 0.5, 0.0) * 0.025 * b * (1.0 - miolo);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * desl;
	escuro = COLOR.r;
}

void fragment() {
	vec3 c;
	if (miolo > 0.5) {
		// o miolo: a média do verde das folhas, mais escuro (é a sombra de dentro)
		c = textureLod(folhas, vec2(0.5), 6.0).rgb * 0.72;
		ALPHA = 1.0;
	} else {
		vec4 t = texture(folhas, UV);
		c = t.rgb;
		ALPHA = t.a;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
	c *= tinta * escuro;
	// o lado de trás do tufo (visto pelos vãos) é o de dentro: mais escuro
	if (!FRONT_FACING) {
		c *= 0.7;
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.22;
	BACKLIGHT = c * 0.35;
}
