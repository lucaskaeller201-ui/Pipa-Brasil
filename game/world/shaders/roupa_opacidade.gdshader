shader_type spatial;
render_mode depth_prepass_alpha;
// D-280: a 3ª parte dos Rocketbox (cabelo, cílios e enfeites com
// transparência) quando o boneco veste o agasalho: o que fica no corpo
// (cinto, barra de saia, colar da roupa original) some; o da cabeça fica.

uniform sampler2D foto : source_color, filter_linear_mipmap, repeat_enable;
uniform int partes[128];

varying flat int parte;   // flat: sem misturar as partes no meio do triângulo

void vertex() {
	int k = int(BONE_INDICES.x);
	float w = BONE_WEIGHTS.x;
	if (BONE_WEIGHTS.y > w) { k = int(BONE_INDICES.y); w = BONE_WEIGHTS.y; }
	if (BONE_WEIGHTS.z > w) { k = int(BONE_INDICES.z); w = BONE_WEIGHTS.z; }
	if (BONE_WEIGHTS.w > w) { k = int(BONE_INDICES.w); }
	parte = partes[clamp(k, 0, 127)];
}

void fragment() {
	vec4 c = texture(foto, UV);
	if (parte != 5 && parte != 2) {
		discard;
	}
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.8;
}
