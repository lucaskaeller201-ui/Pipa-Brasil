// D-358: contas do mar usadas pela água (agua.gdshader) e pela areia
// (chao.gdshader): as duas precisam saber onde a onda está, para a areia
// molhar e brilhar exatamente onde a água acabou de voltar.
//
// A ondulação principal vem do mar para a praia. A crista chega na beira a
// cada MAR_CICLO segundos, cada trecho da praia no seu tempo (a frente da onda
// é torta), e é aí que a água sobe na areia (a "lavada").

const float MAR_CICLO = 7.5;      // s entre uma onda e outra na beira
const float MAR_COMPR = 22.0;     // m entre duas cristas (velocidade ~2,9 m/s)

float mar_hash1(float n) {
	return fract(sin(n) * 43758.5453);
}

float mar_ruido1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mar_hash1(i), mar_hash1(i + 1.0), f);
}

// a frente da onda é torta (m de atraso ao longo da praia)
float mar_torto(float x) {
	return mar_ruido1(x * 0.021) * 9.0 + mar_ruido1(x * 0.083) * 2.5;
}

// fase da ondulação num ponto a `dist` m mar adentro: a parte inteira conta as
// ondas, a fração vai de 0 (a frente acabou de passar) a 1 (a próxima chega)
float mar_fase(float x, float dist, float t) {
	return (dist + mar_torto(x)) / MAR_COMPR + t / MAR_CICLO;
}

// força de cada onda (umas maiores que as outras, em séries)
float mar_forca(float k, float x) {
	float serie = 0.5 + 0.5 * sin(k * 0.9);
	return 0.45 + 0.35 * serie + 0.2 * mar_hash1(k * 7.1 + floor(x * 0.02));
}

// quanto a água subiu na areia agora (m), neste x. Sobe depressa logo que a
// crista chega (fase inteira) e volta devagar. `ph` sai com a fração do ciclo
// e `alcance` com o máximo que esta onda sobe.
float mar_lavada(float x, float t, float subida, out float ph, out float alcance) {
	float f = mar_fase(x, 0.0, t);
	float k = floor(f);
	ph = fract(f);
	float sobe = smoothstep(0.0, 0.28, ph);
	float desce = 1.0 - smoothstep(0.28, 1.0, ph);
	alcance = subida * mar_forca(k, x) * (0.8 + 0.2 * mar_ruido1(x * 0.11 + k));
	return min(sobe, desce) * alcance;
}
