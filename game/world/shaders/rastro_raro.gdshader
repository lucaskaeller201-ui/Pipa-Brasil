shader_type spatial;
// D-352: o RASTRO das pipas raras (no lugar do brilho, pedido do Lucas):
//   tipo 0 (Lendária)      FOGO: labaredas que correm para trás, miolo amarelo
//   tipo 1 (Ultimate)      FAÍSCAS: fio de brasa vermelho-dourado cheio de cintilas
//   tipo 2 (Ultra Lendária) RAIO: um raio elétrico que estala e muda de forma
// A fita vem da CPU (poucos triângulos, virada para a câmera): UV.x ao longo
// (0 = na pipa, 1 = a ponta do rastro), UV.y de um lado ao outro; COLOR.a
// afina a ponta. Mistura a cor (D-333: somar no céu azul virava branco).
// Compatibility (iPhone): só ruído de valor em 3 oitavas, sem textura.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int tipo = 0;
uniform vec3 cor : source_color = vec3(1.0, 0.6, 0.2);
uniform float semente = 0.0;

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rv(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), u.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm3(vec2 p) {
	return rv(p) * 0.55 + rv(p * 2.1 + 3.7) * 0.3 + rv(p * 4.3 + 9.1) * 0.15;
}

void fragment() {
	float x = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float t = TIME + semente * 17.0;
	float some = COLOR.a;
	vec3 c = vec3(0.0);
	float a = 0.0;
	if (tipo == 0) {
		// FOGO: a chama sobe/corre para trás e lambe as bordas
		vec2 p = vec2(x * 5.0 - t * 3.2, y * 1.6 + semente);
		float n = fbm3(p * vec2(1.0, 1.4));
		float corpo = (1.0 - abs(y)) * (1.0 - x * 0.85);
		float f = clamp(corpo * 1.35 + (n - 0.5) * 1.1 - x * 0.35, 0.0, 1.0);
		f = smoothstep(0.12, 0.95, f);
		c = mix(vec3(0.7, 0.07, 0.02), vec3(1.0, 0.45, 0.06), smoothstep(0.1, 0.5, f));
		c = mix(c, vec3(1.0, 0.86, 0.35), smoothstep(0.5, 0.85, f));
		c = mix(c, vec3(1.0, 0.98, 0.85), smoothstep(0.85, 1.0, f));
		a = smoothstep(0.02, 0.35, f) * 0.95;
	} else if (tipo == 1) {
		// FAÍSCAS: fio de brasa que pulsa e cintilas que piscam e ficam para trás
		float fio = exp(-y * y * 18.0) * (1.0 - x * 0.7);
		float pulsa = 0.75 + 0.25 * sin(x * 22.0 - t * 14.0);
		vec2 cel = vec2(floor(x * 26.0 - t * 2.0), floor((y + 1.0) * 4.0));
		float hh = h1(cel + semente);
		vec2 dentro = fract(vec2(x * 26.0 - t * 2.0, (y + 1.0) * 4.0)) - 0.5;
		float cint = step(0.62, hh) * smoothstep(0.28, 0.0, length(dentro)) * (0.6 + 0.4 * sin(t * 30.0 + hh * 40.0));
		cint *= (1.0 - x * 0.5);
		float f = clamp(fio * pulsa + cint, 0.0, 1.0);
		c = mix(cor, vec3(1.0, 0.85, 0.45), smoothstep(0.35, 0.85, f));
		c = mix(c, vec3(1.0, 1.0, 0.92), smoothstep(0.85, 1.0, f));
		a = clamp(f * 1.3 + exp(-y * y * 3.0) * 0.22 * (1.0 - x), 0.0, 1.0);
	} else {
		// RAIO: o desenho muda ~16 vezes por segundo (estalando)
		float passo = floor(t * 16.0);
		float desvio = (fbm3(vec2(x * 7.0, passo * 1.37 + semente)) - 0.5) * 1.5;
		float d1 = abs(y - desvio * (0.3 + 0.7 * x));
		float desvio2 = (fbm3(vec2(x * 11.0 + 5.0, passo * 2.11)) - 0.5) * 1.8;
		float d2 = abs(y - desvio2 * x);
		float miolo = exp(-d1 * d1 * 260.0) + 0.6 * exp(-d2 * d2 * 420.0) * step(0.35, x);
		float halo = exp(-d1 * d1 * 14.0) * 0.55;
		float pisca = 0.7 + 0.3 * step(0.4, h1(vec2(passo, semente)));
		float f = clamp((miolo + halo) * pisca * (1.0 - x * 0.6), 0.0, 1.5);
		c = mix(cor * 0.9 + vec3(0.1, 0.05, 0.3), vec3(0.92, 0.98, 1.0), smoothstep(0.4, 1.0, f));
		a = clamp(f, 0.0, 1.0);
	}
	ALBEDO = c;
	// a boca do rastro (atrás da pipa) sem a beirada reta
	a *= smoothstep(0.0, 0.07, x);
	ALPHA = clamp(a * some, 0.0, 1.0);
}
