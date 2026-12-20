shader_type spatial;
render_mode cull_back;
// D-286: cabelo (e boné) dos personagens anime: uma cor só, com o brilho de
// anime onde a luz bate de cheio. usar_cor_vertice: o boné (costuras e o lado
// de baixo da aba vêm na cor do vértice).
#include "res://game/world/shaders/anime_luz.gdshaderinc"
uniform vec3 cor : source_color = vec3(0.08, 0.07, 0.08);
uniform bool usar_cor_vertice = false;

void fragment() {
	vec3 c = cor;
	if (usar_cor_vertice) {
		c *= COLOR.rgb;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
