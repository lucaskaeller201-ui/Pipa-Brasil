shader_type spatial;
render_mode cull_back;
// D-286: cabeça do personagem anime: a pele com o rosto desenhado no shader
// (olhos grandes com íris, pupila e dois brilhos, sobrancelhas, nariz e boca).
// UV = posição na frente da cabeça (x: lado, -1..1; y: altura, 0 no meio da
// cabeça, 1 no topo); UV2.x = quanto o ponto olha para a frente (rosto > 0,3).
// Os olhos piscam sozinhos (pelo TIME, sem custo no processador).
#include "res://game/world/shaders/anime_luz.gdshaderinc"
uniform vec3 pele : source_color = vec3(0.76, 0.54, 0.4);
uniform vec3 cor_olho : source_color = vec3(0.35, 0.2, 0.1);
uniform vec3 cor_traco : source_color = vec3(0.09, 0.06, 0.07);
uniform vec3 cor_sobrancelha : source_color = vec3(0.08, 0.07, 0.08);
uniform float menina = 0.0;
uniform float semente = 0.0;
uniform float olho_y = -0.12;
uniform float olho_x = 0.37;
uniform float olho_tam = 1.0;
uniform float bravo = 1.0;      // sobrancelha descendo para o meio (cara de decidido)
uniform float serio = 1.0;
uniform float mascara = 0.0;    // D-293: o ninja: pano do nariz para baixo
uniform vec3 cor_mascara : source_color = vec3(0.08, 0.08, 0.1);      // D-289: olho estreito e afiado, boca reta (sem "carinha feliz")

float aa(float d) {
	float f = fwidth(d) + 1e-5;
	return 1.0 - smoothstep(-f, f, d);
}

void fragment() {
	vec3 c = pele;
	float frente = UV2.x;
	if (frente > 0.25) {
		vec2 f = UV;
		float lado = sign(f.x);
		// olho: coordenadas do olho (x para fora, y para cima), tamanho 1
		vec2 q = vec2((abs(f.x) - olho_x) / (0.165 * olho_tam), (f.y - olho_y) / (0.2 * olho_tam * mix(1.0, 0.68, serio)));
		// piscar: a cada ~4 s, 0,12 s de olho fechado
		float ciclo = fract(TIME * 0.23 + semente);
		float fechado = step(0.972, ciclo);
		float topo = 0.78 - 0.32 * q.x * q.x + (0.12 + 0.38 * serio) * q.x;     // pálpebra de cima (desce para o meio)
		float base = -0.86 + 0.38 * q.x * q.x + 0.12 * serio * q.x;          // de baixo
		if (fechado > 0.5) {
			topo = -0.05 + 0.25 * q.x * q.x;
			base = topo - 0.01;
		}
		float dentro_x = abs(q.x) - 1.0;
		// branco do olho
		float esclera = aa(max(max(q.y - topo, base - q.y), dentro_x));
		// íris (alta, oval) e pupila, presas dentro do branco
		vec2 qi = vec2(q.x + 0.06, q.y + 0.02);
		float iris = aa(length(qi / vec2(0.62, 0.86)) - 1.0) * esclera;
		float pupila = aa(length(qi / vec2(0.27, 0.42)) - 1.0) * esclera;
		vec3 cor_iris = mix(cor_olho * 1.35, cor_olho * 0.45, smoothstep(-0.7, 0.6, qi.y));
		// aro escuro da íris
		float aro = aa(abs(length(qi / vec2(0.62, 0.86)) - 1.0) - 0.08) * esclera;
		vec3 olho = vec3(0.98, 0.97, 0.96);
		olho = mix(olho, cor_iris, iris);
		olho = mix(olho, cor_olho * 0.25, aro);
		olho = mix(olho, vec3(0.03), pupila);
		// brilhos (do mesmo lado nos dois olhos)
		vec2 qb_mundo = vec2((f.x - lado * olho_x) / (0.165 * olho_tam), q.y);
		float b1 = aa(length((qb_mundo - vec2(-0.25, 0.32)) / vec2(0.2, 0.24)) - 1.0);
		float b2 = aa(length((qb_mundo - vec2(0.25, -0.38)) / vec2(0.1, 0.1)) - 1.0);
		olho = mix(olho, vec3(1.0), max(b1, b2 * 0.9) * iris * (1.0 - fechado));
		c = mix(c, olho, esclera * (1.0 - fechado));
		// cílio de cima: traço grosso na pálpebra, com a pontinha de fora subindo
		float ct = q.y - topo;
		float grosso = (fechado > 0.5 ? 0.12 : 0.2) + 0.08 * menina;
		float cilio = aa(max(max(-ct, ct - grosso), abs(q.x) - 1.12));
		// pontinha de fora (para fora e para cima)
		vec2 qp = vec2(q.x - 1.05, q.y - (topo + 0.1));
		float ponta = aa(length(qp / vec2(0.22 + 0.1 * menina, 0.1)) - 1.0) * step(0.8, q.x);
		c = mix(c, cor_traco, max(cilio, ponta));
		// cílio de baixo: só um risco no canto de fora
		float cb = aa(max(abs(q.y - base) - 0.05, max(0.25 - q.x, q.x - 0.95))) * (1.0 - fechado);
		c = mix(c, cor_traco, cb * 0.85);
		// sobrancelha: grossa, descendo para o meio (decidido); meninas mais
		// finas e arqueadas
		float sx = abs(f.x);
		float s_in = olho_x - 0.13;
		float s_out = olho_x + 0.17;
		float k = clamp((sx - s_in) / (s_out - s_in), 0.0, 1.0);
		float sy = olho_y + mix(0.27, 0.19, serio) * olho_tam + mix(-0.04 * bravo, 0.04 + 0.02 * serio, k) + menina * (0.04 * sin(k * 3.1416) + 0.03);
		float sg = mix(0.035, 0.022, k) * mix(1.0, 0.6, menina) * (1.0 + 0.35 * serio);
		float sob = aa(max(abs(f.y - sy) - sg, max(s_in - sx, sx - s_out)));
		c = mix(c, cor_sobrancelha, sob);
		// nariz: só uma sombrinha
		float nariz = aa(length((f - vec2(0.03, -0.43)) / vec2(0.035, 0.018)) - 1.0);
		c = mix(c, pele * 0.72, nariz * 0.8);
		// boca: um risco com sorrisinho de canto
		float bx = f.x;
		float by = -0.7 + mix(0.9, -0.4, serio) * bx * bx - 0.04 * bx * (1.0 - serio);
		float boca = aa(max(abs(f.y - by) - 0.016, abs(bx) - mix(0.12, 0.1, serio)));
		c = mix(c, mix(pele * 0.35, cor_traco, 0.5), boca);
		// bochecha rosada (meninas)
		float boch = (1.0 - smoothstep(0.0, 1.0, length((vec2(sx, f.y) - vec2(0.5, -0.42)) / vec2(0.13, 0.07))));
		c = mix(c, vec3(0.95, 0.5, 0.5), boch * 0.35 * menina);
		c = mix(pele, c, smoothstep(0.25, 0.4, frente));
	}
	if (mascara > 0.5) {
		// o pano cobre do meio do nariz para baixo, com umas dobras
		float borda = -0.36 + 0.06 * abs(UV.x);
		if (UV.y < borda) {
			vec3 m = cor_mascara;
			m = mix(m, m * 0.6, aa(abs(fract(UV.y * 9.0 + abs(UV.x) * 2.0) - 0.5) - 0.06) * 0.6);
			c = m;
		}
		c = mix(c, vec3(0.05), aa(abs(UV.y - borda) - 0.012));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
