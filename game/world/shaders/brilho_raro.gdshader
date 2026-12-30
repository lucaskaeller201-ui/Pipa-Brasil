shader_type spatial;
// D-333: o brilho das pipas raras. Mistura a cor (não soma): somar laranja no
// céu azul virava branco. Um halo macio na cor da raridade com o miolo mais
// claro, sempre de frente para a câmera. A cor vem da partícula (COLOR).
// Para o Compatibility (iPhone): só contas simples, sem textura, sem luz.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float miolo_forca : hint_range(0.0, 1.0) = 0.2;
// D-353: 1 = estrelinha de quatro pontas (brilho cruzado) em vez da bolinha
uniform float estrela = 0.0;
// D-354 (efeitos dos emotes): forma 0 bolinha, 1 estrela, 2 coração, 3 pipinha
// de papel (losango com as varetas), 4 clarão (bola grande bem macia)
uniform int forma = 0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r2 = dot(q, q);
	float halo = exp(-r2 * 2.4) * (1.0 - smoothstep(0.8, 1.0, r2));
	float miolo = exp(-r2 * 16.0) * miolo_forca;
	int f = forma;
	if (estrela > 0.5) {
		f = 1;
	}
	if (f == 2) {
		// coração: a curva (x² + y² − 1)³ − x² y³ ≤ 0, de ponta para baixo
		vec2 h = vec2(q.x * 1.25, -q.y * 1.25 + 0.25);
		float a = h.x * h.x + h.y * h.y - 1.0;
		float v = a * a * a - h.x * h.x * h.y * h.y * h.y;
		halo = 1.0 - smoothstep(-0.02, 0.02, v);
		miolo = halo * exp(-dot(h - vec2(-0.35, 0.35), h - vec2(-0.35, 0.35)) * 6.0) * 0.8;
	} else if (f == 3) {
		// pipinha: losango cheio (cor da partícula) com as duas varetas claras
		float d = abs(q.x) * 1.25 + abs(q.y + 0.1) * 0.95;
		halo = 1.0 - smoothstep(0.86, 0.92, d);
		float vareta = (1.0 - smoothstep(0.0, 0.05, abs(q.x))) + (1.0 - smoothstep(0.0, 0.05, abs(q.y + 0.25)));
		miolo = clamp(vareta, 0.0, 1.0) * halo * 0.7;
	} else if (f == 4) {
		halo = exp(-r2 * 3.0) * (1.0 - smoothstep(0.85, 1.0, r2));
		miolo = exp(-r2 * 12.0) * 0.8;
	}
	if (f == 1) {
		// quatro pontas finas (cruz) e um miolinho redondo
		float braco = exp(-abs(q.x) * 14.0) * exp(-abs(q.y) * 2.2) + exp(-abs(q.y) * 14.0) * exp(-abs(q.x) * 2.2);
		halo = clamp(braco + exp(-r2 * 9.0) * 0.7, 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, r2));
	}
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.98, 0.9), miolo);
	ALPHA = clamp(halo * COLOR.a + miolo * COLOR.a, 0.0, 1.0);
}
