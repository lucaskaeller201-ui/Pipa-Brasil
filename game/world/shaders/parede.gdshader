shader_type spatial;
// Casas do bairro (D-057): parede rebocada e pintada ou tijolo aparente, com
// janelas e portas; o teto é laje de concreto. Coordenadas do mundo.

uniform vec3 cor : source_color = vec3(0.9, 0.8, 0.6);
uniform float tijolo = 0.0;      // 1 = tijolo aparente
uniform float semente = 0.0;
uniform float por_instancia = 0.0;
uniform float barra = 0.0;      // D-149: barrado pintado embaixo da parede
uniform vec3 barra_cor : source_color = vec3(0.4, 0.3, 0.25);
uniform float janelas = 1.0;   // D-069: 0 = janelas e portas são peças 3D   // D-068: cor vem de cada casinha (MultiMesh)
varying vec3 cor_inst;

varying vec3 mundo;
varying vec3 normal_mundo;

// D-067: fotos CC0 de reboco, tijolo e concreto (laje)
uniform float texturas = 0.0;
// D-227: no celular o relevo (mapa de normais) do chão e das paredes fica
// desligado: uma leitura de textura e conta de luz a menos em quase toda a
// tela; de longe e na tela pequena não se nota.
uniform float relevo_on = 1.0;
uniform sampler2D t_reboco : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_reboco : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_tijolo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_tijolo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_concreto : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_concreto : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// D-113: oclusão (R) e rugosidade (G) das fotos; branco = sem mapa
uniform sampler2D a_reboco : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D a_tijolo : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D a_concreto : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float com_arm = 0.0;
uniform vec3 m_reboco = vec3(0.68);
uniform vec3 m_tijolo = vec3(0.4);
uniform vec3 m_concreto = vec3(0.45);

vec3 _n(sampler2D s, vec2 uv) {
	return relevo_on > 0.5 ? texture(s, uv).rgb : vec3(0.5, 0.5, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + semente) * 43758.5453);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	cor_inst = COLOR.rgb;
}

void fragment() {
	vec3 n = normal_mundo;
	vec3 c;
	float rug = 0.92;
	vec3 nm = vec3(0.5, 0.5, 1.0);
	vec3 base_cor = por_instancia > 0.5 ? cor_inst : cor;
	if (n.y > 0.5) {
		// laje: concreto com manchas
		float m = hash(floor(mundo.xz * 1.5));
		c = mix(vec3(0.55, 0.54, 0.52), vec3(0.45, 0.44, 0.43), m * 0.6);
		if (texturas > 0.5) {
			c = texture(t_concreto, mundo.xz / 2.0).rgb / m_concreto * vec3(0.52, 0.51, 0.49);
			nm = _n(n_concreto, mundo.xz / 2.0);
			if (com_arm > 0.5) {
				vec3 arm = texture(a_concreto, mundo.xz / 2.0).rgb;
				c *= mix(1.0, arm.r, 0.8);
				rug = arm.g;
			}
		}
	} else {
		vec2 t2 = normalize(vec2(-n.z, n.x));
		float u = dot(mundo.xz, t2);
		float v = mundo.y;
		if (tijolo > 0.5) {
			float fila = floor(v / 0.2);
			float uu = u / 0.4 + (mod(fila, 2.0) > 0.5 ? 0.5 : 0.0);
			float junta = step(0.9, fract(v / 0.2)) + step(0.92, fract(uu));
			float tom = hash(vec2(floor(uu), fila));
			c = mix(vec3(0.66, 0.3, 0.18), vec3(0.78, 0.4, 0.24), tom);
			c = mix(c, vec3(0.62, 0.58, 0.52), clamp(junta, 0.0, 1.0));
			if (texturas > 0.5) {
				c = texture(t_tijolo, vec2(u, -v) / 1.1).rgb / m_tijolo * vec3(0.55, 0.3, 0.22);
				nm = _n(n_tijolo, vec2(u, -v) / 1.1);
				if (com_arm > 0.5) {
					vec3 arm = texture(a_tijolo, vec2(u, -v) / 1.1).rgb;
					c *= mix(1.0, arm.r, 0.85);   // juntas fundas mais escuras
					rug = arm.g;
				}
			}
		} else {
			float sujo = smoothstep(0.0, 1.2, 1.0 - fract(v / 3.0)) * 0.08;
			// reboco com manchas suaves e escorrido de chuva (D-065)
			float mancha = hash(floor(vec2(u * 0.7, v * 0.25))) * 0.08;
			float escorre = smoothstep(0.7, 1.0, hash(vec2(floor(u * 1.3), 3.0))) * smoothstep(0.0, 2.5, fract(-v / 3.0) * 3.0) * 0.12;
			c = base_cor * (0.97 - sujo - mancha - escorre + 0.04 * hash(floor(vec2(u, v) * 6.0)));
			if (barra > 0.5 && mundo.y < 1.0) {
				c = barra_cor * (0.95 - mancha);
			}
			if (texturas > 0.5) {
				vec3 det = texture(t_reboco, vec2(u, -v) / 2.0).rgb / m_reboco;
				c = base_cor * (0.97 - sujo - mancha * 0.5 - escorre) * mix(vec3(1.0), det, 0.85);
				if (barra > 0.5 && mod(mundo.y + 0.001, 3.0) < 0.95 && mundo.y < 1.0) {
					// D-149: barrado (tinta mais escura até ~1 m) com o filete em cima
					c = barra_cor * (0.95 - mancha) * mix(vec3(1.0), det, 0.8);
					if (mundo.y > 0.9) c *= 0.75;
				}
				nm = _n(n_reboco, vec2(u, -v) / 2.0);
				if (com_arm > 0.5) {
					vec3 arm = texture(a_reboco, vec2(u, -v) / 2.0).rgb;
					c *= mix(1.0, arm.r, 0.7);
					rug = arm.g;
				}
			}
		}
		// janelas: uma por módulo de 3 m de largura e 3 m de altura
		vec2 cel = vec2(u / 3.0, v / 3.0);
		vec2 f = fract(cel);
		float andar = floor(cel.y);
		float tem = step(0.35, hash(floor(cel) + vec2(3.0, 7.0)));
		if (janelas > 0.5 && andar >= 0.0 && tem > 0.5 && f.x > 0.3 && f.x < 0.7 && f.y > 0.35 && f.y < 0.75) {
			bool moldura = f.x < 0.33 || f.x > 0.67 || f.y < 0.38 || f.y > 0.72;
			float acesa = step(0.85, hash(floor(cel) + vec2(11.0, 5.0)));
			// vidro reflete o céu (mais na beirada, como de verdade)
			float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
			vec3 vidro = mix(vec3(0.1, 0.14, 0.2), vec3(0.55, 0.68, 0.85), fres * 0.8 + 0.1);
			c = moldura ? vec3(0.85, 0.85, 0.82) : mix(vidro, vec3(1.0, 0.82, 0.5), acesa);
			nm = vec3(0.5, 0.5, 1.0);
			rug = moldura ? 0.6 : 0.08;
		}
		// porta (térreo)
		if (janelas > 0.5 && andar < 0.5 && andar >= 0.0 && f.x > 0.08 && f.x < 0.24 && f.y < 0.7 && hash(floor(cel) + vec2(1.0, 9.0)) > 0.6) {
			c = vec3(0.35, 0.22, 0.12);
		}
	}
	// sombra de contato no pé da parede e na quina com a laje
	c *= mix(0.62, 1.0, smoothstep(0.0, 1.4, mundo.y));
	// D-102: sombra de contato no pé da parede (oclusão falsa) e a faixa de
	// umidade/barro que sobe do chão nas casas do bairro
	if (n.y < 0.5) {
		float pe = smoothstep(0.0, 0.9, mundo.y);
		float umidade = (1.0 - smoothstep(0.15, 0.55 + 0.25 * hash(vec2(floor(dot(mundo.xz, vec2(0.7, 1.3)) * 0.8), 7.0)), mundo.y)) * 0.18;
		c *= mix(0.85, 1.0, pe) * (1.0 - umidade);
		c = mix(c, c * vec3(0.92, 0.85, 0.75), umidade * 2.0);
	}
	// D-267: branco de tinta não passa de ~75% (estourava no sol, mais no topo)
	float claro = max(c.r, max(c.g, c.b));
	// (as cores claras, como bege e gelo, também: no sol pleno viravam branco)
	c *= 1.0 - (n.y > 0.5 ? 0.32 * smoothstep(0.4, 0.9, claro) : 0.25 * smoothstep(0.45, 0.95, claro));
	ALBEDO = c;
	ROUGHNESS = rug;
	// D-233: reboco, tijolo e concreto foscos; vidro continua brilhando
	SPECULAR = rug < 0.3 ? 0.5 : 0.22;
	if (texturas > 0.5) {
		if (relevo_on > 0.5) { NORMAL_MAP = nm; }
		NORMAL_MAP_DEPTH = 0.8;
	}
}
