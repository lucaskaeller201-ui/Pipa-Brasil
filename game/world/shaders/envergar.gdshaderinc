// D-159/D-160: a pipa enverga (só desenho; a física não muda): na puxada, no
// desbico e no tenteio as asas dobram para trás em volta da vareta do meio,
// mais nas pontas e mais nas pipas moles (murcha). Vista de trás, a pipa
// "fecha" um pouco e a luz muda nas asas.
uniform float enverga = 0.0;          // ângulo (rad) da ponta da asa
uniform float assimetria = 0.0;       // -1..1: qual lado cede mais
uniform float meia_envergadura = 0.25;
// D-340: a vareta do meio também enverga (as pontas de cima e de baixo vão
// para trás em volta do cruzamento das varetas): a pipa "fecha" inteira
uniform float meia_altura = 0.0;      // 0: não dobra na altura
uniform float centro_y = 0.0;         // altura do cruzamento das varetas
uniform float enverga_alt = 0.2;      // quanto da envergada vai para a altura (D-341: era 0,4)

float envergar_ang(vec3 v) {
	float u = clamp(v.x / max(meia_envergadura, 0.01), -1.3, 1.3);
	return enverga * u * (1.0 + assimetria * sign(u));
}

vec3 girar_y(vec3 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
}

float envergar_alt(vec3 v) {
	if (meia_altura <= 0.0) {
		return 0.0;
	}
	float w = clamp((v.y - centro_y) / meia_altura, -1.3, 1.3);
	return enverga * enverga_alt * w;
}

// gira em volta do eixo X passando pelo cruzamento (as pontas vão para -z)
vec3 girar_x(vec3 v, float a) {
	float c = cos(a);
	float s = sin(a);
	float dy = v.y - centro_y;
	return vec3(v.x, centro_y + dy * c + v.z * s, -dy * s + v.z * c);
}

vec3 envergar_v(vec3 v) {
	float av = envergar_alt(v);
	return girar_x(girar_y(v, envergar_ang(v)), av);
}

vec3 envergar_n(vec3 v, vec3 n) {
	vec3 m = girar_y(n, 2.0 * envergar_ang(v));
	float a = 2.0 * envergar_alt(v);
	float c = cos(a);
	float s = sin(a);
	return normalize(vec3(m.x, m.y * c + m.z * s, -m.y * s + m.z * c));
}
