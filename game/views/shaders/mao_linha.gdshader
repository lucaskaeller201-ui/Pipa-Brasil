shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform;
// Linha entre as mãos (D-089), com a mesma projeção das mãos.

// campo de visão próprio: encolhe/estica x e y no espaço da câmera, para a
// mão aparecer como se a câmera tivesse o campo de visão das mãos
uniform float escala_vm = 1.0;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xy *= escala_vm;
	// D-256: sem NORMAL/TANGENT (é sem luz): pedir a tangente de uma malha que
	// não tem fazia o Godot avisar a cada quadro (no navegador, um aviso no
	// console por quadro custa tempo)
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
