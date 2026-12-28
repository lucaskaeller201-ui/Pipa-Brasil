// D-342: skins animadas (como as skins com efeito dos jogos de tiro): só nas
// pipas raras (Lendária, Ultimate, Ultra Lendária). Cada uma tem o seu: raio
// passando, fogo subindo da ponta, brilho holográfico, o desenho piscando nas
// partes claras, faíscas, e o desenho "respirando" (ondula de leve). Só
// desenho: a física e o voo são os mesmos.
// Bits de `efeitos`: 1 raio, 2 fogo, 4 holo, 8 pulso, 16 faíscas, 32 onda.
uniform int efeitos = 0;
uniform vec3 efeito_cor : source_color = vec3(0.6, 0.85, 1.0);
uniform float efeito_fase = 0.0;

float _ef_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 23758.5453);
}

float _ef_ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(_ef_hash(i), _ef_hash(i + vec2(1.0, 0.0)), f.x),
		mix(_ef_hash(i + vec2(0.0, 1.0)), _ef_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 _ef_arco(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

// o desenho ondula (antes de ler a estampa)
vec2 skin_onda(vec2 uv, float t) {
	if ((efeitos & 32) == 0) {
		return uv;
	}
	return uv + vec2(sin(uv.y * 14.0 + t * 2.2) * 0.006, sin(uv.x * 11.0 + t * 1.7) * 0.005);
}

// a luz própria dos efeitos (0 sem efeito)
vec3 skin_emissao(vec2 uv, vec3 base, float t) {
	vec3 e = vec3(0.0);
	if (efeitos == 0) {
		return e;
	}
	t += efeito_fase;
	if ((efeitos & 1) != 0) {
		// raio: de tempos em tempos um risco em zigue-zague atravessa o desenho
		float ciclo = floor(t / 2.4);
		float f = fract(t / 2.4) * 2.4;
		float env = exp(-f * 5.0) * (0.6 + 0.4 * step(0.4, _ef_hash(vec2(floor(t * 28.0), ciclo))));
		float x0 = 0.25 + 0.5 * _ef_hash(vec2(ciclo, 3.7));
		float x = x0 + (_ef_ruido(vec2(uv.y * 7.0, ciclo * 5.0)) - 0.5) * 0.22 + (_ef_ruido(vec2(uv.y * 26.0, ciclo)) - 0.5) * 0.06;
		float d = abs(uv.x - x);
		float risco = smoothstep(0.014, 0.0, d) * 3.0 + smoothstep(0.08, 0.0, d) * 0.6;
		e += efeito_cor * risco * env + base * 0.35 * env;
	}
	if ((efeitos & 2) != 0) {
		// fogo subindo da ponta de baixo
		float n = _ef_ruido(vec2(uv.x * 6.0, uv.y * 4.0 + t * 2.6)) * 0.6 + _ef_ruido(vec2(uv.x * 14.0, uv.y * 9.0 + t * 4.2)) * 0.4;
		float chama = smoothstep(0.42, 1.0, uv.y + (n - 0.5) * 0.7);
		vec3 cor = mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.85, 0.25), n);
		e += cor * chama * 2.3;
	}
	if ((efeitos & 4) != 0) {
		// brilho holográfico: faixa de arco-íris passando na diagonal
		float s = fract((uv.x + uv.y) * 0.5 - t * 0.22);
		float faixa = smoothstep(0.0, 0.07, s) * smoothstep(0.22, 0.07, s);
		e += _ef_arco(uv.x * 0.8 + uv.y * 0.4 + t * 0.08) * faixa * 1.4;
	}
	if ((efeitos & 8) != 0) {
		// as partes claras e fortes do desenho (olhos, chamas, contornos) piscam
		float lum = dot(base, vec3(0.3, 0.59, 0.11));
		float sat = max(base.r, max(base.g, base.b)) - min(base.r, min(base.g, base.b));
		float marca = smoothstep(0.55, 0.85, max(lum, sat));
		float pulso = pow(0.5 + 0.5 * sin(t * 3.1), 2.0);
		e += base * marca * pulso * 1.8;
	}
	if ((efeitos & 16) != 0) {
		// faíscas piscando espalhadas
		vec2 g = uv * 12.0;
		vec2 c = floor(g);
		float h = _ef_hash(c + 7.0);
		vec2 o = vec2(_ef_hash(c + 1.3), _ef_hash(c + 9.1)) * 0.6 + 0.2;
		float pisca = pow(max(sin(t * 2.3 + h * 6.2832), 0.0), 10.0);
		float estrela = smoothstep(0.11, 0.0, length(fract(g) - o)) * pisca * step(0.35, h);
		e += vec3(1.0, 0.95, 0.8) * estrela * 3.5;
	}
	return e;
}
