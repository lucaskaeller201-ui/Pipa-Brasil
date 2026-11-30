shader_type spatial;
// D-142: relógio de prata no pulso esquerdo, com a mesma projeção das mãos
// (escala_vm), para ficar grudado no pulso mesmo com o zoom da pipa.
render_mode cull_back, depth_draw_opaque, skip_vertex_transform;

uniform vec3 cor : source_color = vec3(0.82, 0.83, 0.86);
uniform float metal = 1.0;
uniform float aspereza = 0.22;
uniform vec3 brilho : source_color = vec3(0.0);
uniform float escala_vm = 1.0;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xy *= escala_vm;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ALBEDO = cor;
	METALLIC = metal;
	ROUGHNESS = aspereza;
	EMISSION = brilho;
	// reflexo do céu no metal (o relógio não fica cinza chapado)
	float aro = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION += vec3(0.6, 0.7, 0.85) * aro * 0.25 * metal;
}
