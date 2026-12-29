shader_type spatial;
// D-347: o escudo da pipa que acabou de subir (ninguém corta por uns
// segundos). Um anel azul-claro bem fraco em volta da pipa, sempre de frente
// para a câmera, com um brilho que corre pela borda. Não esconde a pipa.
// Leve para o Compatibility (iPhone): sem textura, sem luz.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 cor : source_color = vec4(0.55, 0.9, 1.0, 1.0);
uniform float forca : hint_range(0.0, 1.0) = 1.0;   // some no fim da proteção

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float pulso = 0.5 + 0.5 * sin(TIME * 5.0);
	float borda = exp(-pow((r - 0.86) * 9.0, 2.0));
	float dentro = smoothstep(0.92, 0.2, r) * 0.07;
	float ang = atan(q.y, q.x);
	float corre = pow(0.5 + 0.5 * sin(ang * 3.0 - TIME * 4.0), 6.0);
	float a = (borda * (0.32 + 0.18 * pulso + 0.35 * corre) + dentro) * forca;
	ALBEDO = mix(cor.rgb, vec3(1.0), corre * borda * 0.5);
	ALPHA = clamp(a, 0.0, 0.8) * step(r, 1.0);
}
