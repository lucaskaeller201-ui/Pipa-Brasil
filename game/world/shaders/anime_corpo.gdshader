shader_type spatial;
render_mode cull_back;
// D-286: corpo do personagem anime (pele e roupas pintadas por parte do
// corpo, luz de desenho).
#include "res://game/world/shaders/anime_roupa.gdshaderinc"
#include "res://game/world/shaders/anime_luz.gdshaderinc"

void fragment() {
	ALBEDO = cor_roupa(UV, UV2);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
