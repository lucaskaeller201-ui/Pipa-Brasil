shader_type spatial;
// D-352: arco-íris depois da chuva. Uma faixa em arco (UV.y de dentro para
// fora) com as cores na ordem de verdade (violeta por dentro, vermelho por
// fora), bordas macias, somando luz no céu (não tampa nada). Um segundo arco,
// fraquinho e com as cores invertidas, por fora (como no céu de verdade).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float forca = 0.0;
varying float altura;

void vertex() {
	altura = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

vec3 espectro(float x) {
	// x: 0 = violeta (dentro) … 1 = vermelho (fora)
	vec3 c = vec3(0.0);
	c += vec3(0.55, 0.2, 0.9) * exp(-pow((x - 0.05) / 0.12, 2.0));
	c += vec3(0.15, 0.3, 1.0) * exp(-pow((x - 0.25) / 0.12, 2.0));
	c += vec3(0.1, 0.9, 0.35) * exp(-pow((x - 0.47) / 0.12, 2.0));
	c += vec3(1.0, 0.92, 0.15) * exp(-pow((x - 0.66) / 0.1, 2.0));
	c += vec3(1.0, 0.5, 0.1) * exp(-pow((x - 0.8) / 0.09, 2.0));
	c += vec3(1.0, 0.12, 0.08) * exp(-pow((x - 0.95) / 0.1, 2.0));
	return c;
}

void fragment() {
	float x = UV.y;
	// arco principal: 0..0.62 da faixa; o secundário: 0.78..1
	float prim = smoothstep(0.0, 0.08, x) * smoothstep(0.62, 0.54, x);
	vec3 c = espectro(clamp(x / 0.6, 0.0, 1.0)) * prim;
	float sec = smoothstep(0.76, 0.82, x) * smoothstep(1.0, 0.94, x);
	c += espectro(1.0 - clamp((x - 0.78) / 0.22, 0.0, 1.0)) * sec * 0.28;
	// as pontas somem perto do chão e o meio é um pouco mais forte
	float pontas = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	// nada abaixo do chão (além do mapa o céu de baixo é só névoa)
	float chao = smoothstep(2.0, 40.0, altura);
	ALBEDO = c * forca * pontas * chao * 0.55;
}
