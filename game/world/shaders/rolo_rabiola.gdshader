shader_type spatial;
// D-348: o rolo da rabiola enrolada (as fitinhas enroladas no barbante, em
// volta de um papelão). Faixas das cores da rabiola dando a volta em hélice,
// com o vinco entre uma volta e outra e o brilho fosco do papel/plástico.
// Sem textura: leve no Compatibility (iPhone).
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform vec4 c0 : source_color = vec4(0.9, 0.1, 0.1, 1.0);
uniform vec4 c1 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 c2 : source_color = vec4(0.1, 0.3, 0.9, 1.0);
uniform float voltas = 26.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	// UV.x em volta, UV.y ao longo do rolo
	float u = UV.y * voltas + UV.x * 0.6;
	float faixa = floor(u);
	float f = fract(u);
	float k = mod(faixa, 3.0);
	vec3 cor = k < 0.5 ? c0.rgb : (k < 1.5 ? c1.rgb : c2.rgb);
	// cada volta um tiquinho diferente (fita amassada)
	cor *= 0.88 + 0.18 * hash(vec2(faixa, floor(UV.x * 9.0)));
	// o vinco entre as voltas e o barbante branco por cima
	float vinco = smoothstep(0.0, 0.12, f) * smoothstep(1.0, 0.85, f);
	cor *= mix(0.55, 1.0, vinco);
	float barbante = smoothstep(0.03, 0.0, abs(fract(UV.x * 3.0 + UV.y * 0.5) - 0.5) - 0.012);
	cor = mix(cor, vec3(0.92), barbante * 0.6);
	ALBEDO = cor;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
}
