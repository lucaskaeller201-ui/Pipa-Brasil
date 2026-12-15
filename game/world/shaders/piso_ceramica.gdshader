shader_type spatial;
// D-262: piso de cerâmica das lajes antigas (era a foto de um piso xadrez,
// que de longe parecia tabuleiro). Placas de 45 cm com rejunte, cada placa um
// tiquinho de outro tom, verniz leve, manchas de uso e de chuva. Uma leitura
// da foto de concreto para o grão; o resto é conta.

uniform vec3 cor : source_color = vec3(0.62, 0.3, 0.2);
uniform vec3 rejunte : source_color = vec3(0.5, 0.47, 0.43);
uniform float placa = 0.45;
uniform sampler2D t_concreto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float texturas = 0.0;
uniform vec3 m_concreto = vec3(0.47, 0.43, 0.35);

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 q = mundo.xz / placa;
	vec2 f = fract(q);
	float borda = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float rej = 1.0 - smoothstep(0.012, 0.03, borda);
	vec3 c = cor * (0.92 + 0.14 * hash(floor(q)));
	if (texturas > 0.5) {
		float g = dot(texture(t_concreto, mundo.xz / 3.0).rgb, vec3(0.3, 0.59, 0.11));
		float gm = dot(pow(m_concreto, vec3(2.2)), vec3(0.3, 0.59, 0.11));
		c *= mix(1.0, g / gm, 0.2);
	}
	// uso e chuva: manchas grandes mais escuras e foscas
	float mancha = ruido(mundo.xz * 0.45) * ruido(mundo.xz * 1.3 + 7.0);
	c *= 1.0 - 0.22 * smoothstep(0.15, 0.6, mancha);
	c = mix(c, rejunte * (0.85 + 0.2 * ruido(mundo.xz * 9.0)), rej);
	ALBEDO = c;
	ROUGHNESS = mix(0.35, 0.9, max(rej, smoothstep(0.2, 0.6, mancha)));
	SPECULAR = mix(0.5, 0.25, rej);
}
