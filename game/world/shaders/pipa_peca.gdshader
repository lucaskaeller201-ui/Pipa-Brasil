shader_type spatial;
render_mode cull_disabled;
// D-159: varetas e barbantes da pipa, envergando junto com o papel.
#include "res://game/world/shaders/envergar.gdshaderinc"
uniform float rugosidade = 0.8;

void vertex() {
	NORMAL = envergar_n(VERTEX, NORMAL);
	VERTEX = envergar_v(VERTEX);
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = rugosidade;
}
