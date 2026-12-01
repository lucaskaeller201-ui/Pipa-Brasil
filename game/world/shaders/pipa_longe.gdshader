shader_type spatial;
// D-150: pipas da galera no morro, vistas de longe: um losango colorido que
// balança no vento (cada uma no seu ritmo). Enfeite, não é física.
render_mode cull_disabled;

void vertex() {
	float f = float(INSTANCE_ID) * 1.7;
	float t = TIME * (0.6 + fract(f * 0.37) * 0.5) + f;
	// balança de um lado para o outro e mergulha de leve
	VERTEX.x += sin(t) * 0.9 + sin(t * 2.3) * 0.2;
	VERTEX.y += cos(t * 1.3) * 0.5;
	VERTEX.z += sin(t * 0.7) * 0.3;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	EMISSION = COLOR.rgb * 0.15;
}
