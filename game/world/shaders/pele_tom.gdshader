shader_type spatial;
// D-226: troca o tom da pele do rosto (cor de pele escolhida no lobby).
// Só muda o que tem cor de pele (cabelo, olhos e barba ficam): compara a
// "cor sem o claro/escuro" de cada ponto com a pele do personagem.

uniform sampler2D foto : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float tem_relevo = 0.0;
uniform vec3 pele : source_color = vec3(0.8, 0.6, 0.48);
uniform vec3 alvo : source_color = vec3(0.8, 0.6, 0.48);

// D-245 (etapa 6 do plano visual): pele lisa, sem poros nem manchas da
// foto (cabelo, olhos e sobrancelha continuam da foto) e sem relevo.
uniform float estilizado = 1.0;

float e_pele(vec3 c) {
	vec3 cn = c / max(c.r + c.g + c.b, 1e-4);
	vec3 pn = pele / max(pele.r + pele.g + pele.b, 1e-4);
	float w = 1.0 - smoothstep(0.035, 0.09, distance(cn, pn));
	return w * smoothstep(0.02, 0.08, max(c.r, max(c.g, c.b)));
}

vec3 tingir(vec3 c) {
	return mix(c, c * (alvo / max(pele, vec3(1e-3))), e_pele(c));
}

void fragment() {
	vec4 c = texture(foto, UV);
	vec3 cor = tingir(c.rgb);
	if (estilizado > 0.5) {
		vec3 liso = textureLod(foto, UV, 2.0).rgb;
		float w = e_pele(c.rgb) * e_pele(liso);
		cor = mix(cor, tingir(liso), w * 0.85);
	}
	ALBEDO = cor;
	ROUGHNESS = 0.7;
	if (tem_relevo > 0.5 && estilizado < 0.5) {
		NORMAL_MAP = texture(relevo, UV).rgb;
	}
}
