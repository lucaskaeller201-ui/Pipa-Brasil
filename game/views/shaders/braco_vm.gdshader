shader_type spatial;
render_mode cull_back, depth_draw_opaque, skip_vertex_transform;
// Braços do pipeiro em primeira pessoa (D-116): o próprio personagem
// Rocketbox, com a foto e o relevo dele, no "modelo de visão" (campo de
// visão fixo das mãos, mesmo com a câmera dando zoom na pipa — D-089).

uniform sampler2D foto : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 cor : source_color = vec4(1.0);
uniform bool tem_relevo = false;
uniform float recorte = 0.0;       // > 0: recorte pela transparência
uniform float escala_vm = 1.0;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xy *= escala_vm;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
	BINORMAL = normalize((MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 c = texture(foto, UV) * cor;
	ALBEDO = c.rgb * 0.88;   // a pele saía alaranjada demais contra o céu claro
	if (recorte > 0.0) {
		ALPHA = c.a;
		ALPHA_SCISSOR_THRESHOLD = recorte;
	}
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	if (tem_relevo) {
		NORMAL_MAP = texture(relevo, UV).rgb;
		NORMAL_MAP_DEPTH = 0.6;
	}
	BACKLIGHT = c.rgb * vec3(0.12, 0.05, 0.03);
	float aro = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.55, 0.65, 0.8) * aro * 0.08;
}
