shader_type spatial;
// D-209: a linha enrolada na carretilha, na cor da sua linha.
// D-348/D-349: como a da foto do Lucas (carretel de linha de verdade):
// fosca, as voltas lado a lado com relevo e penugem clara de lado. O relevo
// vem pelo NORMAL_MAP (a luz acompanha). Sem textura (só conta): leve no Compatibility (iPhone). Os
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
const float FIOS = 30.0;        // voltas lado a lado de uma lateral à outra (grossas o bastante para não fazer moiré no celular)
const float CELULA = 6.0;

float _h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float _ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(_h(i), _h(i + vec2(1.0, 0.0)), f.x), mix(_h(i + vec2(0.0, 1.0)), _h(i + vec2(1.0, 1.0)), f.x), f.y);
}

// D-349: ruído que fecha a volta (sem emenda onde o carretel começa e
// termina: u vai de 0 a 1 em volta)
float _ruido_volta(float u, float y, float k) {
	return mix(_ruido(vec2(u * k, y)), _ruido(vec2((u - 1.0) * k, y)), u);
}

// o perfil de um fio redondo (1 no meio, 0 no vão) e a inclinação dele;
// some para a média quando o fio fica menor que um ponto da tela
vec2 _fio(float f, float aa) {
	float x = fract(f) - 0.5;
	float alto = sqrt(max(0.0, 1.0 - 4.0 * x * x));
	float incl = -4.0 * x / max(alto, 0.15);
	float some = clamp((aa - 0.3) / 0.4, 0.0, 1.0);
	return vec2(mix(alto, 0.78, some), incl * (1.0 - some));
}

void fragment() {
	// D-349: como na foto do Lucas (carretel de linha de verdade): as voltas
	// lado a lado bem juntinhas (não cruzadas), fosca, cada volta um fio
	// torcido com relevo, umas mais altas que outras e um ou outro fio
	// passando por cima atravessado.
	vec2 uv = UV;
	// u: em volta do carretel; v: de uma lateral à outra
	float onda = (_ruido_volta(uv.x, floor(uv.y * FIOS / CELULA) * 3.1, 7.0) - 0.5) * 0.5;
	float f = uv.y * FIOS + uv.x + onda;
	float aa = fwidth(f);
	vec2 fio = _fio(f, aa);
	// cada volta com o brilho dela, mudando devagar ao longo do fio (a
	// torção da linha pega a luz em uns trechos e não em outros)
	float torcido = _ruido_volta(uv.x, floor(f) * 1.7, 36.0);
	// voltas mais altas e mais fundas (a linha entra com força diferente)
	float camada = _ruido_volta(uv.x, uv.y * FIOS * 0.35, 5.0);
	float aspero = _ruido_volta(uv.x, floor(f) * 2.3 + 0.5, 70.0);
	float aa_a = fwidth(uv.x * 70.0);
	aspero = mix(aspero, 0.5, clamp(aa_a * 2.0 - 0.5, 0.0, 1.0));
	// um ou outro fio passando por cima, atravessado (a volta que pulou)
	float cruz = 0.0;
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float x = fract(uv.y * (1.0 + fk * 0.3) - uv.x * (2.0 + fk) + _h(vec2(fk, 3.0)));
		float dx = abs(x - 0.5);
		cruz = max(cruz, smoothstep(0.012 + fwidth(x), 0.0, dx) * step(0.55, _h(vec2(floor(uv.x * 3.0 + fk), fk))));
	}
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
	// o vão entre as voltas escurece; a torção e a aspereza dão o grão
	float relevo = 0.55 + 0.45 * fio.x;
	vec3 c = base * relevo * (0.88 + 0.18 * torcido) * (0.92 + 0.12 * aspero) * (0.86 + 0.2 * camada);
	c = mix(c, base * 1.12, cruz * 0.85);
	// a beirada das voltas de cima faz um degrau (sombra na de baixo)
	if (!em_cima && cobre < 0.999 && volta_i < cobre * VOLTAS + 1.5) {
		c *= 0.6;
	}
	// penugem: fio de algodão/poliéster olhado de lado fica mais claro
	float lado = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	c = mix(c, base * 1.2 + vec3(0.03), pow(lado, 3.0) * 0.3);
	ALBEDO = c;
	// o relevo: a inclinação do fio (atravessado a ele) e um pouco da torção
	vec2 n2 = vec2(0.0, fio.y * 0.42) + vec2((torcido - 0.5) * 0.1, 0.0) + (aspero - 0.5) * 0.12 + vec2(0.0, (camada - 0.5) * 0.15);
	NORMAL_MAP = normalize(vec3(n2.y, n2.x, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	// fosca: quase sem brilho de plástico
	ROUGHNESS = 0.88 - 0.1 * fio.x * torcido;
	SPECULAR = 0.25;
	// a linha no céu é desenhada sem sombra: um pouco de luz própria para a
	// cor bater com ela (menos que antes, senão some o relevo)
	EMISSION = base * 0.2 * (0.6 + 0.4 * fio.x) * brilho;
}
