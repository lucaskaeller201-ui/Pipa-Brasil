shader_type spatial;
render_mode unshaded, cull_disabled;
// D-159: barbante do bico da pipa (linhas sem luz), envergando junto.
#include "res://game/world/shaders/envergar.gdshaderinc"

void vertex() {
	VERTEX = envergar_v(VERTEX);
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
