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
		_banhistas(rng)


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


# ---------------- D-268: gente na areia ----------------

const BANHISTAS := preload("res://game/vida/shaders/banhistas.gdshader")
const ROUPAS := [Color(0.85, 0.12, 0.15), Color(0.1, 0.25, 0.65), Color(0.1, 0.1, 0.12), Color(0.95, 0.75, 0.1),
	Color(0.1, 0.55, 0.35), Color(0.95, 0.4, 0.6), Color(0.95, 0.5, 0.1), Color(0.3, 0.75, 0.9)]
var n_banhistas := 0


func _caixa_p(st: SurfaceTool, c: Vector3, t: Vector3, peca: float, perna: float, quadril: float, xf := Transform3D.IDENTITY) -> void:
	var h := t * 0.5
	var faces := [[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]
	for fc in faces:
		var n: Vector3 = fc[0]
		var u: Vector3 = fc[1]
		var w: Vector3 = fc[2]
		var o := c + n * h.abs().dot(n.abs())
		var du := u * h.abs().dot(u.abs())
		var dw := w * h.abs().dot(w.abs())
		var pts := [o - du - dw, o + du - dw, o + du + dw, o - du + dw]
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_color(Color(1, 1, 1, peca))   # branco: o shader recebe a cor da instância
			st.set_uv(Vector2(perna, quadril))
			st.set_normal(xf.basis * n)
			st.add_vertex(xf * (pts[i] as Vector3))


## D-360: pedaço do corpo arredondado (o Lucas: "quadrados que nem boneco de
## Minecraft"): uma cápsula de `a` até `b`, raio r0 em `a` e r1 em `b`, com as
## pontas redondas. `achata` aperta a grossura na frente/trás (tronco).
## UV como em _caixa_p (perna, quadril); nos pedaços sem perna, UV.y leva a
## altura do ponto no corpo em pé (o shader acha o peito para o biquíni).
func _capsula_p(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, peca: float, perna: float, quadril: float, xf := Transform3D.IDENTITY, achata := 1.0, lados := 8) -> void:
	var eixo := b - a
	var comp := eixo.length()
	if comp < 1e-5:
		eixo = Vector3.UP
		comp = 0.0
	else:
		eixo /= comp
	var u := eixo.cross(Vector3.FORWARD if absf(eixo.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := eixo.cross(u).normalized()
	# o "achata" vale para a direção z do corpo (frente/trás)
	if absf(w.z) > absf(u.z):
		w *= achata
	else:
		u *= achata
	# anéis: meia esfera em a (2 anéis), o corpo, meia esfera em b (2 anéis)
	var aneis: Array = []   # [centro, raio, direção ao longo do eixo da normal]
	for k in [-1.0, -0.7, 0.0]:
		var ang: float = k * PI * 0.5
		aneis.append([a + eixo * (sin(ang) * r0), cos(ang) * r0, sin(ang)])
	for k in [0.0, 0.7, 1.0]:
		var ang2: float = k * PI * 0.5
		aneis.append([b + eixo * (sin(ang2) * r1), cos(ang2) * r1, sin(ang2)])
	var pts: Array = []
	var nrs: Array = []
	for an in aneis:
		var linha_p: Array = []
		var linha_n: Array = []
		for j in lados:
			var t := TAU * float(j) / lados
			var radial := u * cos(t) + w * sin(t)
			linha_p.append((an[0] as Vector3) + radial * float(an[1]))
			linha_n.append((radial * sqrt(maxf(1.0 - float(an[2]) * float(an[2]), 0.0)) + eixo * float(an[2])).normalized())
		pts.append(linha_p)
		nrs.append(linha_n)
	for r in aneis.size() - 1:
		for j in lados:
			var j2 := (j + 1) % lados
			var quad := [[r, j], [r + 1, j], [r + 1, j2], [r, j], [r + 1, j2], [r, j2]]
			for q in quad:
				var pp: Vector3 = pts[q[0]][q[1]]
				var nn: Vector3 = nrs[q[0]][q[1]]
				st.set_color(Color(1, 1, 1, peca))
				st.set_uv(Vector2(perna, quadril if absf(perna) > 0.5 else pp.y))
				st.set_normal((xf.basis * nn).normalized())
				st.add_vertex(xf * pp)


## Pessoa em pé (frente +z), 1,7 m, arredondada (D-360). xf leva para outra pose.
## Pele: 0,95; o tronco 1,0 (é onde vai a parte de cima do biquíni).
func _corpo(st: SurfaceTool, xf := Transform3D.IDENTITY, pernas := true) -> void:
	var q := 0.86
	if pernas:
		for sx: float in [-1.0, 1.0]:
			_capsula_p(st, Vector3(sx * 0.095, 0.86, 0.0), Vector3(sx * 0.1, 0.09, 0.0), 0.075, 0.045, 0.95, sx, q, xf)
			# o pé, para a frente
			_capsula_p(st, Vector3(sx * 0.1, 0.05, -0.02), Vector3(sx * 0.11, 0.04, 0.12), 0.042, 0.035, 0.95, sx, q, xf)
	# sunga / parte de baixo do biquíni
	_capsula_p(st, Vector3(-0.1, 0.88, 0.0), Vector3(0.1, 0.88, 0.0), 0.115, 0.115, 0.6, 0.0, q, xf, 0.8)
	# tronco: cintura mais fina, peito e ombros mais largos
	_capsula_p(st, Vector3(0.0, 0.96, 0.0), Vector3(0.0, 1.3, 0.0), 0.13, 0.16, 1.0, 0.0, q, xf, 0.7)
	_capsula_p(st, Vector3(-0.13, 1.37, 0.0), Vector3(0.13, 1.37, 0.0), 0.075, 0.075, 1.0, 0.0, q, xf, 0.9)
	# braços (ombro ao pulso) e as mãos
	for sx: float in [-1.0, 1.0]:
		_capsula_p(st, Vector3(sx * 0.2, 1.38, 0.0), Vector3(sx * 0.25, 0.93, 0.02), 0.05, 0.034, 0.95, 0.0, q, xf)
		_capsula_p(st, Vector3(sx * 0.255, 0.9, 0.025), Vector3(sx * 0.26, 0.83, 0.03), 0.036, 0.03, 0.95, 0.0, q, xf)
	# pescoço, cabeça e cabelo (por cima e atrás)
	_capsula_p(st, Vector3(0.0, 1.4, 0.0), Vector3(0.0, 1.5, 0.0), 0.05, 0.05, 0.95, 0.0, q, xf)
	_capsula_p(st, Vector3(0.0, 1.58, 0.005), Vector3(0.0, 1.66, 0.0), 0.1, 0.095, 0.95, 0.0, q, xf, 1.05)
	_capsula_p(st, Vector3(0.0, 1.66, -0.025), Vector3(0.0, 1.69, -0.03), 0.104, 0.09, 0.1, 0.0, q, xf, 1.05)


func _malha_pose(pose: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match pose:
		"em_pe":
			_corpo(st)
		"deitado":
			_caixa_p(st, Vector3(0.0, 0.01, 0.0), Vector3(0.95, 0.02, 1.9), 0.3, 0.0, 0.0)
			# deitado de costas ao longo de z (a cabeça em −z)
			_corpo(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.13, 0.85)))
		"sentado":
			_caixa_p(st, Vector3(0.0, 0.01, 0.2), Vector3(0.95, 0.02, 1.9), 0.3, 0.0, 0.0)
			# pernas esticadas para a frente, o tronco em pé (sem as pernas de pé)
			for sx: float in [-1.0, 1.0]:
				_capsula_p(st, Vector3(sx * 0.1, 0.1, 0.05), Vector3(sx * 0.11, 0.07, 0.85), 0.075, 0.045, 0.95, 0.0, 0.0)
				_capsula_p(st, Vector3(sx * 0.11, 0.09, 0.85), Vector3(sx * 0.11, 0.2, 0.9), 0.04, 0.035, 0.95, 0.0, 0.0)
			_corpo(st, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.72, 0.0)), false)
	return st.commit()


func _banhistas(rng: RandomNumberGenerator) -> void:
	var poses := {"em_pe": [], "deitado": [], "sentado": []}
	var n := 14 if leve else 34
	for k in n:
		var r := rng.randf()
		var pose := "deitado" if r < 0.4 else ("sentado" if r < 0.7 else "em_pe")
		var p := Vector3(rng.randf_range(-140.0, 140.0), 0.02, rng.randf_range(-80.0, -46.0))
		var anda := 0.0
		if pose == "em_pe" and rng.randf() < 0.5:
			anda = rng.randf_range(0.9, 1.4)
			p.z = rng.randf_range(-93.0, -87.0)   # andando na beira
		var giro := rng.randf() * TAU if anda == 0.0 else 0.0
		var roupa: Color = ROUPAS[rng.randi() % ROUPAS.size()]
		var tom := rng.randf()
		(poses[pose] as Array).append([Transform3D(Basis(Vector3.UP, giro), p), roupa, Color(tom, rng.randf(), rng.randf(), anda)])
	for pose in poses:
		var lista: Array = poses[pose]
		if lista.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _malha_pose(pose)
		mm.instance_count = lista.size()
		for i in lista.size():
			var it: Array = lista[i]
			mm.set_instance_transform(i, it[0])
			mm.set_instance_color(i, it[1])
			mm.set_instance_custom_data(i, it[2])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Banhistas_" + String(pose)
		mi.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = BANHISTAS
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-200.0, -1.0, -110.0), Vector3(400.0, 4.0, 80.0))
		add_child(mi)
		n_banhistas += lista.size()
