shader_type spatial;
// D-299: chama e brilho de verdade para as partículas (aura do sobretudo e
// estouro do corte). Antes era um quadrado com um degradê redondo: no iPhone
// aparecia como quadradinhos ("cubos de Minecraft"). Agora a forma é feita
// aqui, sem textura: a chama tem a ponta que treme e se desfaz em línguas
// (ruído subindo), o miolo branco-amarelo, a borda laranja e vermelha; o
// brilho é um ponto quente com halo suave. A cor vem da partícula (COLOR).
// Para o Compatibility (iPhone): só contas simples, sem textura, sem luz.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int forma = 0;               // 0 chama, 1 brilho (faísca, risco, clarão)
uniform float forca : hint_range(0.0, 4.0) = 1.4;

varying float idade;
varying float semente;

float _h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float _ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(_h(i), _h(i + vec2(1.0, 0.0)), u.x), mix(_h(i + vec2(0.0, 1.0)), _h(i + vec2(1.0, 1.0)), u.x), u.y);
}

float _fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 3; k++) {
		s += a * _ruido(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	// sempre de frente para a câmera (como as partículas do Godot)
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	idade = INSTANCE_CUSTOM.y;            // 0 nasceu, 1 vai sumir
	semente = fract(INSTANCE_CUSTOM.z * 7.31 + INSTANCE_CUSTOM.w * 3.17);
}

void fragment() {
	vec4 cor = COLOR;
	if (forma == 0) {
		// chama: p.y 0 embaixo, 1 em cima
		vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
		float t = TIME * 2.6 + semente * 17.0;
		// a chama dobra e treme mais em cima
		float n1 = _fbm(vec2(p.x * 3.0 + semente * 5.0, p.y * 3.5 - t));
		p.x += (n1 - 0.5) * 0.42 * p.y;
		// gota: redonda embaixo, afinando para a ponta
		float larg = 0.34 * pow(max(1.0 - p.y, 0.0), 0.75) * smoothstep(0.0, 0.22, p.y + 0.06);
		float corpo = 1.0 - smoothstep(larg * 0.45, larg + 0.02, abs(p.x));
		// as línguas: o ruído come a parte de cima
		float n2 = _fbm(vec2(p.x * 6.0 - semente * 3.0, p.y * 5.0 - t * 1.6));
		float linguas = smoothstep(0.1, 0.55, n2 + 0.62 - p.y * 0.95);
		float m = corpo * linguas * smoothstep(0.0, 0.08, p.y);
		// calor: o miolo embaixo e no meio é mais quente
		float calor = m * (1.0 - p.y * 0.55) * (1.0 - abs(p.x) / max(larg, 0.001) * 0.45);
		vec3 c = mix(vec3(0.55, 0.04, 0.0), vec3(1.0, 0.32, 0.02), smoothstep(0.05, 0.35, calor));
		c = mix(c, vec3(1.0, 0.66, 0.1), smoothstep(0.4, 0.75, calor));
		c = mix(c, vec3(1.0, 0.93, 0.7), smoothstep(0.8, 1.0, calor));
		// a cor da partícula tinge a chama (fogo azul, verde...)
		c = mix(c, c * cor.rgb * 1.6, 0.35);
		float vida = smoothstep(0.0, 0.12, idade) * (1.0 - smoothstep(0.55, 1.0, idade));
		ALBEDO = c * forca * 0.75;
		ALPHA = clamp(m * vida * cor.a, 0.0, 1.0);
	} else {
		// brilho: um ponto quente com halo
		vec2 q = (UV - 0.5) * 2.0;
		float r2 = dot(q, q);
		float halo = exp(-r2 * 3.2);
		float miolo = exp(-r2 * 22.0);
		vec3 c = cor.rgb * halo + vec3(1.0, 0.97, 0.9) * miolo;
		ALBEDO = c * forca;
		ALPHA = clamp((halo * 0.8 + miolo) * cor.a, 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, r2));
	}
}
