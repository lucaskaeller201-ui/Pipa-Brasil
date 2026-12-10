shader_type spatial;
// D-226: troca o tom da pele do rosto (cor de pele escolhida no lobby).
// Só muda o que tem cor de pele (cabelo, olhos e barba ficam): compara a
// "cor sem o claro/escuro" de cada ponto com a pele do personagem.

uniform sampler2D foto : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float tem_relevo = 0.0;
uniform vec3 pele : source_color = vec3(0.8, 0.6, 0.48);
uniform vec3 alvo : source_color = vec3(0.8, 0.6, 0.48);

vec3 tingir(vec3 c) {
	vec3 cn = c / max(c.r + c.g + c.b, 1e-4);
	vec3 pn = pele / max(pele.r + pele.g + pele.b, 1e-4);
	float w = 1.0 - smoothstep(0.035, 0.09, distance(cn, pn));
	w *= smoothstep(0.02, 0.08, max(c.r, max(c.g, c.b)));
	return mix(c, c * (alvo / max(pele, vec3(1e-3))), w);
}

void fragment() {
	vec4 c = texture(foto, UV);
	ALBEDO = tingir(c.rgb);
	ROUGHNESS = 0.7;
	if (tem_relevo > 0.5) {
		NORMAL_MAP = texture(relevo, UV).rgb;
	}
}
