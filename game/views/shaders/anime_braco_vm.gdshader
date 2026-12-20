shader_type spatial;
render_mode cull_back, depth_draw_opaque, skip_vertex_transform;
// D-286: braços do pipeiro anime em primeira pessoa, no "modelo de visão"
// (como o braco_vm: campo de visão fixo das mãos). Mesma roupa e luz de
// desenho do corpo em terceira pessoa.
#include "res://game/world/shaders/anime_roupa.gdshaderinc"
#include "res://game/world/shaders/anime_luz.gdshaderinc"
uniform float escala_vm = 1.0;
uniform vec4 manga_vm : source_color = vec4(0.0);   // D-280: manga do agasalho

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.xy *= escala_vm;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	int parte = int(UV2.x + 0.5);
	// D-287: na 1ª pessoa só as mangas do sobretudo (a gola, o peito e a saia
	// do casaco ficariam na frente da câmera)
	if (parte == 20 || parte == 21 || parte == 23 || parte == 25 || parte == 26 || parte == 29) {
		discard;
	}
	vec3 c = cor_roupa(UV, UV2);
	if (manga_vm.a > 0.5 && (parte == 1 || parte == 2 || parte == 0)) {
		c = manga_vm.rgb;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
