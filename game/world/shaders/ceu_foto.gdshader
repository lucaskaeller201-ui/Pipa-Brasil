shader_type sky;
// Céu de foto (HDRI CC0 do Poly Haven, D-075). A foto gira para o sol dela
// ficar exatamente onde está a luz do sol do jogo (a luz e as sombras batem
// com o céu). Abaixo do horizonte, um degradê para a cor da névoa.

// D-233: foto 8 bits (sRGB), só a metade de cima (do horizonte ao zênite)
uniform sampler2D foto : source_color, filter_linear, repeat_enable;
uniform float foto_sol_u = 0.5;      // onde (0..1, da esquerda) está o sol na foto
uniform float energia = 1.0;
uniform vec3 cor_baixo : source_color = vec3(0.5, 0.55, 0.6);
// D-131: no pôr do sol, faixa rosada/arroxeada perto do horizonte (longe do
// sol) e laranja do lado do sol, como no fim de tarde de verdade
uniform vec4 crepusculo = vec4(0.95, 0.55, 0.78, 0.0);

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 L = normalize(LIGHT0_DIRECTION);
	float az_sol = atan(L.x, -L.z);
	float az = atan(d.x, -d.z);
	float u = fract((az - az_sol) / (2.0 * PI) + foto_sol_u);
	float el = asin(clamp(d.y, -1.0, 1.0));
	float v = 1.0 - 2.0 * el / PI;
	// textureLod: sem mipmap, a emenda da volta (u 1 → 0) não faz uma faixa borrada
	vec3 c = textureLod(foto, vec2(u, clamp(v, 0.0, 1.0)), 0.0).rgb * energia;
	// D-122: o sol da foto vale milhares (HDR); multiplicado, estourava o céu
	// em volta e a luz do céu nas superfícies (meio-dia "lavado"). Os
	// brilhos fortes são comprimidos devagar (o disco do sol continua o mais
	// claro, mas as nuvens perto dele não viram branco chapado).
	float m = max(c.r, max(c.g, c.b));
	if (m > 1.6) {
		c *= (1.6 + log(m / 1.6) * 0.5) / m;
	}
	// abaixo do horizonte: a foto "inventa" um chão espelhado; usamos a cor
	// do horizonte esmaecendo para a cor da névoa (o chão do jogo cobre)
	if (crepusculo.a > 0.0 && d.y > -0.02) {
		float faixa = smoothstep(0.55, 0.0, d.y);   // D-226: faixa mais alta
		float lado_sol = clamp(dot(normalize(vec2(d.x, d.z)), normalize(vec2(L.x, L.z))) * 0.5 + 0.5, 0.0, 1.0);
		vec3 tinta = mix(crepusculo.rgb, vec3(1.0, 0.62, 0.32), lado_sol * lado_sol);
		float lum = dot(c, vec3(0.3, 0.5, 0.2));
		c = mix(c, tinta * max(lum, 0.3) * 1.35, faixa * crepusculo.a);
		// D-226: o alto do céu puxa para o roxo/anil, como na foto de fim de tarde
		float alto = smoothstep(0.15, 0.85, d.y);
		c *= mix(vec3(1.0), vec3(0.78, 0.66, 0.95), alto * crepusculo.a);
	}
	if (d.y < 0.0) {
		c = mix(c, cor_baixo, smoothstep(0.0, -0.08, d.y));
	}
	COLOR = c;
}
