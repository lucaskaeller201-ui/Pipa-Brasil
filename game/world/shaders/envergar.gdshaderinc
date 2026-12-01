// D-159: a pipa enverga (só desenho; a física não muda): na puxada, no puxão,
// no desbico e no tenteio as asas cedem para trás, mais nas pontas e mais nas
// pipas moles (murcha). assimetria: no tenteio um lado murcha mais.
uniform float enverga = 0.0;          // m para trás na ponta da asa
uniform float assimetria = 0.0;       // -1..1: qual lado cede mais
uniform float meia_envergadura = 0.25;

vec3 envergar_v(vec3 v) {
	float u = clamp(v.x / max(meia_envergadura, 0.01), -1.3, 1.3);
	float lado = 1.0 + assimetria * sign(u);
	v.z -= enverga * u * u * lado;
	return v;
}

vec3 envergar_n(vec3 v, vec3 n) {
	float u = clamp(v.x / max(meia_envergadura, 0.01), -1.3, 1.3);
	float lado = 1.0 + assimetria * sign(u);
	float inclina = 2.0 * enverga * u * lado / max(meia_envergadura, 0.01);
	return normalize(n + vec3(inclina * sign(n.z), 0.0, 0.0));
}
