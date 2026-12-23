shader_type spatial;
// D-209: a linha enrolada na carretilha (como na foto do Lucas): muitos fios
// finos lado a lado, áspera, com pontinhos que brilham conforme a luz e o
// jeito que você olha. Na cor da sua linha.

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
const float VOLTAS = 140.0;

float _h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float _ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(_h(i), _h(i + vec2(1.0, 0.0)), f.x), mix(_h(i + vec2(0.0, 1.0)), _h(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// u: em volta do carretel; v: de uma lateral à outra
	vec2 uv = UV;
	// as voltas da linha: listras finas ao longo de v, um pouco tortas
	// D-309: 140 voltas de uma lateral à outra (cada uma da grossura da linha)
	float f = uv.y * VOLTAS + uv.x * 1.0 + _ruido(uv * vec2(10.0, 60.0)) * 0.35;
	float fio = 0.5 + 0.5 * sin(f * 6.2831853);
	float camada = _ruido(uv * vec2(6.0, 24.0));   // partes mais cheias e mais fundas
	float aspero = _ruido(uv * vec2(1200.0, 420.0));
	// D-211: na mesma cor da linha que sai dela (antes saía bem mais escura)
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
	// cada volta redondinha: escura no vão entre uma e outra
	float redondo = 1.0 - pow(abs(fract(f) - 0.5) * 2.0, 3.0);
	vec3 c = base * (0.55 + 0.45 * redondo) * (0.94 + 0.12 * aspero) * (0.95 + 0.08 * camada);
	// a beirada das voltas de cima faz um degrau (sombra na de baixo)
	if (!em_cima && cobre < 0.999 && volta_i < cobre * VOLTAS + 1.5) {
		c *= 0.6;
	}
	ALBEDO = c;
	ROUGHNESS = 0.82 - 0.22 * fio;
	SPECULAR = 0.45;
	// pontinhos brilhantes espalhados na linha
	vec2 grade = uv * vec2(320.0, 110.0);
	vec2 cel = floor(grade);
	float r = _h(cel);
	vec2 dentro = fract(grade) - 0.5;
	float ponto = smoothstep(0.32, 0.0, length(dentro));
	float pisca = step(0.962, r) * clamp(0.35 + 0.65 * sin(r * 91.0 + dot(VIEW, vec3(13.0, 7.0, 5.0)) * 9.0 + TIME * 1.5), 0.0, 1.0);
	// a linha no céu é desenhada sem sombra: aqui um pouco de luz própria
	// para a cor bater com ela
	EMISSION = base * 0.4 + vec3(1.0, 1.0, 0.97) * ponto * pisca * 2.0 * brilho;
}
