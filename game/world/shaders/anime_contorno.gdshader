shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;
// D-286: contorno de desenho dos personagens anime (casco invertido): a
// malha inflada pela normal e só o lado de dentro desenhado. A grossura é
// medida em pixels (fica igual perto e longe), com um teto em metros (de
// perto, no Perfil, não engrossa demais) e some longe (os bots do outro lado
// do bairro não viram borrões pretos).
uniform vec3 cor : source_color = vec3(0.09, 0.06, 0.07);
uniform float pixels = 2.2;
uniform float teto_m = 0.009;
uniform float some_longe = 45.0;

void vertex() {
	// D-287: o forro do casaco (UV2.x = 21) e o avesso da faixa (29) não
	// ganham contorno (cobriam a roupa por fora)
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float dist = max(-vp.z, 0.05);
	float m_por_px = 2.0 * dist / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float w = min(pixels * m_por_px, teto_m) * clamp((some_longe - dist) / (some_longe * 0.5), 0.0, 1.0);
	vp.xyz += n * w;
	POSITION = PROJECTION_MATRIX * vp;
	if (abs(UV2.x - 21.0) < 0.5 || abs(UV2.x - 29.0) < 0.5) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);   // fora da tela
	}
}

void fragment() {
	ALBEDO = cor;
}
