extends RefCounted
## D-226: pipas de enfeite ao fundo, das lajes de longe (150–420 m), para o
## céu parecer cheio como num fim de tarde de verdade. Só visual: não têm
## física nem linha que encosta em nada (estão longe demais para isso). Todas
## num MultiMesh só (um desenho por quadro); o balanço é feito no shader.

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 ar : source_color = vec3(0.75, 0.78, 0.85);
varying vec3 cor;
varying float fio;
void vertex() {
	float fase = INSTANCE_CUSTOM.x * 6.2831;
	float t = TIME * (0.6 + INSTANCE_CUSTOM.y * 0.5) + fase;
	fio = UV.y;   // 0 na pipa, 1 na ponta da rabiola
	// a pipa balança e "tenteia"; a rabiola ondula mais na ponta
	VERTEX.x += sin(t) * 1.2 + sin(t * 2.7 + VERTEX.y * 0.4) * 0.5 * fio;
	VERTEX.y += cos(t * 0.8) * 0.8;
	VERTEX.z += sin(t * 1.3) * 0.4 * fio;
	cor = COLOR.rgb;
}
void fragment() {
	// de longe as cores ficam no ar (claras e azuladas)
	ALBEDO = mix(cor, ar, 0.35);
}
"""

const CORES := [
	Color(0.9, 0.12, 0.15), Color(0.1, 0.1, 0.12), Color(1.0, 0.82, 0.1), Color(0.1, 0.55, 0.25),
	Color(0.15, 0.35, 0.85), Color(0.95, 0.4, 0.75), Color(1.0, 0.55, 0.1), Color(0.55, 0.2, 0.75),
]


static func criar(pai: Node3D, quantas: int, semente: int, cor_ar: Color) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _malha()
	mm.instance_count = quantas
	var posicoes := PackedVector3Array()
	for i in quantas:
		var ang := rng.randf_range(-PI, PI)
		var d := rng.randf_range(150.0, 420.0)
		var pos := Vector3(sin(ang) * d, rng.randf_range(35.0, 110.0), cos(ang) * d)
		# de frente para o centro (onde você está), um pouco torta
		var b := Basis.looking_at(-pos.normalized() * Vector3(1, 0, 1), Vector3.UP)
		b = b.rotated(b.z, rng.randf_range(-0.4, 0.4))
		var esc := rng.randf_range(1.6, 2.4) * (d / 200.0) ** 0.35   # longe: maior para não virar um pontinho
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * esc), pos))
		posicoes.append(pos)
		mm.set_instance_color(i, CORES[rng.randi() % CORES.size()])
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 0.0, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "PipasEnfeite"
	mi.set_meta("posicoes", posicoes)
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	mat.set_shader_parameter("ar", cor_ar)
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-450, 0, -450), Vector3(900, 150, 900))
	pai.add_child(mi)
	return mi


## Pipa (losango 1,1 × 1,3 m) com a rabiola (fita de 6 m que vai afinando).
static func _malha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topo := Vector3(0, 0.75, 0)
	var esq := Vector3(-0.55, 0.15, 0)
	var dir := Vector3(0.55, 0.15, 0)
	var pe := Vector3(0, -0.55, 0)
	for v in [topo, dir, esq, esq, dir, pe]:
		st.set_uv(Vector2(0.5, 0.0))
		st.add_vertex(v)
	var n := 8
	for k in n:
		var y0 := -0.55 - 6.0 * float(k) / n
		var y1 := -0.55 - 6.0 * float(k + 1) / n
		var w0 := 0.09 * (1.0 - 0.6 * float(k) / n)
		var w1 := 0.09 * (1.0 - 0.6 * float(k + 1) / n)
		var u0 := float(k) / n
		var u1 := float(k + 1) / n
		var a := [Vector3(-w0, y0, 0), Vector3(w0, y0, 0), Vector3(w1, y1, 0), Vector3(-w1, y1, 0)]
		var uvs := [u0, u0, u1, u1]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(0.5, uvs[i]))
			st.add_vertex(a[i])
	return st.commit()
