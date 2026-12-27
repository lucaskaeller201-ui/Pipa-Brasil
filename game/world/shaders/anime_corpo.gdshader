shader_type spatial;
render_mode cull_back;
// D-286: corpo do personagem anime (pele e roupas pintadas por parte do
// corpo, luz de desenho).
#include "res://game/world/shaders/anime_roupa.gdshaderinc"
#include "res://game/world/shaders/anime_luz.gdshaderinc"

void fragment() {
	ALBEDO = dobras_roupa(cor_roupa(UV, UV2), UV, UV2);   // D-338: as dobras do pano
	// D-294: o enfeite do sobretudo brilha, pulsando devagar (sobe pela roupa)
	float br = brilho_roupa(UV, UV2);
	if (br > 0.0) {
		EMISSION = detalhe * br * brilho_enfeite * (0.45 + 0.4 * sin(TIME * 2.6 - UV2.y * 7.0));
	}
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}
