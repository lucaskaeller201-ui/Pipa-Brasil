shader_type spatial;
// D-150: água de piscina de laje: azul-turquesa transparente, ondinhas lentas,
// reflexo do céu na beirada (fresnel) e o desenho de luz no fundo (cáustica)
// feito por código. Leve (sem textura, sem reflexo de verdade).
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec3 raso : source_color = vec3(0.18, 0.72, 0.78);
uniform vec3 fundo : source_color = vec3(0.05, 0.38, 0.55);
uniform float noite = 0.0;

varying vec3 mundo;

float caustica(vec2 p) {
	float t = TIME * 0.6;
	float a = sin(p.x * 5.1 + t) + sin(p.y * 4.3 - t * 1.3) + sin((p.x + p.y) * 3.7 + t * 0.7);
	float b = sin(p.x * 6.7 - t * 0.9) + sin(p.y * 5.9 + t * 1.1);
	return pow(clamp(1.0 - abs(a * 0.35 + b * 0.25), 0.0, 1.0), 6.0);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float dx = cos(p.x * 3.0 + TIME * 1.4) * 0.03 + cos((p.x - p.y) * 5.0 + TIME * 2.1) * 0.02;
	float dz = cos(p.y * 3.4 + TIME * 1.2) * 0.03 + cos((p.x + p.y) * 4.0 + TIME * 1.8) * 0.02;
	vec3 n_mundo = normalize(vec3(-dx, 1.0, -dz));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 c = mix(fundo, raso, 0.6 + 0.4 * caustica(p * 1.6));
	c += vec3(0.6, 0.8, 0.85) * caustica(p * 2.3 + 3.0) * 0.25;
	if (noite > 0.5) {
		c = c * 0.35 + vec3(0.0, 0.25, 0.35) * 0.6;   // à noite: luz da piscina acesa
		EMISSION = vec3(0.05, 0.35, 0.5) * (0.6 + 0.4 * caustica(p * 1.6));
	}
	ALBEDO = c;
	ROUGHNESS = 0.04;
	METALLIC = 0.0;
	SPECULAR = 0.7;
	ALPHA = mix(0.78, 0.95, fres);
}
