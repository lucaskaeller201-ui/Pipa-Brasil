shader_type spatial;
// D-269: dentro da Loja de Pipa. A luz do sol quase não entra (só pela
// porta): as luminárias do teto são "pintadas" como um pouco de luz própria
// (EMISSION), sem luz de verdade a mais (pesada no celular). A cor vem dos
// pontos da malha (o alfa diz o material, como nas casas: 0,1 cerâmica,
// 0,4 vidro, 0,5 plástico, 0,6 madeira).

uniform float luz_dentro = 0.42;

varying vec3 mundo;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float id = COLOR.a;
	float rough = 0.8;
	float spec = 0.3;
	if (id > 0.05 && id < 0.15) {
		// cerâmica: placas de 40 cm em tons um pouco diferentes, com rejunte
		vec2 q = mundo.xz / 0.4;
		vec2 f = fract(q);
		float rej = step(f.x, 0.04) + step(f.y, 0.04);
		c *= 0.92 + 0.12 * hash(floor(q));
		c = mix(c, vec3(0.7, 0.68, 0.64), clamp(rej, 0.0, 1.0) * 0.8);
		rough = 0.35;
		spec = 0.5;
	} else if (id > 0.35 && id < 0.45) {
		rough = 0.08;
		spec = 0.7;
	} else if (id > 0.55 && id < 0.65) {
		// madeira: veios
		c *= 0.9 + 0.12 * sin(mundo.y * 40.0 + mundo.x * 7.0 + mundo.z * 7.0);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = c * luz_dentro;
}
