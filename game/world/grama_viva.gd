extends MultiMeshInstance3D
## D-249: graminhas 3D (pedido do Lucas: "grama real é com graminhas e
## matinhos", como no Manda Busca). Touceiras de 5 folhinhas finas, de pé,
## balançando com o vento, numa grade que acompanha a câmera (só perto: elas
## vão encolhendo até sumir no raio). O lugar de cada touceira (deslocamento,
## giro, tamanho, se é capim seco) vem da célula do mundo, então elas não
## "andam" quando a câmera anda. Só nascem onde o chão é gramado (a mesma
## conta do chao.gdshader: fora das ruas, das calçadas e da terra batida).
## Malha de pé, sem recorte nem sombra: barato no celular.

const CELULA := 0.38   ## m entre touceiras
var raio := 16.0
var _mat: ShaderMaterial


## chao: o material do chão (copia as ruas e a praia); raio_m: até onde nasce.
func preparar(chao: ShaderMaterial, raio_m: float) -> void:
	name = "GramaViva"
	raio = raio_m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lado := int(ceil(raio * 2.0 / CELULA)) + 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _touceira()
	var pos: Array = []
	var meio := (lado - 1) * 0.5
	for i in lado:
		for j in lado:
			var o := Vector3((i - meio) * CELULA, 0.0, (j - meio) * CELULA)
			if Vector2(o.x, o.z).length() <= raio + CELULA:
				pos.append(o)
	mm.instance_count = pos.size()
	for k in pos.size():
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, pos[k]))
	multimesh = mm
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://game/world/shaders/grama_viva.gdshader")
	for p in ["rua_x1", "rua_x2", "rua_z1", "rua_z2", "praia", "calcadao_z"]:
		_mat.set_shader_parameter(p, chao.get_shader_parameter(p))
	_mat.set_shader_parameter("raio", raio)
	_mat.set_shader_parameter("celula", CELULA)
	material_override = _mat
	# o "AABB" cobre o círculo todo (a grade anda com a câmera)
	custom_aabb = AABB(Vector3(-raio - 1.0, -0.2, -raio - 1.0), Vector3(raio * 2.0 + 2.0, 1.2, raio * 2.0 + 2.0))


## Uma área onde não nasce grama (ex.: a moldura de terra do Campo).
func sem_grama(mn: Vector2, mx: Vector2) -> void:
	_mat.set_shader_parameter("sem_grama", Vector4(mn.x, mx.x, mn.y, mx.y))


func vento(direcao: Vector3, forca: float) -> void:
	_mat.set_shader_parameter("vento_dir", Vector2(direcao.x, direcao.z).normalized())
	_mat.set_shader_parameter("vento_forca", forca)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	if cam == null:
		return
	var c := cam.global_position
	# a grade anda de célula em célula (as touceiras ficam no lugar)
	global_position = Vector3(snappedf(c.x, CELULA), 0.0, snappedf(c.z, CELULA))
	_mat.set_shader_parameter("cam", c)


## Touceira: 7 folhinhas (afinam até a ponta, 3 pedaços cada), em volta
## do centro, inclinadas para fora. COLOR.g = altura na folha (0..1).
static func _touceira() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2491
	for f in 7:
		var ang := TAU * f / 7.0 + rng.randf_range(-0.4, 0.4)
		var fora := Vector3(cos(ang), 0.0, sin(ang))
		var lado := Vector3(-fora.z, 0.0, fora.x)
		var alt := rng.randf_range(0.55, 1.0)
		var incl := rng.randf_range(0.2, 0.5)
		var larg := rng.randf_range(0.035, 0.055)
		var base := fora * rng.randf_range(0.0, 0.12)
		var pts: Array = []
		for k in 4:
			var t := float(k) / 3.0
			var c := base + fora * (incl * t * t) + Vector3(0.0, alt * t, 0.0)
			var w := larg * (1.0 - t * 0.92)
			pts.append([c - lado * w, c + lado * w, t])
		for k in 3:
			var a: Array = pts[k]
			var b: Array = pts[k + 1]
			var quad := [[a[0], a[2]], [a[1], a[2]], [b[1], b[2]], [b[0], b[2]]]
			for idx in [0, 1, 2, 0, 2, 3]:
				var q: Array = quad[idx]
				st.set_color(Color(0.0, float(q[1]), 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(q[0])
	return st.commit()
