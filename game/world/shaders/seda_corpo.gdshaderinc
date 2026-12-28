// D-162: corpo do papel da pipa (seda, laminado e transparente usam o mesmo)
// Papel de seda da pipa (D-075): fibra do papel, leve amassado (relevo), um
// pouco de brilho e, principalmente, a luz ATRAVESSANDO o papel: contra o
// sol a pipa acende na cor dela e as varetas aparecem como sombra por dentro.
// Só desenho: a forma e o movimento vêm da física.

#include "res://game/world/shaders/envergar.gdshaderinc"
uniform float vareta_sup_y = 0.1;
uniform float vareta_inf_y = -0.1;
uniform float arco_altura = 0.0;   // D-343: vareta atravessada em arco (flechinha): quanto o meio sobe
uniform float arco_meia = 1.0;     // meia largura do arco (as pontas dos lados)
uniform float vareta_larg = 0.006;
uniform float transmissao = 0.85;
uniform float laminado = 0.0;   // D-162: 1 = papel laminado (brilho metálico)
// D-203: estampa em alta resolução (imagem) no lugar das cores por pedaço
uniform sampler2D estampa : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float usa_estampa = 0.0;
uniform float estampa_meia = 0.3;   // meia largura da vela (x local)
uniform float estampa_topo = 0.1;   // y local onde o papel começa
uniform float estampa_alt = 0.5;    // altura do papel até a ponta de baixo

varying vec3 local;
varying float vareta;
#include "res://game/world/shaders/skin_efeitos.gdshaderinc"

#include "res://game/world/shaders/vela_mole.gdshaderinc"

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	local = VERTEX;
	// D-303: a vela mole no vento (antes de envergar)
	float tv = TIME;
	float d0 = vela_desloc(UV2, VERTEX.y, tv);
	if (d0 != 0.0) {
		float e = 0.01;
		float dx = vela_desloc(UV2 + vec2(e * sign(UV2.x + 1e-4), 0.0), VERTEX.y, tv) - d0;
		float dy = vela_desloc(UV2, VERTEX.y + e, tv) - d0;
		float w = max(meia_envergadura * 0.7, 0.05);
		vec3 n2 = normalize(vec3(-dx / (e * w) * sign(UV2.x + 1e-4), -dy / e, 1.0));
		NORMAL = normalize(NORMAL + (n2 - vec3(0.0, 0.0, 1.0)) * sign(NORMAL.z + 1e-4));
		VERTEX.z += d0;
	}
	NORMAL = envergar_n(VERTEX, NORMAL);   // D-159
	VERTEX = envergar_v(VERTEX);
}

void fragment() {
	vec2 p = local.xy;
	// fibra fina do papel + manchas largas (seda não é uniforme)
	float fibra = ruido(p * vec2(420.0, 160.0)) * 0.5 + ruido(p * 90.0) * 0.5;
	float mancha = ruido(p * 9.0);
	vec3 base = COLOR.rgb;
	vec2 uv_p = vec2(local.x / estampa_meia * 0.5 + 0.5, (estampa_topo - local.y) / estampa_alt);
	if (usa_estampa > 0.5) {
		vec2 uv = skin_onda(uv_p, TIME + efeito_fase);   // D-342
		base = texture(estampa, clamp(uv, vec2(0.002), vec2(0.998))).rgb;
		fibra = mix(fibra, 1.0, 0.7);   // plástico impresso: quase sem fibra
	}
	ALBEDO = base * (0.93 + 0.07 * fibra) * (0.96 + 0.08 * mancha);
	// amassado: relevo suave de dobras
	float a = ruido(p * 28.0 + vec2(3.1, 7.7));
	float b = ruido(p * 28.0 + vec2(9.2, 1.4));
	NORMAL_MAP = normalize(vec3(0.5 + (a - 0.5) * 0.35, 0.5 + (b - 0.5) * 0.35, 1.0));
	ROUGHNESS = mix(0.55, 0.18, laminado);
	SPECULAR = mix(0.35, 0.9, laminado);
	METALLIC = laminado * 0.3;
	ALBEDO *= 1.0 + 0.25 * laminado;
	EMISSION = skin_emissao(clamp(uv_p, vec2(0.0), vec2(1.0)), base, TIME);   // D-342
#ifdef TRANSPARENTE
	ALPHA = 0.55;   // D-162: plástico transparente (dá para ver o céu)
#endif
	// onde passam as varetas (a central e as duas atravessadas, que vergam)
	float bojo = local.x * local.x * 0.25;
	float v = 1.0 - smoothstep(0.0, vareta_larg, abs(local.x));
	if (arco_altura > 0.0) {
		float ua = clamp(local.x / arco_meia, -1.0, 1.0);
		v = max(v, 1.0 - smoothstep(0.0, vareta_larg, abs(local.y - vareta_sup_y - arco_altura * (1.0 - ua * ua))));
	} else {
		v = max(v, 1.0 - smoothstep(0.0, vareta_larg, abs(local.y - vareta_sup_y - bojo)));
		v = max(v, 1.0 - smoothstep(0.0, vareta_larg, abs(local.y - vareta_inf_y - bojo)));
	}
	vareta = v;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float frente = max(ndl, 0.0);
	float tras = max(-ndl, 0.0);
	// luz que atravessa o papel, mais forte olhando contra o sol
	float contra = pow(max(dot(-VIEW, LIGHT), 0.0), 2.0) * 0.6 + 0.4;
	float passa = tras * transmissao * (1.0 - 0.8 * laminado) * contra * (1.0 - 0.75 * vareta);
	DIFFUSE_LIGHT += (frente + passa) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), mix(40.0, 90.0, laminado)) * mix(0.25, 2.2, laminado) * max(frente, laminado * tras) * ATTENUATION * LIGHT_COLOR / PI;
}
