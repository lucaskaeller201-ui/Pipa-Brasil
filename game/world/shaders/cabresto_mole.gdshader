shader_type spatial;
// D-348: o cabresto (barbante) mole: frouxo (na mão, sem a linha puxando) ele
// faz barriga para baixo e balança; com a linha esticada fica quase reto e só
// treme um pouco no vento. UV.x: 0 na pipa, 1 no nó; UV.y: qual perna.
// Só desenho: a física continua com o cabresto da pipa (o ponto do nó).
render_mode cull_back, diffuse_lambert;

uniform float folga : hint_range(0.0, 1.0) = 0.0;     // 0 esticado, 1 frouxo
uniform float balanco : hint_range(0.0, 3.0) = 0.3;   // o quanto balança
uniform vec3 empurra = vec3(0.0);                     // m: a mão mexeu (balanço que sobra)
uniform vec4 cor : source_color = vec4(0.96, 0.94, 0.88, 1.0);

void vertex() {
	float t = UV.x;
	float barriga = 4.0 * t * (1.0 - t);
	// para baixo no espaço da pipa
	vec3 baixo = normalize((inverse(MODEL_MATRIX) * vec4(0.0, -1.0, 0.0, 0.0)).xyz);
	vec3 perna = normalize(CUSTOM0.xyz);
	vec3 cai = normalize(baixo - perna * dot(baixo, perna) + vec3(1e-4));
	vec3 lado = normalize(cross(perna, cai) + vec3(1e-4));
	float comp = CUSTOM0.w;
	float fase = UV.y * 1.7;
	float bal = sin(TIME * (6.0 - 2.0 * folga) + fase + t * 1.5) * (0.004 + 0.02 * folga) * balanco;
	vec3 desvio = cai * folga * comp * 0.16 * barriga + lado * bal * barriga * comp * 2.5;
	desvio += (inverse(MODEL_MATRIX) * vec4(empurra, 0.0)).xyz * barriga;
	VERTEX += desvio;
}

void fragment() {
	ALBEDO = cor.rgb;
	ROUGHNESS = 0.9;
}
