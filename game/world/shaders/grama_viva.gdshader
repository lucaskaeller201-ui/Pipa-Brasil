shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// D-249: graminhas 3D (grama_viva.gd). Cada instância é um ponto de uma grade
// que anda com a câmera; o resto sai da célula do mundo (não "anda").

uniform vec4 rua_x1 = vec4(-1000.0, 1000.0, 26.0, 34.0);
uniform vec4 rua_x2 = vec4(-1000.0, 1000.0, -62.0, -54.0);
uniform vec4 rua_z1 = vec4(-60.0, -52.0, -1000.0, 1000.0);
uniform vec4 rua_z2 = vec4(62.0, 70.0, -1000.0, 1000.0);
uniform float praia = 0.0;
uniform float calcadao_z = -30.0;
uniform vec4 sem_grama = vec4(0.0, 0.0, 0.0, 0.0);   // xmin, xmax, zmin, zmax
uniform vec3 cam = vec3(0.0);
uniform float raio = 16.0;
uniform float celula = 0.45;
uniform vec2 vento_dir = vec2(0.0, -1.0);
uniform float vento_forca = 1.0;
// D-268: onde tem casa e calçada (branco) não nasce graminha
uniform sampler2D mascara : filter_linear, repeat_disable;
uniform vec3 mascara_ret = vec3(-320.0, -320.0, 640.0);
uniform float com_mascara = 0.0;

varying float alt;
varying vec3 tom;
varying vec3 ponta;   // D-266: cor da ponta (semente do capim, florzinha)
varying float alto;   // D-266: 1 no capim alto

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

bool dentro(vec4 r, vec2 p, float folga) {
	return p.x > r.x - folga && p.x < r.y + folga && p.y > r.z - folga && p.y < r.w + folga;
}

// 0..1: quanto o chão ali é gramado (a mesma conta do chao.gdshader)
float gramado(vec2 p) {
	if (dentro(rua_x1, p, 1.7) || dentro(rua_x2, p, 1.7) || dentro(rua_z1, p, 1.7) || dentro(rua_z2, p, 1.7)) {
		return 0.0;
	}
	if (praia > 0.5 && p.y < calcadao_z + 0.5) {
		return 0.0;
	}
	if (sem_grama.y > sem_grama.x && dentro(sem_grama, p, 0.0)) {
		return 0.0;
	}
	if (com_mascara > 0.5) {
		vec2 uv = (p - mascara_ret.xy) / mascara_ret.z;
		if (textureLod(mascara, uv, 0.0).r > 0.35) {
			return 0.0;
		}
	}
	return 1.0 - smoothstep(0.6, 0.64, ruido(p * 0.045 + vec2(7.0, 3.0)));
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;                     // ponto da grade, no mundo
	vec2 cel = floor(o.xz / celula + 0.5);
	float h1 = hash(cel);
	float h2 = hash(cel + vec2(17.3, 5.1));
	float h3 = hash(cel + vec2(3.7, 29.9));
	vec2 jit = (vec2(h1, h2) - 0.5) * celula * 0.9;
	vec2 w = o.xz + jit;
	float g = gramado(w);
	// mais ralo onde a grama acaba (borda da terra) e uns vãos aqui e ali
	float vivo = step(h3, g * 0.92);
	float d = length(w - cam.xz);
	float esc = vivo * (1.0 - smoothstep(raio * 0.65, raio, d)) * smoothstep(0.0, 0.25, g);
	// D-266: mato alto (capim de terreno) na beira da terra e em touceiras
	// soltas; o resto é a graminha baixa de antes
	float h4 = hash(cel + vec2(41.0, 13.7));
	float beira_terra = smoothstep(0.2, 0.45, g) * (1.0 - smoothstep(0.75, 0.98, g));
	float touceira = smoothstep(0.62, 0.7, ruido(w * 0.11 + vec2(5.0, 2.0)));
	alto = step(h4, beira_terra * 0.55 + touceira * 0.35);
	float tamanho = mix(mix(0.3, 0.62, h2), mix(0.85, 1.25, h2), alto) * esc;
	float giro = h1 * 6.2832;
	float cs = cos(giro);
	float sn = sin(giro);
	vec3 v = VERTEX;
	v = vec3(v.x * cs - v.z * sn, v.y, v.x * sn + v.z * cs) * vec3(tamanho * 1.3, tamanho, tamanho * 1.3);
	// vento: a ponta deita a favor do vento e balança (ondas que correm)
	float t = COLOR.g;
	float onda = sin(TIME * 2.3 + dot(w, vento_dir) * 0.6 + h1 * 3.0) * 0.5 + 0.6;
	vec2 dobra = vento_dir * (0.25 + 0.35 * onda) * (1.0 + alto * 0.35) * vento_forca * t * t * tamanho;
	v.xz += dobra + vec2(sin(TIME * 5.1 + h2 * 9.0), cos(TIME * 4.3 + h1 * 7.0)) * 0.02 * t * tamanho;
	v.y -= length(dobra) * 0.35 * t;
	VERTEX = v + vec3(jit.x, 0.0, jit.y);
	NORMAL = vec3(0.0, 1.0, 0.0);   // acesa como o chão (sem lado escuro)
	alt = t;
	// verde com uns tufos de capim seco (como as manchas do chão)
	float seco = smoothstep(0.45, 0.8, ruido(w * 0.07 + vec2(1.0, 8.0))) * 0.6 + (h3 > 0.8 ? 0.35 : 0.0);
	vec3 base = mix(vec3(0.2, 0.3, 0.09), vec3(0.3, 0.42, 0.13), h2);
	// D-266: cada tufo um pouco diferente (uns mais azulados, outros mais amarelos)
	base *= mix(vec3(0.92, 0.98, 1.06), vec3(1.08, 1.04, 0.9), h1);
	tom = mix(base, vec3(0.5, 0.47, 0.2), clamp(seco + alto * 0.25, 0.0, 1.0));
	// ponta: capim alto com semente palha; na graminha, umas florzinhas
	// amarelas e brancas (poucas)
	ponta = tom;
	if (alto > 0.5) {
		ponta = mix(vec3(0.72, 0.64, 0.42), vec3(0.6, 0.5, 0.36), h2);
	} else if (h4 > 0.965) {
		ponta = h2 > 0.5 ? vec3(1.0, 0.86, 0.2) : vec3(0.97, 0.96, 0.9);
	}
}

void fragment() {
	// escura no pé (sombra das outras folhas), clara na ponta
	vec3 c = tom * mix(0.6, 1.15, alt);   // D-266: o pé um pouco menos escuro
	c = mix(c, ponta, smoothstep(0.78, 0.95, alt));
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	BACKLIGHT = tom * 0.3;
}
