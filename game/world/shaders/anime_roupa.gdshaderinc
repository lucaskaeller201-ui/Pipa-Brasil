// D-286: as roupas dos personagens anime são pintadas pela parte do corpo
// (UV2.x: 0 tronco, 1 braço, 2 antebraço, 3 mão, 4 coxa, 5 canela, 6 pé,
// 7 pescoço) e por onde o ponto fica nela (UV2.y: 0..1 do começo ao fim da
// parte; no tronco, a altura; no braço e na perna vai de 0 a 2: 1 é o
// cotovelo/joelho). UV.x é a volta (0 na frente do tronco; nos
// braços e pernas, 0 do lado de fora). No pé, UV = (lado -1..1, altura 0..1).
uniform vec3 pele : source_color = vec3(0.76, 0.54, 0.4);
uniform vec3 camisa : source_color = vec3(0.95, 0.95, 0.93);
uniform vec3 camisa2 : source_color = vec3(0.05, 0.05, 0.06);
uniform vec3 camisa3 : source_color = vec3(0.05, 0.05, 0.06);
uniform int estilo = 0;          // 0 lisa, 1 listras em pé, 2 deitadas, 3 faixa no peito, 4 faixa diagonal
uniform float listras = 8.0;
uniform float n_cores = 2.0;
uniform vec3 bermuda : source_color = vec3(0.06, 0.06, 0.07);
uniform vec3 calcado : source_color = vec3(0.06, 0.06, 0.07);
uniform vec3 sola : source_color = vec3(0.92, 0.92, 0.9);
uniform float manga = 0.42;      // braço: 0 ombro, 1 cotovelo, 2 punho
uniform float perna = 0.62;      // perna: 0 quadril, 1 joelho, 2 tornozelo
uniform float cintura = 0.1;     // altura do cós no tronco (0 quadril, 1 pescoço)
uniform float chinelo = 1.0;     // 1: chinelo de dedo; 0: tênis
uniform float faixas = 0.0;      // agasalho: faixa clara no lado de fora das mangas e da calça
uniform float ziper = 0.0;
uniform float regata = 0.0;      // 1: sem manga, cava funda
// D-287: o sobretudo (por fora, o enfeite na barra e o forro), cinto, luva,
// bota (a partir de onde da perna) e a gola alta da camisa de baixo
uniform vec3 casaco : source_color = vec3(0.07, 0.07, 0.09);
uniform vec3 detalhe : source_color = vec3(0.85, 0.1, 0.14);
uniform vec3 forro : source_color = vec3(0.62, 0.05, 0.1);
uniform vec3 cinto : source_color = vec3(0.12, 0.08, 0.06);
uniform vec4 luva : source_color = vec4(0.0);
uniform float bota = 9.0;
uniform float gola_alta = 0.0;
// D-288: o samurai (quimono com estampa, faixa, hakama, faixas no braço, meia)
uniform vec3 quimono : source_color = vec3(0.42, 0.52, 0.62);
uniform vec3 estampa : source_color = vec3(0.85, 0.16, 0.2);
uniform int padrao = 1;
uniform vec3 obi : source_color = vec3(0.8, 0.12, 0.16);
uniform vec3 hakama : source_color = vec3(0.14, 0.11, 0.22);
uniform vec3 enfaixe : source_color = vec3(0.45, 0.25, 0.5);
uniform vec4 meia : source_color = vec4(0.0);
uniform float peito_nu = 0.0;
uniform float faixa_braco = 0.0;
uniform float musculos = 0.0;   // D-289: traços de músculo (peitoral, gomos, clavícula)
// D-293: as roupas novas (1 moletom, 2 jaqueta, 3 colegial, 4 ninja)
uniform int modelo_roupa = 0;
uniform vec3 cor_a : source_color = vec3(0.12, 0.12, 0.16);   // corpo da roupa
uniform vec3 cor_b : source_color = vec3(0.12, 0.12, 0.16);   // mangas
uniform vec3 cor_c : source_color = vec3(0.1, 0.1, 0.12);     // calça
uniform vec3 cor_d : source_color = vec3(0.9, 0.9, 0.9);      // punhos, golas, barras
uniform vec3 cor_e : source_color = vec3(1.0, 0.5, 0.1);      // estampa, botões, cordões
uniform float barra_s = -0.06;                                 // altura da barra de baixo
uniform float brilho_enfeite = 0.0;   // D-294: o enfeite do sobretudo brilha (pulsando)



float _hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// a estampa do quimono: x = volta (0..1), y = altura (0..1)
vec3 _estampa_quimono(vec2 q) {
	float n = 0.0;
	if (padrao == 1) {
		// ziguezague (setas)
		float k = q.y * 7.0 + abs(fract(q.x * 12.0) - 0.5) * 1.4;
		n = step(fract(k), 0.32);
	} else if (padrao == 2) {
		// losangos (pipas)
		vec2 g = vec2(q.x * 12.0, q.y * 8.0);
		vec2 f = abs(fract(g) - 0.5);
		n = step(f.x + f.y * 1.3, 0.28);
	} else if (padrao == 3) {
		// ondas
		float k = q.y * 9.0 + 0.18 * sin(q.x * 6.2831853 * 10.0);
		n = step(fract(k), 0.22);
	} else if (padrao == 4) {
		n = step(fract(q.x * 14.0), 0.22);
	} else if (padrao == 5) {
		// pinceladas: manchas soltas
		vec2 g = vec2(q.x * 10.0, q.y * 7.0);
		vec2 c = floor(g);
		vec2 f = fract(g) - 0.5;
		float r = _hash2(c);
		vec2 off = vec2(_hash2(c + 3.1), _hash2(c + 7.7)) - 0.5;
		float raio = 0.12 + 0.22 * r;
		vec2 d = (f - off * 0.4) / vec2(1.0, 0.6 + 0.6 * _hash2(c + 1.3));
		n = step(length(d), raio) * step(0.35, r);
	}
	return mix(quimono, estampa, n);
}

float _linha(float d, float w) {
	float f = fwidth(d) + 1e-5;
	return 1.0 - smoothstep(w - f, w + f, abs(d));
}

// D-289: o desenho dos músculos no peito nu (x: -1..1 de um lado ao outro na
// frente; t: altura no tronco). Devolve [quanto é traço, quanto é sombra].
vec2 _musculos(float x, float t, float frente) {
	if (frente < 0.25) {
		return vec2(0.0);
	}
	float ax = abs(x);
	float traco = 0.0;
	float sombra = 0.0;
	// borda de baixo do peitoral (curva) e a sombra embaixo dela
	float yp = 0.6 + 0.09 * smoothstep(0.05, 0.5, ax) - 0.04 * smoothstep(0.5, 0.75, ax);
	if (ax < 0.72) {
		traco = max(traco, _linha(t - yp, 0.006) * smoothstep(0.03, 0.1, ax));
		sombra = max(sombra, step(t, yp) * step(yp - 0.05, t) * smoothstep(0.04, 0.12, ax));
	}
	// sulco no meio do peito e do abdômen
	if (t > 0.17 && t < 0.78) {
		traco = max(traco, _linha(ax, 0.006) * smoothstep(0.17, 0.25, t));
	}
	// gomos do abdômen
	if (ax < 0.24 && ax > 0.02) {
		for (int k = 0; k < 3; k++) {
			float yk = 0.47 - float(k) * 0.085 + 0.03 * ax;
			traco = max(traco, _linha(t - yk, 0.005) * (1.0 - smoothstep(0.17, 0.24, ax)));
		}
		sombra = max(sombra, 0.35 * smoothstep(0.15, 0.24, ax) * step(0.2, t) * step(t, 0.52));
	}
	// linha do oblíquo (o "V" para a cintura)
	float yv = 0.12 + (ax - 0.12) * 0.9;
	if (ax > 0.14 && ax < 0.42 && t < 0.42) {
		traco = max(traco, _linha(t - yv, 0.006));
	}
	// clavículas
	if (ax > 0.07 && ax < 0.5) {
		traco = max(traco, _linha(t - (0.935 - 0.06 * ax), 0.005) * 0.8);
	}
	return vec2(traco, sombra) * smoothstep(0.25, 0.5, frente);
}

vec3 _estampa(vec2 uv, float t, bool no_tronco) {
	float u = uv.x;
	if (estilo == 1) {
		float k = floor(fract(u) * listras * 2.0);
		if (n_cores > 2.5) {
			float m = mod(k, 3.0);
			return m < 0.5 ? camisa : (m < 1.5 ? camisa2 : camisa3);
		}
		return mod(k, 2.0) < 0.5 ? camisa : camisa2;
	} else if (estilo == 2) {
		float k = floor(t * listras);
		return mod(k, 2.0) < 0.5 ? camisa : camisa2;
	} else if (estilo == 3 && no_tronco) {
		float frente = abs(fract(u + 0.5) - 0.5);
		if (t > 0.6 && t < 0.72) {
			return (camisa3 != camisa2 && t > 0.66) ? camisa3 : camisa2;
		}
		return camisa;
	} else if (estilo == 4 && no_tronco) {
		// faixa do ombro esquerdo até o quadril direito, na frente e nas costas
		float lado = sin(u * 6.2831853);
		float d = (t - 0.55) - lado * 0.35;
		return abs(d) < 0.07 ? camisa2 : camisa;
	}
	return camisa;
}



// D-294: o emblema do sobretudo nas costas (um círculo com a pipa e duas asas)
// e as três listras das dragonas no ombro. uv.y >= 1: a volta (uv.y - 1).
float _emblema(int parte, vec2 uv, float t) {
	if (uv.y < 1.0) {
		return 0.0;
	}
	float volta = uv.y - 1.0;
	if (parte == 20) {
		vec2 q = vec2((volta - 0.5) * 6.2831853 * 12.0, (t - 0.66) * 62.0) / 8.0;
		float anel = 1.0 - smoothstep(0.08, 0.12, abs(length(q) - 1.0));
		float pipa = step(abs(q.x) * 1.25 + abs(q.y + 0.05), 0.62);
		float vara = (_linha(q.x, 0.035) + _linha(q.y + 0.18, 0.035)) * pipa;
		// asas: dois arcos para os lados
		vec2 qa = vec2(abs(q.x) - 1.35, q.y - 0.1);
		float asa = (1.0 - smoothstep(0.06, 0.1, abs(length(qa / vec2(1.0, 0.55)) - 0.45))) * step(0.0, qa.y + 0.05) * step(1.0, abs(q.x));
		return clamp(max(max(anel, asa), pipa - vara), 0.0, 1.0);
	}
	if (parte == 22 && t < 0.22) {
		float fora = abs(fract(volta + 0.5) - 0.5);   // 0 do lado de fora
		if (fora < 0.16) {
			float k = fract(t * 22.0);
			return step(0.55, k) * smoothstep(0.16, 0.12, fora);
		}
	}
	return 0.0;
}

// D-294: onde o enfeite brilha (a faixa, o fio, o emblema e as dragonas)
float brilho_roupa(vec2 uv, vec2 uv2) {
	int parte = int(uv2.x + 0.5);
	if (brilho_enfeite <= 0.0 || (parte != 20 && parte != 22)) {
		return 0.0;
	}
	float d = uv.x;
	float faixa = 1.0 - smoothstep(2.0, 2.2, d);
	float fio = _linha(d - 3.4, 0.28);
	return max(max(faixa, fio), _emblema(parte, uv, uv2.y));
}

// D-293: as roupas novas
float _dobra(float a, float lado) {
	// dobras de pano (traços curtos) na dobra do cotovelo/joelho, na frente
	float d = 0.0;
	if (abs(a - 1.0) < 0.12 && lado > 0.2) {
		d = max(d, _linha(fract((a - 1.0) * 14.0 + lado * 0.6) - 0.5, 0.05) * smoothstep(0.12, 0.04, abs(a - 1.0)));
	}
	return d;
}

vec3 cor_roupa_nova(int parte, vec2 uv, float t) {
	if (parte == 34) {
		return cor_e;
	}
	if (parte == 33) {
		vec3 g = cor_d;
		if (modelo_roupa == 1 || modelo_roupa == 4) { g = cor_a; }
		if (modelo_roupa == 3) { g = cor_a; }
		// barra da gola (jaqueta: listras)
		if (modelo_roupa == 2) {
			g = mix(g, cor_a, _linha(fract(uv.y * 0.5) - 0.5, 0.12));
		}
		return g;
	}
	if (parte == 30) {
		float th = uv.x * 6.2831853;
		float x = sin(th);
		float frente = cos(th);
		vec3 c = cor_a;
		float costura = 0.0;
		// a barra de baixo (ribana)
		if (t < barra_s + 0.06 && modelo_roupa != 3 && modelo_roupa != 4) {
			c = modelo_roupa == 2 ? cor_d : cor_a * 0.85;
			c = mix(c, c * 0.75, _linha(fract(uv.x * 90.0) - 0.5, 0.12));
			if (modelo_roupa == 2) {
				c = mix(c, cor_b, _linha(t - barra_s - 0.03, 0.006));
			}
			costura = _linha(t - barra_s - 0.06, 0.004);
		}
		if (modelo_roupa == 1 && frente > 0.2) {
			// bolso canguru e a estampa da pipa no peito
			float y0 = barra_s + 0.09;
			float y1 = barra_s + 0.3;
			float larg = 0.36 - (t - y0) * 0.5;
			if (t > y0 && t < y1 && abs(x) < larg) {
				c = c * 0.93;
			}
			costura = max(costura, _linha(t - y1, 0.004) * step(abs(x), 0.36 - (y1 - y0) * 0.5));
			costura = max(costura, _linha(abs(x) - larg, 0.012) * step(y0, t) * step(t, y1));
			vec2 q = vec2(x / 0.16, (t - 0.68) / 0.085);
			float pipa = step(abs(q.x) + abs(q.y), 1.0);
			c = mix(c, cor_e, pipa);
			c = mix(c, c * 0.5, _linha(abs(q.x) + abs(q.y) - 1.0, 0.06) + pipa * (_linha(q.x, 0.05) + _linha(q.y + 0.2, 0.05)));
			float rabo = step(abs(x - sin((t - 0.6) * 60.0) * 0.02), 0.012) * step(0.5, t) * step(t, 0.6);
			c = mix(c, cor_e, rabo);
		}
		if (modelo_roupa == 2) {
			// a camiseta por baixo na abertura, botões de pressão e o "P" no peito
			if (uv.y < 2.2) {
				// a carcela com os botões de pressão
				c = cor_d;
				float bp = length(vec2((uv.y - 1.1) / 0.55, (fract(t * 9.0) - 0.5) / 0.18));
				c = mix(c, cor_b * 0.8, 1.0 - smoothstep(0.85, 1.0, bp));
			}
			costura = max(costura, _linha(uv.y - 2.2, 0.12));
			vec2 q = vec2((x + 0.5) / 0.15, (t - 0.72) / 0.07);
			float r = length(q);
			if (frente > 0.2 && r < 1.0) {
				c = cor_d;
				// o escudo: uma pipa no meio do círculo
				vec2 l = q * 1.6;
				float pipa2 = step(abs(l.x) * 1.3 + abs(l.y), 0.95);
				c = mix(c, cor_e, pipa2);
				c = mix(c, cor_d, (_linha(l.x, 0.06) + _linha(l.y + 0.15, 0.06)) * pipa2);
				costura = max(costura, _linha(r - 1.0, 0.06));
			}
		}
		if (modelo_roupa == 3 && frente > 0.2) {
			// a costura do meio e os botões dourados
			costura = max(costura, _linha(x, 0.004));
			for (int k = 0; k < 5; k++) {
				float yk = 0.88 - float(k) * 0.17;
				float b = length(vec2(x / 0.05, (t - yk) / 0.03));
				c = mix(c, vec3(0.95, 0.78, 0.3), 1.0 - smoothstep(0.8, 1.0, b));
				c = mix(c, vec3(0.6, 0.45, 0.1), _linha(b - 0.9, 0.12));
			}
			// bolsos com tampa nos dois lados
			if (abs(abs(x) - 0.5) < 0.17 && abs(t - 0.05) < 0.012) { costura = 1.0; }
		}
		if (modelo_roupa == 4) {
			// gola cruzada (pano por cima, da esquerda para a direita) e a faixa
			float diag = (t - 0.95) + (x + 0.05) * 1.45;
			if (frente > 0.0 && abs(diag) < 0.045 && t > 0.3) {
				c = cor_d;
			}
			costura = max(costura, _linha(abs(diag) - 0.045, 0.004) * step(0.0, frente) * step(0.3, t));
			if (t > 0.03 && t < 0.13) {
				c = cor_e;
				costura = max(costura, _linha(t - 0.13, 0.004) + _linha(t - 0.03, 0.004));
			}
		}
		// dobras do pano dos lados da cintura
		float lado2 = abs(x);
		if (lado2 > 0.7 && t > barra_s + 0.06 && t < 0.4) {
			costura = max(costura, 0.5 * _linha(fract(t * 9.0 + lado2) - 0.5, 0.03) * smoothstep(0.7, 0.9, lado2));
		}
		return mix(c, c * 0.35, clamp(costura, 0.0, 1.0));
	}
	if (parte == 31) {
		vec3 c = cor_b;
		float fim = uv.y;   // cm até o punho
		float lado = cos(uv.x * 6.2831853 + 3.1416);
		float costura = _dobra(t, lado);
		if (fim < 5.0 && modelo_roupa != 3) {
			c = modelo_roupa == 2 ? cor_d : cor_b * 0.85;
			c = mix(c, c * 0.75, _linha(fract(uv.x * 30.0) - 0.5, 0.12));
			if (modelo_roupa == 2) {
				c = mix(c, cor_a, _linha(fim - 2.5, 0.35));
			}
			costura = max(costura, _linha(fim - 5.0, 0.12));
		}
		if (modelo_roupa == 3 && fim < 8.0) {
			costura = max(costura, _linha(fim - 7.0, 0.1));
			float b = length(vec2((fract(uv.x) - 0.5) / 0.06, (fim - 3.5) / 0.9));
			c = mix(c, vec3(0.95, 0.78, 0.3), 1.0 - smoothstep(0.8, 1.0, b));
		}
		// costura do ombro
		costura = max(costura, 0.5 * _linha(t - 0.08, 0.004));
		return mix(c, c * 0.35, clamp(costura, 0.0, 1.0));
	}
	if (parte == 32) {
		vec3 c = cor_c;
		float fim = uv.y;
		float lado = cos(uv.x * 6.2831853 + 3.1416);   // 1 na frente
		float costura = _dobra(t, lado);
		// po: 0 no lado de fora da perna (a volta começa lá)
		float po = abs(fract(uv.x + 0.5) - 0.5);
		costura = max(costura, 0.6 * _linha(po, 0.006));
		if (modelo_roupa == 1 && fim < 5.0) {
			c = cor_c * 0.85;
			c = mix(c, c * 0.75, _linha(fract(uv.x * 30.0) - 0.5, 0.12));
			costura = max(costura, _linha(fim - 5.0, 0.12));
		}
		if (modelo_roupa == 1) {
			// listra do lado
			c = mix(c, cor_e, (1.0 - smoothstep(0.03, 0.04, po)) * step(5.0, fim));
		}
		if (modelo_roupa == 2) {
			// bolso cargo do lado da coxa, com tampa
			if (po < 0.11 && t > 0.35 && t < 0.72) {
				c = c * 0.92;
				costura = max(costura, _linha(po - 0.11, 0.008) + _linha(t - 0.72, 0.006) + _linha(t - 0.62, 0.006) * step(po, 0.11));
			}
		}
		if (modelo_roupa == 4 && t > 1.12) {
			// a canela enfaixada
			c = mix(cor_d, cor_d * 0.7, _linha(fract(t * 10.0 + uv.x) - 0.5, 0.07));
			costura = max(costura, _linha(t - 1.12, 0.01));
		}
		return mix(c, c * 0.35, clamp(costura, 0.0, 1.0));
	}
	return cor_a;
}

// cor da roupa/pele no ponto. borda: 1 perto da costura (fica escura)
vec3 cor_roupa(vec2 uv, vec2 uv2) {
	int parte = int(uv2.x + 0.5);
	float t = uv2.y;
	vec3 c = pele;
	float costura = 0.0;
	if (parte == 20 || parte == 22) {
		// sobretudo: a faixa de enfeite na barra e uma linha fina por dentro dela
		float d = uv.x;
		c = casaco;
		float faixa = 1.0 - smoothstep(2.0, 2.0 + fwidth(d) + 0.05, d);
		float fio = _linha(d - 3.4, 0.28);
		c = mix(c, detalhe, max(faixa, fio));
		costura = _linha(d - 2.0, 0.12) * 0.6;
		// D-294: o emblema nas costas e as dragonas nos ombros
		float em = _emblema(parte, uv, t);
		c = mix(c, detalhe, em);
		return mix(c, c * 0.35, clamp(costura, 0.0, 1.0));
	}
	if (parte == 21) {
		return forro * 0.85;
	}
	if (parte == 23 || parte == 28) {
		vec3 q = _estampa_quimono(parte == 23 ? vec2(uv.x, t * 0.9) : vec2(uv.x * 0.6, t * 0.5 + 0.3));
		if (parte == 23) {
			// a gola larga em volta da abertura do peito
			float g = 1.0 - smoothstep(4.0, 4.0 + fwidth(uv.y) + 0.05, uv.y);
			q = mix(q, detalhe, g);
			q = mix(q, q * 0.35, _linha(uv.y - 4.0, 0.15));
		} else {
			q = mix(q, q * 0.35, _linha(uv.y, 0.4));
		}
		return q;
	}
	if (parte >= 30 && parte <= 34) {
		return cor_roupa_nova(parte, uv, t);
	}
	if (parte == 29) {
		return obi * 0.75;
	}
	if (parte == 25) {
		// a faixa: duas linhas de costura
		vec3 o = obi;
		o = mix(o, o * 0.6, _linha(fract(uv.y * 2.0) - 0.5, 0.04));
		return o;
	}
	if (parte == 26) {
		// hakama: pregas (linhas escuras em pé) e a barra
		vec3 h = hakama;
		float pr = abs(fract(uv.x * 7.0) - 0.5);
		h = mix(h, h * 0.55, _linha(pr - 0.5, 0.05));
		h = mix(h, h * 1.25, smoothstep(0.25, 0.0, pr) * 0.15);
		return h;
	}
	if (parte == 0) {
		float frente = abs(fract(uv.x + 0.5) - 0.5);   // 0.5 na frente, 0 atrás
		if (t < cintura) {
			c = bermuda;
			costura = _linha(t - cintura, 0.012);
		} else {
			// gola redonda (mais funda na frente) e cava da regata
			float gola = gola_alta > 0.5 ? 1.01 : 0.955 - 0.05 * smoothstep(0.3, 0.5, frente) * (1.0 + regata);
			if (peito_nu > 0.5) {
				gola = -1.0;
				if (musculos > 0.5) {
					float th = uv.x * 6.2831853;
					vec2 mu = _musculos(sin(th), t, cos(th));
					c = mix(c, c * 0.8, mu.y);
					c = mix(c, c * 0.42, mu.x);
				}
			}
			if (t < gola) {
				c = _estampa(uv, t, true);
				if (musculos > 0.5) {
					// a camisa justa marca o peito e a barriga (mais de leve)
					float th2 = uv.x * 6.2831853;
					vec2 mu2 = _musculos(sin(th2), t, cos(th2));
					c = mix(c, c * 0.7 + vec3(0.04), mu2.x * 0.7);
					c = mix(c, c * 0.85, mu2.y * 0.6);
				}
				costura = _linha(t - gola, 0.01) + _linha(t - cintura, 0.012);
				if (gola_alta > 0.5 && t > cintura && t < cintura + 0.04) {
					c = cinto;
					float fivela = (abs(frente - 0.5) < 0.035) ? 1.0 : 0.0;
					c = mix(c, vec3(0.78, 0.74, 0.62), fivela);
					costura = _linha(t - cintura - 0.04, 0.006);
				}
				if (ziper > 0.5) {
					float z = _linha(frente - 0.5, 0.012);
					c = mix(c, vec3(0.75), z);
				}
			}
		}
	} else if (parte == 1 || parte == 2) {
		float a = (parte == 1 ? 0.0 : 1.0) + t;   // parte 1 já vem 0..2
		float m = regata > 0.5 ? -1.0 : manga;
		if (a < m) {
			c = _estampa(uv, a * 0.5, false);
			if (estilo == 3 || estilo == 4) {
				c = camisa;
			}
			costura = _linha(a - m, 0.022);
			if (faixas > 0.5) {
				c = mix(c, vec3(0.88), _linha(abs(fract(uv.x + 0.5) - 0.5) - 0.5, 0.035));
			}
		}
		if (musculos > 0.5 && a >= m && a < 1.1) {
			// risco do ombro e a curva do bíceps na frente do braço
			float lado = cos(uv.x * 6.2831853);
			c = mix(c, c * 0.45, _linha(a - 0.36, 0.012) * smoothstep(-0.2, 0.4, lado));
			c = mix(c, c * 0.82, smoothstep(0.6, 0.95, a) * 0.6 * step(abs(sin(uv.x * 6.2831853)), 0.6));
		}
		if (faixa_braco > 0.5 && a > 1.12 && a < 1.93) {
			// faixas enroladas em diagonal no antebraço
			float k = fract(a * 9.0 + uv.x * 1.0);
			c = mix(enfaixe, enfaixe * 0.6, _linha(k - 0.5, 0.06));
			costura = _linha(a - 1.93, 0.012) + _linha(a - 1.12, 0.012);
		}
	} else if (parte == 4 || parte == 5) {
		float l = (parte == 4 ? 0.0 : 1.0) + t;   // parte 4 já vem 0..2
		if (l > bota) {
			c = calcado;
			costura = _linha(l - bota, 0.02) + _linha(l - bota - 0.06, 0.008);
		} else if (l < perna) {
			c = bermuda;
			costura = _linha(l - perna, 0.02);
			if (faixas > 0.5) {
				c = mix(c, vec3(0.88), _linha(abs(fract(uv.x + 0.5) - 0.5) - 0.5, 0.03));
			}
		}
	} else if (parte == 3) {
		if (luva.a > 0.5) { c = luva.rgb; }
	} else if (parte == 7) {
		if (gola_alta > 0.5 && t < 0.5) {
			c = camisa;
			costura = _linha(t - 0.5, 0.03);
		}
	} else if (parte == 6) {
		float lado = uv.x;
		float h = uv.y;
		float s = t;   // 0 calcanhar .. 1 ponta
		if (chinelo > 0.5) {
			c = meia.a > 0.5 ? meia.rgb : pele;
			if (h < 0.2) {
				c = calcado;
				costura = _linha(h - 0.2, 0.02);
				if (h < 0.08) { c = c * 0.7; }
			} else {
				// tira em "V" do meio dos dedos até os lados
				float d1 = abs(lado - (0.84 - s) * 3.2) ;
				float d2 = abs(lado + (0.84 - s) * 3.2);
				float tira = (s < 0.86 && s > 0.5) ? (1.0 - smoothstep(0.12, 0.2, min(d1, d2))) : 0.0;
				c = mix(c, calcado, tira);
			}
		} else {
			c = calcado;
			if (h < 0.22) {
				c = sola;
				costura = _linha(h - 0.22, 0.02);
			}
			// cadarço/lingueta clara em cima
			float lingua = (abs(lado) < 0.32 && h > 0.75 && s > 0.35 && s < 0.7) ? 1.0 : 0.0;
			c = mix(c, mix(calcado, vec3(0.9), 0.55), lingua);
		}
	}
	return mix(c, c * 0.35, clamp(costura, 0.0, 1.0));
}


// D-338: as dobras do pano (só na roupa, não na pele): no cotovelo e no
// joelho, do lado de dentro, umas linhas curvas mais escuras (o tecido
// franze quando a junta dobra); na barra da calça, o pano amontoa em cima do
// tênis. Finas e suaves: de longe somem (fwidth), sem tremer.
// D-352: ruído macio (o tecido e a pele não ficam de plástico liso)
float _rv_roupa(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(_hash2(i), _hash2(i + vec2(1.0, 0.0)), u.x), mix(_hash2(i + vec2(0.0, 1.0)), _hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

// D-352: a pele com vida (pedido do Lucas: "detalhes na pele"): manchinhas
// macias de tom, cotovelo, joelho e nós dos dedos um pouco mais rosados, e a
// palma da mão mais clara. Tudo bem de leve (é desenho).
vec3 _pele_viva(vec3 c, int parte, vec2 uv, float t) {
	float n = _rv_roupa(vec2(uv.x * 9.0, t * 7.0)) * 0.6 + _rv_roupa(vec2(uv.x * 23.0, t * 19.0)) * 0.4;
	c *= 0.965 + 0.06 * n;
	vec3 rosado = c * vec3(1.05, 0.9, 0.86);
	if (parte == 1 || parte == 2) {
		float cot = exp(-pow((t - 1.0) / 0.09, 2.0)) * (1.0 - smoothstep(0.1, 0.3, abs(fract(uv.x + 0.5) - 0.5)));
		c = mix(c, rosado, cot * 0.55);
	} else if (parte == 4 || parte == 5) {
		float joe = exp(-pow((t - 1.0) / 0.1, 2.0)) * (1.0 - smoothstep(0.1, 0.3, abs(fract(uv.x) - 0.75)));
		c = mix(c, rosado, joe * 0.45);
	} else if (parte == 3) {
		c = mix(c, rosado, smoothstep(0.55, 0.75, t) * 0.35);
		c = mix(c, c * vec3(1.08, 1.04, 1.0), (1.0 - smoothstep(0.15, 0.35, abs(fract(uv.x) - 0.5))) * 0.5);
	}
	return c;
}

vec3 dobras_roupa(vec3 c, vec2 uv, vec2 uv2) {
	int parte = int(uv2.x + 0.5);
	float t = uv2.y;
	if (distance(c, pele) < 0.04) {
		return _pele_viva(c, parte, uv, t);
	}
	float dob = 0.0;
	// D-352: a trama do tecido (some de longe, sem piscar) e o pano um pouco
	// mais escuro nas dobras de baixo do braço e dos lados
	float trama_f = fwidth(uv.x * 70.0) + fwidth(t * 90.0);
	float trama = (_rv_roupa(vec2(uv.x * 70.0, t * 90.0)) - 0.5) * (1.0 - smoothstep(0.4, 1.2, trama_f));
	c *= 1.0 + trama * 0.09;
	if (parte == 0) {
		// tronco: pregas em diagonal saindo das axilas para a frente da
		// cintura (o pano puxado) e o franzido logo acima do cós
		float xf = fract(uv.x + 0.5) - 0.5;   // 0 na frente, ±0.5 atrás
		float ax = abs(xf);
		if (ax < 0.26 && t > cintura + 0.1 && t < 0.78) {
			for (int k = 0; k < 3; k++) {
				float alvo = 0.245 - (0.76 - t) * (0.32 + 0.05 * float(k)) - float(k) * 0.018;
				float forca = smoothstep(cintura + 0.1, cintura + 0.3, t) * (1.0 - smoothstep(0.62, 0.76, t)) * (1.0 - 0.25 * float(k));
				dob = max(dob, _linha(ax - alvo, 0.005) * forca * step(0.02, alvo));
			}
		}
		if (t > cintura && t < cintura + 0.11 && ax < 0.3) {
			float onda = cintura + 0.05 + 0.012 * sin(xf * 60.0);
			dob = max(dob, _linha(t - onda, 0.004) * 0.7);
			dob = max(dob, _linha(fract(xf * 14.0) - 0.5, 0.03) * 0.35 * (1.0 - smoothstep(cintura + 0.03, cintura + 0.11, t)));
		}
		// lados mais escuros (o pano faz volume e a luz não chega)
		c *= 1.0 - 0.07 * smoothstep(0.17, 0.25, ax) * (1.0 - smoothstep(0.3, 0.4, ax));
	}
	if ((parte == 1 || parte == 2) && t < manga + 0.02 && t > manga - 0.12) {
		// a barra da manga: a dobra virada (um filete claro e a sombra embaixo)
		dob = max(dob, _linha(t - (manga - 0.05), 0.006) * 0.8);
		c *= 1.0 - 0.12 * smoothstep(manga - 0.05, manga, t);
	}
	if (parte == 4 || parte == 5) {
		// a calça: o vinco da frente e a costura do lado
		// (nas pernas UV.x 0 é o lado de fora; a frente fica em 0.75)
		float frente_p = 1.0 - smoothstep(0.0, 0.03, abs(fract(uv.x) - 0.75));
		dob = max(dob, frente_p * 0.3 * step(t, perna));
		dob = max(dob, _linha(fract(uv.x + 0.5) - 0.5, 0.006) * 0.4 * step(t, perna));
		if (t < perna + 0.02 && t > perna - 0.14) {
			// a barra (bermuda/calça): o pano dobrado para dentro
			dob = max(dob, _linha(t - (perna - 0.06), 0.006) * 0.8);
		}
	}
	if (parte == 1 || parte == 2) {
		// cotovelo: 3 vincos curvados, mais fortes do lado de dentro
		float dentro = 1.0 - smoothstep(0.08, 0.3, abs(fract(uv.x) - 0.5));
		for (int k = 0; k < 3; k++) {
			float y = 1.0 + (float(k) - 1.0) * 0.07 + 0.025 * cos((uv.x - 0.5) * 6.2831853);
			dob = max(dob, _linha(t - y, 0.006) * dentro * (1.0 - 0.3 * abs(float(k) - 1.0)));
		}
	} else if (parte == 4 || parte == 5) {
		// joelho: vincos atrás (dentro da dobra) e na frente bem leves
		float atras = 1.0 - smoothstep(0.1, 0.32, abs(fract(uv.x + 0.25) - 0.5));
		for (int k = 0; k < 3; k++) {
			float y = 1.0 + (float(k) - 1.0) * 0.08 + 0.03 * cos(uv.x * 6.2831853);
			dob = max(dob, _linha(t - y, 0.007) * mix(0.35, 1.0, atras));
		}
		// barra: o pano amontoa em ondas em cima do pé
		if (t > 1.72 && t < 1.97) {
			float onda = 1.84 + 0.035 * sin(uv.x * 6.2831853 * 3.0);
			dob = max(dob, _linha(t - onda, 0.008) * 0.8);
			float onda2 = 1.92 + 0.025 * sin(uv.x * 6.2831853 * 3.0 + 1.7);
			dob = max(dob, _linha(t - onda2, 0.006) * 0.6);
		}
	}
	// pano escuro: o vinco aparece claro (o brilho na quina da dobra)
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 vinco = lum < 0.16 ? c + vec3(0.075) : c * 0.62;
	return mix(c, vinco, clamp(dob, 0.0, 1.0) * 0.55);
}
