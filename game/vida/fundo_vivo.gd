extends Node3D
## D-267: vida no fundo, toda animada na placa de vídeo (custo de processador
## zero): urubus rodando nas térmicas lá no alto, bandos cruzando o céu, e na
## Praia gaivotas na beira e barcos balançando no mar. Cada grupo é UM desenho
## (MultiMesh). Longe da câmera de propósito: não se mistura com os pássaros
## de perto (natureza.gd), que pousam nos fios.

const SHADER := preload("res://game/vida/shaders/fundo_vivo.gdshader")

var praia := false
var leve := false
var n_passaros := 0   ## para os testes e o diagnóstico


func montar(qualidade: String, mapa: String) -> void:
	praia = mapa == "praia"
	leve = qualidade == "leve"
	var rng := RandomNumberGenerator.new()
	rng.seed = 2671
	var itens: Array = []   # [centro, custom, escala]
	# urubus nas térmicas: 3 rodas (2 no Leve), de 5 a 7, entre 70 e 130 m
	for k in (2 if leve else 3):
		var c := Vector3(rng.randf_range(-260.0, 260.0), rng.randf_range(70.0, 130.0), rng.randf_range(-320.0, 60.0))
		var sentido := 1.0 if rng.randf() < 0.5 else -1.0
		for i in rng.randi_range(5, 7):
			var raio := rng.randf_range(14.0, 30.0)
			var cc := c + Vector3(0.0, rng.randf_range(-10.0, 12.0), 0.0)
			itens.append([cc, Color(raio, sentido * rng.randf_range(0.18, 0.26), rng.randf() * TAU, 0.15), 1.0, "escuro"])
	# bandos cruzando o céu em V (pássaros menores, batendo mais)
	for k in (2 if leve else 4):
		var rumo := rng.randf() * TAU
		var c := Vector3(rng.randf_range(-150.0, 150.0), rng.randf_range(35.0, 60.0), rng.randf_range(-250.0, 0.0))
		var vel := rng.randf_range(9.0, 13.0)
		var fase := rng.randf()
		var n := rng.randi_range(6, 11)
		var frente := Vector3(cos(rumo), 0.0, sin(rumo))
		var lado := Vector3(-frente.z, 0.0, frente.x)
		for i in n:
			var fila := (i + 1) / 2
			var s := -1.0 if i % 2 == 0 else 1.0
			var off := lado * s * fila * 2.2 - frente * fila * 1.8 + Vector3(0.0, rng.randf_range(-0.4, 0.4), 0.0)
			itens.append([c + off, Color(rumo, vel, fase, 1.75), 0.55, "escuro"])
	if praia:
		# gaivotas rodando devagar sobre a beira (z da beira: -95)
		for k in (1 if leve else 2):
			var c := Vector3(rng.randf_range(-120.0, 120.0), rng.randf_range(16.0, 26.0), rng.randf_range(-110.0, -90.0))
			for i in rng.randi_range(4, 6):
				itens.append([c + Vector3(rng.randf_range(-8.0, 8.0), rng.randf_range(-3.0, 3.0), rng.randf_range(-6.0, 6.0)),
					Color(rng.randf_range(8.0, 16.0), (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(0.25, 0.4), rng.randf() * TAU, 0.6), 0.7, "branco"])
	_grupo(itens, Color(0.09, 0.08, 0.08), "UrubusEBandos", func(it: Array) -> bool: return String(it[3]) == "escuro")
	if praia:
		_grupo(itens, Color(0.92, 0.92, 0.9), "Gaivotas", func(it: Array) -> bool: return String(it[3]) == "branco")
		_barcos(rng)


## Um MultiMesh com os pássaros que passam no filtro (todos na mesma cor).
func _grupo(itens: Array, cor: Color, nome: String, filtro: Callable) -> void:
	var sel := itens.filter(filtro)
	if sel.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _malha_passaro()
	mm.instance_count = sel.size()
	for i in sel.size():
		var it: Array = sel[i]
		var e := float(it[2])
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * e), it[0]))
		mm.set_instance_custom_data(i, it[1])
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("cor", cor)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# eles andam no shader: a caixa cobre o céu inteiro do mapa
	mi.custom_aabb = AABB(Vector3(-800.0, -20.0, -900.0), Vector3(1600.0, 220.0, 1600.0))
	add_child(mi)
	n_passaros += sel.size()


## Pássaro de longe: corpo (losango) e duas asas pontudas, 4 triângulos.
## Envergadura de ~1,6 m (urubu); a escala da instância muda o tamanho.
func _malha_passaro() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, pa: float, pb: float, pc: float) -> void:
		for par in [[a, pa], [b, pb], [c, pc]]:
			st.set_color(Color(float(par[1]), 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(par[0])
	# corpo (z para a frente)
	tri.call(Vector3(0, 0, 0.45), Vector3(0.09, 0, 0.0), Vector3(0, 0, -0.5), 0.0, 0.0, 0.0)
	tri.call(Vector3(0, 0, 0.45), Vector3(0, 0, -0.5), Vector3(-0.09, 0, 0.0), 0.0, 0.0, 0.0)
	# asas: da raiz (0) à ponta (1), um pouco para trás
	for s: float in [-1.0, 1.0]:
		tri.call(Vector3(s * 0.08, 0, 0.18), Vector3(s * 0.8, 0, -0.18), Vector3(s * 0.08, 0, -0.14), 0.0, 1.0, 0.0)
	return st.commit()


## Barcos ao longe no mar da Praia: casco e vela, balançando no shader da
## própria malha (sem script por quadro).
func _barcos(rng: RandomNumberGenerator) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float f = o.x * 0.13 + o.z * 0.07;
	float balanco = sin(TIME * 0.9 + f) * 0.06;
	float arfa = sin(TIME * 0.7 + f * 1.3) * 0.05;
	float y = VERTEX.y;
	VERTEX.x += y * balanco;
	VERTEX.z += y * arfa;
	VERTEX.y += sin(TIME * 0.8 + f) * 0.12;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.7;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var cores_casco := [Color(0.95, 0.95, 0.93), Color(0.15, 0.3, 0.6), Color(0.7, 0.15, 0.12), Color(0.95, 0.8, 0.2)]
	for k in (2 if leve else 5):
		var pos := Vector3(rng.randf_range(-300.0, 300.0), 0.05, rng.randf_range(-420.0, -180.0))
		var m := MeshInstance3D.new()
		m.name = "Barco%d" % k
		m.mesh = _malha_barco(cores_casco[k % cores_casco.size()], rng.randf() < 0.6)
		m.material_override = mat
		m.position = pos
		m.rotation.y = rng.randf() * TAU
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func _malha_barco(casco: Color, vela: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var q := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
		st.set_color(cor)
		var n := (b - a).cross(c - a).normalized()
		st.set_normal(n)
		for p in [a, b, c, a, c, d]:
			st.add_vertex(p)
	var L := 7.0
	var W := 2.2
	var H := 1.1
	# casco: fundo em V, proa fina
	var p0 := Vector3(0, -0.3, L * 0.5)    # proa
	var bl := Vector3(-W * 0.5, H, -L * 0.5)
	var br := Vector3(W * 0.5, H, -L * 0.5)
	var ml := Vector3(-W * 0.5, H, 0.0)
	var mr := Vector3(W * 0.5, H, 0.0)
	var kl := Vector3(0, -0.2, -L * 0.5)
	var km := Vector3(0, -0.4, 0.0)
	q.call(kl, bl, ml, km, casco)
	q.call(km, mr, br, kl, casco)
	q.call(km, ml, Vector3(0, H + 0.2, L * 0.5), p0, casco)
	q.call(p0, Vector3(0, H + 0.2, L * 0.5), mr, km, casco)
	q.call(bl, br, br + Vector3(0, -0.6, 0), bl + Vector3(0, -0.6, 0), casco.darkened(0.2))
	# convés
	var conves := Color(0.62, 0.45, 0.3)
	q.call(bl, ml, mr, br, conves)
	q.call(ml, Vector3(0, H + 0.2, L * 0.5), Vector3(0, H + 0.2, L * 0.5), mr, conves)
	if vela:
		var m0 := Vector3(0, H, 0.4)
		q.call(m0, m0 + Vector3(0, 7.5, 0), m0 + Vector3(0.0, 7.0, -0.1), m0 + Vector3(0, 1.0, -3.0), Color(0.97, 0.96, 0.92))
		q.call(m0 + Vector3(0, 0.0, 0.0), m0 + Vector3(0.04, 7.6, 0.0), m0 + Vector3(0.04, 7.6, 0.06), m0 + Vector3(0.0, 0.0, 0.06), Color(0.5, 0.45, 0.4))
	else:
		# barco de pesca: cabine
		var c0 := Vector3(0, H, -0.8)
		for s: float in [-1.0, 1.0]:
			q.call(c0 + Vector3(s * 0.7, 0, -1.0), c0 + Vector3(s * 0.7, 1.4, -1.0), c0 + Vector3(s * 0.7, 1.4, 1.0), c0 + Vector3(s * 0.7, 0, 1.0), Color(0.95, 0.95, 0.93))
			q.call(c0 + Vector3(-0.7, 0, s * 1.0), c0 + Vector3(-0.7, 1.4, s * 1.0), c0 + Vector3(0.7, 1.4, s * 1.0), c0 + Vector3(0.7, 0, s * 1.0), Color(0.95, 0.95, 0.93))
		q.call(c0 + Vector3(-0.8, 1.4, -1.1), c0 + Vector3(0.8, 1.4, -1.1), c0 + Vector3(0.8, 1.4, 1.1), c0 + Vector3(-0.8, 1.4, 1.1), casco)
	return st.commit()
