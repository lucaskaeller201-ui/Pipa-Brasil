shader_type spatial;
// D-355: as luzes dos emotes (sem luz de verdade: só o desenho brilhando).
//   modo 0: anel no chão em volta do pipeiro (na cor da raridade), com um
//           brilho macio por dentro e tracinhos girando na borda
//   modo 1: feixe de luz vertical (cilindro aberto): forte embaixo, some em
//           cima e nas bordas, com faixas subindo
// UV do plano: 0..1 nos dois eixos; do cilindro: x em volta, y de baixo a cima.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int modo = 0;
uniform vec3 cor : source_color = vec3(1.0, 0.8, 0.3);
uniform float forca = 1.0;

void fragment() {
	vec3 c = vec3(0.0);
	if (modo == 0) {
		vec2 q = (UV - 0.5) * 2.0;
		float r = length(q);
		float ang = atan(q.y, q.x);
		float anel = exp(-pow((r - 0.82) / 0.05, 2.0));
		float dentro = (1.0 - smoothstep(0.0, 0.85, r)) * 0.22;
		float tracos = step(0.5, fract(ang / 6.2832 * 18.0 + TIME * 0.6)) * exp(-pow((r - 0.93) / 0.025, 2.0)) * 0.7;
		float pulso = 0.8 + 0.2 * sin(TIME * 4.0);
		c = cor * (anel * pulso + dentro + tracos) * (1.0 - smoothstep(0.97, 1.0, r));
	} else {
		float y = UV.y;
		// some nas bordas do feixe (de lado o cilindro fica de quina para a câmera)
		float borda = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float faixas = 0.75 + 0.25 * sin((y * 6.0 - TIME * 2.5) * 6.2832);
		c = cor * (1.0 - smoothstep(0.0, 1.0, y)) * (0.35 + 0.65 * borda * borda) * faixas * 0.6;
	}
	ALBEDO = c * forca;
}
