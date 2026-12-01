// D-159/D-160: a pipa enverga (só desenho; a física não muda): na puxada, no
// desbico e no tenteio as asas dobram para trás em volta da vareta do meio,
// mais nas pontas e mais nas pipas moles (murcha). Vista de trás, a pipa
// "fecha" um pouco e a luz muda nas asas.
uniform float enverga = 0.0;          // ângulo (rad) da ponta da asa
uniform float assimetria = 0.0;       // -1..1: qual lado cede mais
uniform float meia_envergadura = 0.25;

float envergar_ang(vec3 v) {
	float u = clamp(v.x / max(meia_envergadura, 0.01), -1.3, 1.3);
	return enverga * u * (1.0 + assimetria * sign(u));
}

vec3 girar_y(vec3 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
}

vec3 envergar_v(vec3 v) {
	return girar_y(v, envergar_ang(v));
}

vec3 envergar_n(vec3 v, vec3 n) {
	return normalize(girar_y(n, 2.0 * envergar_ang(v)));
}
