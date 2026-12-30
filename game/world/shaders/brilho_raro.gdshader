shader_type spatial;
// D-333: o brilho das pipas raras. Mistura a cor (não soma): somar laranja no
// céu azul virava branco. Um halo macio na cor da raridade com o miolo mais
// claro, sempre de frente para a câmera. A cor vem da partícula (COLOR).
// Para o Compatibility (iPhone): só contas simples, sem textura, sem luz.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float miolo_forca : hint_range(0.0, 1.0) = 0.2;
// D-353: 1 = estrelinha de quatro pontas (brilho cruzado) em vez da bolinha
uniform float estrela = 0.0;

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
	if (estrela > 0.5) {
		// quatro pontas finas (cruz) e um miolinho redondo
		float braco = exp(-abs(q.x) * 14.0) * exp(-abs(q.y) * 2.2) + exp(-abs(q.y) * 14.0) * exp(-abs(q.x) * 2.2);
		halo = clamp(braco + exp(-r2 * 9.0) * 0.7, 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, r2));
	}
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.98, 0.9), miolo);
	ALPHA = clamp(halo * COLOR.a + miolo * COLOR.a, 0.0, 1.0);
}
