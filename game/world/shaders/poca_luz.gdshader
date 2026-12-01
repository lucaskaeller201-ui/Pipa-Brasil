shader_type spatial;
// D-135: poça de luz do poste no chão (somada à cor da cena, sem luz real).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 cor = vec3(1.0, 0.72, 0.38);
uniform float forca = 0.7;   // D-150: um pouco mais forte

void fragment() {
	float d = UV.x;
	float f = pow(1.0 - clamp(d, 0.0, 1.0), 2.2);
	ALBEDO = cor * f * forca;
}
