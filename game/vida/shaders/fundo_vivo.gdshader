shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// D-267: movimento no fundo, todo feito na placa de vídeo (nenhuma conta por
// quadro no processador): urubus rodando na térmica lá no alto, bandos
// cruzando o céu, gaivotas na beira da Praia. Cada pássaro é uma instância de
// uma malha de 4 triângulos (corpo e duas asas); INSTANCE_CUSTOM diz o que ele
// faz: x = raio (rodando) ou rumo (cruzando), y = velocidade, z = fase,
// w = modo (0 roda, 1 cruza) + bater de asa (fração: 0 plana, 0,9 bate muito).
// COLOR.r = quanto o ponto é ponta de asa (dobra com a batida).

uniform vec3 cor : source_color = vec3(0.1, 0.1, 0.11);
uniform float trecho = 900.0;   // m que o bando cruza antes de voltar do outro lado

varying float ponta;

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	float modo = floor(cd.w);
	float bate = fract(cd.w);
	float t = TIME * cd.y + cd.z;
	vec3 desl;
	vec3 frente;
	if (modo < 0.5) {
		// rodando na térmica: círculo que sobe e desce um pouco
		desl = vec3(cos(t) * cd.x, sin(t * 0.37 + cd.z) * 4.0, sin(t) * cd.x);
		frente = normalize(vec3(-sin(t), 0.0, cos(t))) * sign(cd.y);
	} else {
		// cruzando: em linha reta pelo rumo cd.x, volta do outro lado
		frente = vec3(cos(cd.x), 0.0, sin(cd.x));
		float s = mod(TIME * abs(cd.y) + cd.z * trecho, trecho) - trecho * 0.5;
		desl = frente * s + vec3(0.0, sin(TIME * 0.4 + cd.z * 6.0) * 1.5, 0.0);
	}
	// asas: planando quase paradas, batendo de vez em quando
	float fase = TIME * (4.0 + bate * 7.0) + cd.z * 9.0;
	float rajada = smoothstep(0.2, 0.8, sin(TIME * 0.5 + cd.z * 3.0)) * bate + bate * 0.3;
	float dobra = sin(fase) * 0.55 * rajada + 0.08;
	vec3 v = VERTEX;
	v.y += COLOR.r * dobra * abs(v.x);
	// inclina na curva (urubu de lado na térmica)
	float banco = modo < 0.5 ? 0.35 * sign(cd.y) : 0.0;
	v.y += v.x * banco;
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), frente));
	// a instância só tem o lugar e o tamanho: o caminho não cresce com o tamanho
	float esc = max(length(MODEL_MATRIX[0].xyz), 0.01);
	VERTEX = desl / esc + lado * v.x + vec3(0.0, v.y, 0.0) + frente * v.z;
	NORMAL = vec3(0.0, 1.0, 0.0);
	ponta = COLOR.r;
}

void fragment() {
	ALBEDO = cor * (0.85 + 0.15 * ponta);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = cor * 0.3;
}
