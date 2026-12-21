shader_type spatial;
// D-301: a parede de luz azul que divide o mapa no Campeonato. Mais forte
// embaixo (a linha no chão), sumindo para cima, com faixas que correm e um
// brilho que sobe. Sem textura, sem luz (Compatibility do iPhone).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 cor : source_color = vec3(0.2, 0.55, 1.0);
uniform float comprimento = 240.0;   // m (para as faixas terem tamanho de verdade)
uniform float altura = 30.0;          // m
uniform float base_y = 0.5;           // 0..1: onde fica o chão (de baixo para cima)

void fragment() {
	float y = 1.0 - UV.y;                         // 0 embaixo, 1 em cima
	float h = max(y - base_y, 0.0) * altura;      // m acima do chão (mais ou menos)
	float chao = exp(-h * 0.9);
	// a cortina: forte até ~8 m (a altura de uma laje e mais um pouco) e
	// sumindo para cima, com uma borda clara no alto da parte forte
	float cortina = (0.55 * (1.0 - smoothstep(6.0, 12.0, h)) + 0.18 * exp(-h * 0.05));
	float z = UV.x * comprimento;
	float faixas = 0.5 + 0.5 * sin(z * 1.6 - TIME * 2.0);
	float grade = smoothstep(0.92, 1.0, 0.5 + 0.5 * sin(z * 0.8)) * 0.35;
	float borda = exp(-abs(h - 8.0) * 2.5) * 0.7;
	float sobe = smoothstep(0.86, 1.0, 0.5 + 0.5 * sin(h * 1.4 - TIME * 3.2));
	float a = chao * 0.9 + cortina * (0.6 + 0.4 * faixas) + grade * cortina + borda + sobe * cortina * 0.6;
	a *= step(base_y - 0.02, y);                  // nada embaixo do chão
	ALBEDO = (cor + vec3(0.25) * chao) * 1.2;
	ALPHA = clamp(a, 0.0, 1.0);
}
