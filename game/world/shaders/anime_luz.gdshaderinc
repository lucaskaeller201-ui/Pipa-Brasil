// D-286: luz de desenho animado (cel shading) dos personagens anime: a luz do
// sol tem só dois tons (iluminado ou na sombra, com a borda um pouco macia
// para não serrilhar no celular). A sombra do ambiente (o céu) continua vindo
// do Godot, então a hora do dia (manhã, pôr do sol) muda a cor da sombra.
uniform float macio : hint_range(0.0, 0.3) = 0.06;
uniform float brilho_borda : hint_range(0.0, 1.0) = 0.0;
uniform float sombra_min : hint_range(0.0, 1.0) = 0.0;   // rosto: a sombra é mais clara
uniform float recebe_sombra : hint_range(0.0, 1.0) = 1.0;   // rosto: a sombra do cabelo pesa menos

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lado = smoothstep(0.02, 0.02 + macio, ndl);
	// a sombra projetada também em degrau
	float sombra = mix(1.0, smoothstep(0.3, 0.6, ATTENUATION), recebe_sombra);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(sombra_min, 1.0, lado * sombra) * 0.92;
	if (brilho_borda > 0.0) {
		// brilho de anime no cabelo: uma faixa estreita onde a luz bate de cheio
		vec3 meio = normalize(LIGHT + VIEW);
		float x = dot(NORMAL, meio);
		float b = smoothstep(0.86, 0.89, x) * (1.0 - smoothstep(0.95, 0.98, x)) * lado * sombra;
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * b * brilho_borda;
	}
}
