shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
// Copa da árvore de perto (D-111): a copa da árvore do Poly Haven fotografada
// de 8 lados no Blender; o cartão olha para a câmera e mostra o lado certo.
// O tronco é de verdade (malha reduzida). Na sombra o cartão olha para a luz,
// então a sombra tem o desenho da copa. Balança de leve com o vento.

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tom : source_color = vec3(1.0);
uniform float brilho = 1.6;
varying vec2 uv_atlas;
varying float altura;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	float esc = length(MODEL_MATRIX[0].xyz);
	vec3 para = CAMERA_POSITION_WORLD - centro;
	vec3 dir = normalize(vec3(para.x, 0.0, para.z) + vec3(1e-4, 0.0, 0.0));
	vec3 direita = normalize(cross(vec3(0.0, 1.0, 0.0), dir));
	float giro = atan(MODEL_MATRIX[2].x, MODEL_MATRIX[2].z);
	float rel = atan(dir.x, dir.z) - giro;
	float lado = mod(floor(rel / (TAU / 8.0) + 0.5), 8.0);
	vec2 q = vec2(UV.x - 0.5, 0.5 - UV.y);
	// vento: o alto balança, o pé fica
	// D-136: balanço mais visível (galho) e um tremido das folhas por cima
	float alto = max(q.y + 0.5, 0.0);
	float vento = (sin(TIME * 1.3 + centro.x * 0.37 + centro.z * 0.21) * 0.045
		+ sin(TIME * 4.7 + q.x * 9.0 + q.y * 7.0 + centro.x) * 0.008) * alto * alto;
	VERTEX = centro + (direita * (q.x + vento) + vec3(0.0, 1.0, 0.0) * q.y) * esc;
	NORMAL = dir;
	float col = mod(lado, 4.0);
	float lin = floor(lado / 4.0);
	uv_atlas = vec2((col + UV.x) * 0.25, (lin + UV.y) * 0.5);
	altura = UV.y;
}

void fragment() {
	vec4 c = texture(atlas, uv_atlas);
	// fundo transparente preto: divide pela opacidade (sem borda escura de longe)
	vec3 cor = (c.rgb / max(c.a, 0.05)) * tom * brilho * mix(1.08, 0.85, altura);
	ALBEDO = cor;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = vec3(0.25, 0.3, 0.15);
}
