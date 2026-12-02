shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// D-162: pipa de plástico transparente.
#define TRANSPARENTE
#include "res://game/world/shaders/seda_corpo.gdshaderinc"
