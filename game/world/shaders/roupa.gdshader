shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
// D-129: roupa no varal. Tecido leve: balança com o vento (mais embaixo do
// que perto do pregador), e cede quando o pipeiro passa por ela (empurrada
// para o lado e para trás, depois balança e volta devagar). Barato: só o
// vértice anda; nada de simulação de pano.

uniform vec3 jogador = vec3(9999.0);
uniform vec3 contato = vec3(9999.0);
uniform float desde_contato = 99.0;
uniform float vento = 1.0;

varying float dobra;

void vertex() {
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float solto = UV.y;   // 0 no pregador, 1 na barra
	float t = TIME;
	// vento: ondas que correm pelo varal, cada peça um pouco diferente
	float onda = sin(t * 2.1 + mundo.x * 1.7 + mundo.z * 0.9) * 0.5 + sin(t * 3.3 + mundo.x * 3.1) * 0.25;
	vec3 desl = vec3(0.0, 0.0, onda * 0.07 * vento * solto);
	desl.x += sin(t * 1.3 + mundo.z * 2.0) * 0.015 * solto;
	// empurrão do corpo: cede para longe de quem passa (mais embaixo)
	vec2 d = mundo.xz - jogador.xz;
	float dist = length(d);
	float alto_ok = step(jogador.y - 0.2, mundo.y) * step(mundo.y, jogador.y + 1.9);
	float perto = clamp(1.0 - dist / 0.65, 0.0, 1.0) * alto_ok;
	vec2 sai = dist > 0.001 ? d / dist : vec2(0.0, 1.0);
	desl.xz += sai * perto * perto * 0.55 * (0.3 + solto);
	desl.y += perto * 0.12 * solto;
	// depois do contato: balança e volta aos poucos
	float dc = length(mundo.xz - contato.xz);
	float vizinho = clamp(1.0 - dc / 1.2, 0.0, 1.0);
	desl.z += sin(desde_contato * 8.5 + mundo.x * 2.0) * exp(-desde_contato * 1.6) * 0.22 * solto * vizinho;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * desl;
	dobra = COLOR.a;
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.8 + 0.2 * dobra);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
