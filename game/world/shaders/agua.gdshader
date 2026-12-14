shader_type spatial;
// Mar da praia (D-063): ondinhas por código, brilho do sol na água e espuma
// perto da areia. Leve: sem textura e sem reflexo em tempo real.
//
// D-245 (etapa 4 do plano visual): turquesa liso, como no Manda Busca. Na
// beira a água é rasa: deixa ver a areia molhada por baixo (mistura com a cor
// da areia, sem transparência de verdade, que pesa no celular), depois
// turquesa claro e, longe, azul mais fundo. Ondinhas mais suaves; a espuma
// tem borda limpa.

uniform vec3 fundo : source_color = vec3(0.04, 0.32, 0.46);
uniform vec3 raso : source_color = vec3(0.14, 0.64, 0.64);
uniform vec3 areia : source_color = vec3(0.42, 0.33, 0.22);
uniform float beira = -95.0;     // z da beira da areia

varying vec3 mundo;

float onda(vec2 p, vec2 d, float freq, float vel) {
	return sin(dot(p, d) * freq + TIME * vel);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = mundo.xz;
	float px = max(length(fwidth(p)), 1e-4);
	// inclinação das ondas (derivadas de três senos), mais suave
	float dx = cos(p.x * 0.35 + TIME * 1.1) * 0.35 * 0.12 + cos((p.x + p.y) * 0.9 + TIME * 1.7) * 0.9 * 0.035;
	float dz = cos(p.y * 0.42 + TIME * 1.3) * 0.42 * 0.14 + cos((p.x + p.y) * 0.9 + TIME * 1.7) * 0.9 * 0.035;
	vec3 n_mundo = normalize(vec3(-dx, 1.0, -dz));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
	float dist = beira - p.y;   // m mar adentro
	vec3 c = mix(raso, fundo, smoothstep(6.0, 70.0, dist));
	// água rasa na beira: a areia aparece por baixo
	c = mix(mix(areia, raso, 0.55), c, smoothstep(0.0, 7.0, dist));
	// espuma na beira, indo e voltando, de borda limpa
	float vai_vem = sin(TIME * 0.6) * 2.0;
	float recorte = 2.2 + 0.6 * onda(p, vec2(1.0, 0.2), 0.45, 1.2) + 0.3 * onda(p, vec2(-0.6, 0.8), 1.3, 1.9);
	float d_esp = dist + vai_vem - recorte;
	float espuma = 1.0 - smoothstep(-px * 2.0, px * 2.0, d_esp);
	espuma *= step(-2.5, dist + vai_vem);
	// uma segunda linha de espuma fina, mais para dentro
	float linha2 = abs(d_esp - 1.6) - 0.18;
	espuma = max(espuma, (1.0 - smoothstep(-px * 2.0, px * 2.0, linha2)) * 0.7);
	c = mix(c, vec3(0.95, 0.97, 0.98), clamp(espuma, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = mix(0.1, 0.9, clamp(espuma, 0.0, 1.0));
	SPECULAR = 0.6;
	METALLIC = 0.0;
}
