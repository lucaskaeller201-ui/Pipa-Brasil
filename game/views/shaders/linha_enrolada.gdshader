shader_type spatial;
// D-209: a linha enrolada na carretilha, na cor da sua linha.
// D-348: como a da foto do Lucas (carretel de linha de verdade): fosca e
// áspera, com relevo. A linha vai cruzada (as voltas vão e voltam em
// diagonal, fazendo losanguinhos), cada fio é torcido (riscos finos ao longo
// dele) e tem uma penugem clara de lado. O relevo vem pelo NORMAL_MAP (a luz
// acompanha). Sem textura (só conta): leve no Compatibility (iPhone). Os
// detalhes finos somem suavemente quando ficam menores que um ponto da tela
// (fwidth), para não piscar de longe.

uniform vec4 cor : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform float brilho = 1.0;
// D-227: linha de 2 ou 3 cores: cada volta é feita de pedacinhos de cada cor
uniform vec4 cor2 : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform vec4 cor3 : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform int n_cores = 1;
// D-309: as voltas de cima (da última linha que entrou) cobrem `cobre` da
// largura, volta por volta; ao lado aparece a camada de baixo
uniform vec4 cor_baixo : source_color = vec4(0.9, 0.9, 0.9, 1.0);
uniform float cobre = 1.0;
const float VOLTAS = 140.0;     // camadas (para o `cobre`)
const float FIOS = 46.0;        // fios lado a lado de uma lateral à outra (grossos o bastante para aparecer no celular)
const float CRUZA = 1.6;        // larguras que a volta anda de lado em cada giro (cruzada)
const float CELULA = 6.0;       // fios em cada losango

float _h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float _ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(_h(i), _h(i + vec2(1.0, 0.0)), f.x), mix(_h(i + vec2(0.0, 1.0)), _h(i + vec2(1.0, 1.0)), f.x), f.y);
}

// o perfil de um fio redondo (1 no meio, 0 no vão) e a inclinação dele;
// some para a média quando o fio fica menor que um ponto da tela
vec2 _fio(float f, float aa) {
	float x = fract(f) - 0.5;
	float alto = sqrt(max(0.0, 1.0 - 4.0 * x * x));
	float incl = -4.0 * x / max(alto, 0.15);
	float some = clamp(aa * 1.5 - 0.3, 0.0, 1.0);
	return vec2(mix(alto, 0.78, some), incl * (1.0 - some));
}

void fragment() {
	// u: em volta do carretel; v: de uma lateral à outra
	vec2 uv = UV;
	float mexe = _ruido(uv * vec2(9.0, 40.0)) * 0.6;
	// duas famílias de voltas em diagonal (a ida e a volta da linha cruzada);
	// em cada losango aparece a de cima
	float fa = uv.y * FIOS + uv.x * FIOS * CRUZA + mexe;
	float fb = uv.y * FIOS - uv.x * FIOS * CRUZA + mexe * 0.8;
	float aa = max(fwidth(fa), fwidth(fb));
	float cel = floor(fa / CELULA) + floor(fb / CELULA);
	bool a_por_cima = mod(cel, 2.0) < 1.0;
	float f = a_por_cima ? fa : fb;
	vec2 fio = _fio(f, aa);
	// fio torcido: riscos finos atravessados ao longo dele
	float tor = uv.x * 420.0 + f * 2.7;
	float aa_t = fwidth(tor);
	float torcido = mix(0.5 + 0.5 * sin(tor * 6.2831853), 0.5, clamp(aa_t * 1.2 - 0.2, 0.0, 1.0));
	// partes mais cheias e mais fundas e a aspereza grossa
	float camada = _ruido(uv * vec2(6.0, 24.0));
	float aspero = _ruido(uv * vec2(300.0, 110.0));
	float aa_a = fwidth(uv.x * 300.0);
	aspero = mix(aspero, 0.5, clamp(aa_a - 0.3, 0.0, 1.0));
	// D-211: na mesma cor da linha que sai dela
	vec3 base = cor.rgb;
	float volta_i = floor(uv.y * VOLTAS);
	bool em_cima = volta_i < cobre * VOLTAS - 0.5;
	if (!em_cima) {
		base = cor_baixo.rgb;
	} else if (n_cores > 1) {
		float volta = floor(f);
		float pedaco = _h(vec2(floor(uv.x * 48.0 + volta * 0.61), volta));
		float k = floor(pedaco * float(n_cores));
		base = k < 0.5 ? cor.rgb : (k < 1.5 ? cor2.rgb : cor3.rgb);
	}
	// o vão entre um fio e outro escurece; a torção e a aspereza dão o grão
	// o losango: onde a outra volta passa por cima, a de baixo fica na sombra;
	// isso aparece mesmo de longe (é maior que o fio)
	float borda_a = abs(fract(fa / CELULA) - 0.5) * 2.0;
	float borda_b = abs(fract(fb / CELULA) - 0.5) * 2.0;
	float losango = smoothstep(0.75, 1.0, max(borda_a, borda_b));
	float sombra_cruz = (a_por_cima ? 1.0 : 0.86) * (1.0 - 0.18 * losango);
	vec3 c = base * (0.42 + 0.58 * fio.x) * (0.9 + 0.12 * torcido) * (0.88 + 0.2 * aspero) * (0.93 + 0.1 * camada) * sombra_cruz;
	// a beirada das voltas de cima faz um degrau (sombra na de baixo)
	if (!em_cima && cobre < 0.999 && volta_i < cobre * VOLTAS + 1.5) {
		c *= 0.6;
	}
	// penugem: fio de algodão/poliéster olhado de lado fica mais claro
	float lado = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	c = mix(c, base * 1.25 + vec3(0.04), pow(lado, 3.0) * 0.35);
	ALBEDO = c;
	// o relevo: a inclinação do fio (atravessado a ele) e um pouco da torção
	vec2 dir_fio = a_por_cima ? vec2(-CRUZA, 1.0) : vec2(CRUZA, 1.0);
	vec2 n2 = normalize(dir_fio) * fio.y * 0.5 + vec2(0.0, (torcido - 0.5) * 0.12) + (aspero - 0.5) * 0.14 + vec2(losango * (a_por_cima ? 0.25 : -0.25), 0.0);
	NORMAL_MAP = normalize(vec3(n2.y, n2.x, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	// fosca: quase sem brilho de plástico (o Lucas: "parece só o brilho")
	ROUGHNESS = 0.9 - 0.12 * fio.x * torcido;
	SPECULAR = 0.22;
	// a linha no céu é desenhada sem sombra: um pouco de luz própria para a
	// cor bater com ela (menos que antes, senão some o relevo)
	EMISSION = base * 0.22 * (0.6 + 0.4 * fio.x) * brilho;
}
