shader_type spatial;
// Casinhas da serra, vistas de longe (D-085): leve para a placa de vídeo —
// sem fotos e sem ruído por ponto. Cor de cada casa (MultiMesh), janelas
// escuras numa grade de 3 m, laje cinza em cima e sombra no pé.

varying vec3 mundo;
varying vec3 nm;
varying vec3 cor;
uniform float noite = 0.0;   // D-150: à noite o morro acende (janelas com luz)

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	cor = COLOR.rgb;
}

void fragment() {
	// D-095: cores mais vivas; D-244: no estilo das casas novas (pastel),
	// sem exagerar a saturação
	vec3 c = mix(vec3(dot(cor, vec3(0.3, 0.55, 0.15))), cor, 1.1);
	if (nm.y > 0.5) {
		c = vec3(0.6, 0.59, 0.56);   // laje de cimento
	} else if (nm.y < -0.5) {
		c *= 0.4;
	} else {
		float u = abs(nm.x) > 0.5 ? mundo.z : mundo.x;
		vec2 f = fract(vec2(u / 2.6, mundo.y / 2.9));
		float janela = step(0.35, f.x) * step(f.x, 0.7) * step(0.35, f.y) * step(f.y, 0.75);
		// janela com moldura clara (como as das casas novas) e vidro escuro
		float moldura = step(0.31, f.x) * step(f.x, 0.74) * step(0.31, f.y) * step(f.y, 0.79);
		c = mix(c, vec3(0.92, 0.91, 0.88), (moldura - janela) * 0.8);
		c = mix(c, vec3(0.08, 0.1, 0.13), janela * 0.9);
		c *= mix(0.7, 1.0, clamp(f.y * 3.0, 0.0, 1.0));
		if (noite > 0.5) {
			float acesa = step(0.5, hash(floor(vec2(u / 2.6, mundo.y / 2.9)) + floor(mundo.xz * 0.1)));
			vec3 luz = mix(vec3(1.0, 0.72, 0.38), vec3(1.0, 0.9, 0.7), hash(floor(vec2(u, mundo.y))));
			EMISSION = luz * janela * acesa * 2.2;
		}
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
