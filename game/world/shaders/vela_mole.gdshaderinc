// D-303: a seda e o plástico moles no vento (só desenho: o voo não muda).
// A vela embarriga entre as varetas com a pressão do vento que bate na pipa
// (bojo), e treme em ondas que correm para a borda de baixo (tremor). Com o
// vento afrouxando a vela murcha (menos bojo) e fica mole (treme mais, mais
// devagar); com rajada ela enche e estala. Os números vêm do vento real em
// cada pipa (KiteView.atualizar): aqui só a forma.
// UV2.x: posição de lado a lado (-1 borda esquerda, 0 vareta do meio, 1 borda
// direita); UV2.y: de cima (0) para baixo (1). Sem UV2 (0,0) nada mexe.
uniform float vela_bojo = 0.0;     // m: o quanto a vela embarriga no meio do painel
uniform float tremor = 0.0;        // m: amplitude das ondas
uniform float tremor_freq = 9.0;   // rad/s
uniform float fase = 0.0;
uniform float ponta_y = -0.4;      // y local da ponta de baixo

float vela_preso(float y) {
	// junto das varetas atravessadas a vela está presa
	float d = min(abs(y - vareta_sup_y), abs(y - vareta_inf_y));
	return smoothstep(0.0, 0.09, d);
}

float vela_desloc(vec2 uv2, float y, float t) {
	float u = abs(uv2.x);
	if (u <= 0.0001 && uv2.y <= 0.0001) {
		return 0.0;
	}
	float painel = sin(3.14159 * clamp(u, 0.0, 1.0));     // 0 na vareta do meio e na borda
	float solto = smoothstep(vareta_inf_y, ponta_y, y);    // a rabeta (embaixo) é mais solta
	float b = vela_bojo * painel * vela_preso(y) * (1.0 - 0.35 * solto);
	// ondas: correm de cima para baixo e de dentro para fora; mais fortes na
	// borda e embaixo; duas ondas para não ficar certinho
	float onda = sin(y * 38.0 - t * tremor_freq + u * 5.0 + fase)
		+ 0.55 * sin(y * 61.0 - t * tremor_freq * 1.37 - u * 7.0 + fase * 2.1);
	float amp = tremor * (0.25 + 0.75 * max(solto, u * u)) * (0.35 + 0.65 * sqrt(painel)) * vela_preso(y);
	// D-338: a borda do papel "zune": perto da beirada solta, uma vibração
	// curtinha e rápida (como seda esticada no vento forte), só com vento
	float beira = smoothstep(0.78, 1.0, u);
	float zune = tremor * beira * 0.35 * sin(t * tremor_freq * 3.1 + y * 90.0 + fase * 3.0);
	return -(b + amp * onda * 0.6 + zune);   // -z: para trás (o vento empurra)
}
