extends Node3D
## D-128: bairro vivo e florido. Canteiros de flores (beijinhos, orquídeas,
## flores de jardim) na frente das casas, tufos de grama na beira das ruas,
## pássaros em bandos (voam, pousam nos fios), borboletas nos canteiros e
## beija-flores que param nas flores. Leve: flores e grama em MultiMesh
## (uma chamada de desenho para todas), bichos animados só perto da câmera.

const Bairro := preload("res://game/world/bairro.gd")

## cores das flores (beijinho rosa/branco/vermelho, orquídea roxa, amarela,
## laranja, lilás)
const CORES_FLOR := [Color(0.95, 0.35, 0.65), Color(0.98, 0.97, 0.95), Color(0.9, 0.12, 0.18), Color(0.62, 0.25, 0.8),
	Color(1.0, 0.85, 0.15), Color(1.0, 0.5, 0.12), Color(0.78, 0.6, 0.95), Color(0.98, 0.6, 0.75)]

var camera: Camera3D
var _rng := RandomNumberGenerator.new()
var _passaros: Array = []    ## [{n, asas:[a,b], estado, pos, vel, alvo, t, poleiro}]
var _borboletas: Array = []  ## [{n, asas, centro, fase, cor}]
var _beija: Array = []       ## [{n, asas, pos, alvo, t}]
var _canteiros: Array = []   ## centros (Vector3)
var _fios: Array = []        ## [a, b]


func montar(qualidade: String) -> void:
	_rng.seed = 777
	var leve := qualidade == "leve"
	var medio := qualidade == "medio"
	_canteiros.clear()
	for c in Bairro.canteiros:
		_canteiros.append(c[0])
	_flores(leve or medio)
	_grama(leve or medio)
	for f in Bairro.obstaculos.fios:
		_fios.append([f[0], f[1]])
	for b in (4 if leve else (6 if medio else 8)):   # D-137: mais pássaros
		_bando(_rng.randi_range(4, 8))
	var n_borb := 4 if leve else (6 if medio else 10)
	for k in mini(n_borb, _canteiros.size()):
		_borboleta(_canteiros[(k * 7) % _canteiros.size()])
	if not leve:
		for k in mini(3, _canteiros.size()):
			_beija_flor(_canteiros[(k * 11 + 3) % _canteiros.size()])


# ---------------- flores e grama ----------------

func _malha_flor() -> ArrayMesh:
	# flor de 6 pétalas (estrela) com miolo, para cima, dos dois lados
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.055
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 0.5) / 6.0
		var a2 := TAU * (k + 1) / 6.0
		var p0 := Vector3(cos(a0) * r * 0.35, 0.0, sin(a0) * r * 0.35)
		var p1 := Vector3(cos(a1) * r, 0.012, sin(a1) * r)
		var p2 := Vector3(cos(a2) * r * 0.35, 0.0, sin(a2) * r * 0.35)
		for q in [Vector3.ZERO, p0, p1, Vector3.ZERO, p1, p2]:
			st.set_color(Color(1, 1, 1))
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 1) / 6.0
		for q in [Vector3(0.0, 0.006, 0.0), Vector3(cos(a0) * 0.014, 0.006, sin(a0) * 0.014), Vector3(cos(a1) * 0.014, 0.006, sin(a1) * 0.014)]:
			st.set_color(Color(1.0, 0.85, 0.3))
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	return st.commit()


func _malha_tufo(altura: float, largura: float) -> ArrayMesh:
	# D-262: touceira de 7 folhas finas, cada uma inclinada para fora e de um
	# tamanho (eram 3 lâminas largas, que de perto pareciam cones verdes);
	# base escura, ponta mais clara e amarelada. Um triângulo por folha.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 262
	var folhas := 7
	for k in folhas:
		var a := TAU * (float(k) + r.randf_range(-0.3, 0.3)) / folhas
		var fora := Vector3(cos(a), 0.0, sin(a))
		var lado := Vector3(-sin(a), 0.0, cos(a))
		var h := altura * r.randf_range(0.6, 1.15)
		var base := fora * largura * r.randf_range(0.05, 0.25)
		var meia := largura * r.randf_range(0.07, 0.11)
		var ponta := base + fora * h * r.randf_range(0.35, 0.7) + Vector3(0.0, h, 0.0)
		var n := lado.cross(ponta - base).normalized()
		if n.y < 0.0:
			n = -n
		var escuro := Color(0.42, 0.5, 0.38)
		var claro := Color(1.0, 1.0, 0.82).lerp(Color(1, 1, 1), r.randf())
		for q in [[base - lado * meia, escuro], [base + lado * meia, escuro], [ponta, claro]]:
			st.set_color(q[1])
			st.set_normal(n.lerp(Vector3.UP, 0.5).normalized())
			st.add_vertex(q[0])
	return st.commit()


func _mm(malha: Mesh, cores: bool, mat: Material, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cores
	mm.mesh = malha
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## D-227: grama e flores em pedaços de 32 m (cada um com o seu lugar): o
## que está fora da tela ou longe (tufinho de 30 cm a 60 m nem aparece) não
## é desenhado. Antes era um bloco só do bairro inteiro, desenhado sempre
## (o maior peso de triângulos do celular, junto com as plantas).
## D-233: 32 → 64 m: com 32 m eram ~90 desenhos por quadro só de grama e
## flores (3 camadas × ~25 pedaços à vista); 64 m dá ~1/3 disso e quase os
## mesmos triângulos (o alcance de cada pedaço ficou mais justo)
const PEDACO := 64.0


func _mm_em_pedacos(malha: Mesh, cores: bool, mat: Material, itens: Array, alcance: float) -> void:
	var grupos := {}
	for it in itens:
		var t: Transform3D = it[0]
		var chave := Vector2i(floori(t.origin.x / PEDACO), floori(t.origin.z / PEDACO))
		if not grupos.has(chave):
			grupos[chave] = []
		grupos[chave].append(it)
	for chave in grupos:
		var lista: Array = grupos[chave]
		var centro := Vector3((chave.x + 0.5) * PEDACO, 0.0, (chave.y + 0.5) * PEDACO)
		var mi := _mm(malha, cores, mat, lista.size())
		mi.position = centro
		mi.visibility_range_end = alcance + PEDACO * 0.45
		mi.visibility_range_end_margin = 6.0
		for i in lista.size():
			var t: Transform3D = lista[i][0]
			mi.multimesh.set_instance_transform(i, Transform3D(t.basis, t.origin - centro))
			if cores:
				mi.multimesh.set_instance_color(i, lista[i][1])


func _flores(leve: bool) -> void:
	var por_canteiro := 24 if leve else 50   # D-138: mais flores
	var lista: Array = []
	# D-138: flores do mato espalhadas nos terrenos (em moitinhas de 3 a 7)
	for k in (90 if leve else 200):
		var c0 := Vector3(_rng.randf_range(-100.0, 108.0), 0.0, _rng.randf_range(-118.0, 68.0))
		if Bairro._na_rua(c0.x, c0.z, 1.0, 1.0) or (Bairro.solidos != null and Bairro.solidos.dentro_de_algo(c0, 0.6, 0.3)):
			continue
		if Bairro.no_campo and Bairro._no_campo(c0.x, c0.z, 1.0, 1.0):
			continue   # D-181: o gramado do campo fica limpo
		if Bairro.esta_na_praia() and c0.z < -19.0:
			continue   # D-257: flor do mato não nasce no calçadão nem na areia
		var cor_m: Color = CORES_FLOR[_rng.randi() % CORES_FLOR.size()]
		for j in _rng.randi_range(3, 7):
			lista.append([c0 + Vector3(_rng.randf_range(-0.6, 0.6), 0.0, _rng.randf_range(-0.6, 0.6)), cor_m, _rng.randf_range(0.14, 0.3)])
	for c in Bairro.canteiros:
		var centro: Vector3 = c[0]
		var tam: Vector2 = c[1]
		var paleta := [CORES_FLOR[_rng.randi() % CORES_FLOR.size()], CORES_FLOR[_rng.randi() % CORES_FLOR.size()]]
		var n := int(por_canteiro * clampf(tam.x * tam.y / 1.5, 0.4, 1.5))
		for k in n:
			var p := centro + Vector3(_rng.randf_range(-0.5, 0.5) * tam.x, 0.0, _rng.randf_range(-0.5, 0.5) * tam.y)
			lista.append([p, paleta[k % 2], _rng.randf_range(0.18, 0.42)])
	lista = lista.filter(func(e): return _no_chao(e[0]))   # D-152
	for e in lista:
		var q: Vector3 = e[0]
		e[0] = Vector3(q.x, Bairro.chao_y(q.x, q.z), q.z)
	if lista.is_empty():
		return
	var mat_flor := StandardMaterial3D.new()
	mat_flor.vertex_color_use_as_albedo = true
	mat_flor.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_flor.roughness = 0.8
	var mat_caule := StandardMaterial3D.new()
	mat_caule.albedo_color = Color(0.22, 0.48, 0.18)
	mat_caule.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_caule.roughness = 0.9
	var it_flor: Array = []
	var it_caule: Array = []
	for i in lista.size():
		var p: Vector3 = lista[i][0]
		var h: float = lista[i][2]
		var giro := Basis(Vector3.UP, _rng.randf() * TAU)
		it_flor.append([Transform3D(giro * Basis(Vector3.RIGHT, _rng.randf_range(-0.25, 0.25)), p + Vector3(0.0, h, 0.0)), lista[i][1]])
		it_caule.append([Transform3D(giro.scaled(Vector3(1.0, h * 0.9, 1.0)), p), Color.WHITE])
	var alcance := 55.0 if Bairro.celular else 110.0
	_mm_em_pedacos(_malha_flor(), true, mat_flor, it_flor, alcance)
	_mm_em_pedacos(_malha_tufo(1.0, 0.16), false, mat_caule, it_caule, alcance)


## D-152: só onde tem chão do mapa (no morro, dentro da comunidade).
func _no_chao(p: Vector3) -> bool:
	return not Bairro.no_morro or Bairro.MORRO_PLATO.grow(-1.0).has_point(Vector2(p.x, p.z))


func _grama(leve: bool) -> void:
	var pontos: Array = []
	var por_rua := 220 if leve else 480   # D-138: mais grama
	# D-138: tufos de grama nos terrenos (fora da rua e das casas), em manchas
	for k in (260 if leve else 600):
		var c0 := Vector3(_rng.randf_range(-100.0, 108.0), 0.0, _rng.randf_range(-118.0, 68.0))
		if Bairro._na_rua(c0.x, c0.z, 1.0, 1.0):
			continue
		if Bairro.no_campo and Bairro._no_campo(c0.x, c0.z, 2.0, 2.0):
			continue   # D-181
		if Bairro.esta_na_praia() and c0.z < -19.0:
			continue   # D-257: tufo de grama não nasce no calçadão nem na areia
		for j in _rng.randi_range(3, 8):
			var q := c0 + Vector3(_rng.randf_range(-1.5, 1.5), 0.0, _rng.randf_range(-1.5, 1.5))
			if Bairro.solidos != null and Bairro.solidos.dentro_de_algo(q, 0.15, 0.3):
				continue
			pontos.append(q)
	for r in Bairro._ruas:
		var rv: Vector4 = r
		var ao_longo_x := rv.x < -500.0
		for k in por_rua:
			var t := _rng.randf_range(-100.0, 110.0) if ao_longo_x else _rng.randf_range(-120.0, 70.0)
			var lado := _rng.randf() < 0.5
			var d := _rng.randf_range(1.75, 2.25)   # entre a calçada e as casas
			var p := Vector3(t, 0.0, (rv.z - d) if lado else (rv.w + d)) if ao_longo_x else Vector3((rv.x - d) if lado else (rv.y + d), 0.0, t)
			if Bairro.esta_na_praia() and p.z < -19.0:
				continue   # D-257
			if Bairro.solidos != null and Bairro.solidos.dentro_de_algo(p, 0.15, 0.3):
				continue
			pontos.append(p)
	# D-152: no morro a grama fica no chão da encosta (antes, na beira do
	# morro, ficava no ar em y = 0) e há bem menos (é comunidade)
	var no_chao: Array = []
	for q in pontos:
		var v: Vector3 = q
		if _no_chao(v) and (not Bairro.no_morro or _rng.randf() < 0.4):
			no_chao.append(Vector3(v.x, Bairro.chao_y(v.x, v.z), v.z))
	pontos = no_chao
	if pontos.is_empty():
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.36, 0.55, 0.22)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	var itens: Array = []
	for i in pontos.size():
		var s := _rng.randf_range(0.6, 1.3)
		itens.append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.7, 1.3), s)), pontos[i]), Color.WHITE])
	_mm_em_pedacos(_malha_tufo(0.32, 0.3), false, mat, itens, 45.0 if Bairro.celular else 90.0)


# ---------------- bichos ----------------

## D-233: cada bicho são 3 desenhos (corpo e duas asas); com ~50 pássaros,
## 10 borboletas e 3 beija-flores eram até ~190 desenhos por quadro, quase
## todos de bichos de 5 a 16 cm longe demais para aparecer (menos de um ponto
## na tela). Agora cada um só é desenhado até `alcance` metros da câmera.
func _asa(pai: Node3D, lado: float, tam: Vector2, cor: Color, alcance := 45.0) -> Node3D:
	var piv := Node3D.new()
	pai.add_child(piv)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	mi.material_override = m
	mi.rotation.x = -PI * 0.5
	mi.position = Vector3(lado * tam.x * 0.5, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = alcance
	mi.visibility_range_end_margin = 4.0
	piv.add_child(mi)
	return piv


func _bicho(corpo_cor: Color, corpo_tam: Vector3, alcance := 45.0) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = corpo_tam.x
	c.height = corpo_tam.z
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = corpo_cor
	mi.material_override = m
	mi.rotation.x = PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = alcance
	mi.visibility_range_end_margin = 4.0
	n.add_child(mi)
	return n


const ALCANCE_PASSARO := 45.0     ## m (pássaro de 16 cm)
const ALCANCE_BORBOLETA := 18.0   ## m (borboleta de 5 cm)
const ALCANCE_BEIJA_FLOR := 24.0  ## m


func _bando(n: int) -> void:
	var centro := Vector3(_rng.randf_range(-60.0, 60.0), _rng.randf_range(18.0, 32.0), _rng.randf_range(-60.0, 20.0))
	var cor: Color = [Color(0.12, 0.12, 0.13), Color(0.45, 0.35, 0.25), Color(0.3, 0.3, 0.33)][_rng.randi() % 3]
	var vel := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized() * 7.0
	for k in n:
		var b := _passaro_corpo(cor)
		var asas := [_passaro_asa(b, -1.0, cor), _passaro_asa(b, 1.0, cor)]
		b.position = centro + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-2.0, 2.0))
		_passaros.append({"n": b, "asas": asas, "estado": "voa", "vel": vel, "fase": _rng.randf() * TAU,
			"t": _rng.randf_range(15.0, 40.0), "alvo": Vector3.INF, "lider": k == 0, "bando": _passaros.size() - k if k > 0 else _passaros.size()})


## D-255: pássaro com forma de pássaro (antes uma cápsula e duas asas
## retangulares): corpo afinando com cabeça e bico amarelo, rabo em forquilha
## e asas pontudas jogadas para trás, como as de andorinha. As mesmas peças
## (corpo e duas asas) e o mesmo alcance; as malhas são feitas uma vez.
var _malha_corpo_passaro: ArrayMesh
var _malha_asa_passaro: ArrayMesh
var _mats_passaro := {}


func _mat_passaro(cor: Color) -> StandardMaterial3D:
	var k := cor.to_html()
	if not _mats_passaro.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.75
		_mats_passaro[k] = m
	return _mats_passaro[k]


func _passaro_corpo(cor: Color) -> Node3D:
	if _malha_corpo_passaro == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# corpo: anéis ao longo de z (frente em -z), grosso no peito e fino no rabo
		var perfil := [[-0.085, 0.0], [-0.075, 0.018], [-0.055, 0.024], [-0.03, 0.028], [0.0, 0.03], [0.035, 0.024], [0.07, 0.014], [0.09, 0.006]]
		var lados := 8
		var branco := Color(1, 1, 1)
		for i in perfil.size() - 1:
			var z0 := float(perfil[i][0])
			var r0 := float(perfil[i][1])
			var z1 := float(perfil[i + 1][0])
			var r1 := float(perfil[i + 1][1])
			for j in lados:
				var a0 := TAU * j / lados
				var a1 := TAU * (j + 1) / lados
				var p00 := Vector3(cos(a0) * r0, sin(a0) * r0 * 0.9, z0)
				var p01 := Vector3(cos(a1) * r0, sin(a1) * r0 * 0.9, z0)
				var p10 := Vector3(cos(a0) * r1, sin(a0) * r1 * 0.9, z1)
				var p11 := Vector3(cos(a1) * r1, sin(a1) * r1 * 0.9, z1)
				# barriga um pouco mais clara
				var c0 := branco if sin(a0) > -0.3 else Color(1.35, 1.3, 1.2)
				for v in [[p00, c0], [p10, c0], [p11, c0], [p00, c0], [p11, c0], [p01, c0]]:
					st.set_color(v[1])
					st.set_normal(Vector3((v[0] as Vector3).x, (v[0] as Vector3).y, 0.0).normalized())
					st.add_vertex(v[0])
		# bico
		var bico := Color(1.6, 1.3, 0.3)
		var pb := Vector3(0.0, -0.002, -0.115)
		for j in 4:
			var a0 := TAU * j / 4.0
			var a1 := TAU * (j + 1) / 4.0
			st.set_color(bico)
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(Vector3(cos(a0) * 0.007, sin(a0) * 0.006, -0.083))
			st.add_vertex(pb)
			st.add_vertex(Vector3(cos(a1) * 0.007, sin(a1) * 0.006, -0.083))
		# rabo em forquilha
		st.set_color(branco)
		st.set_normal(Vector3.UP)
		for v in [Vector3(-0.012, 0.0, 0.08), Vector3(0.012, 0.0, 0.08), Vector3(-0.045, 0.0, 0.17),
				Vector3(0.012, 0.0, 0.08), Vector3(0.045, 0.0, 0.17), Vector3(0.0, 0.0, 0.12),
				Vector3(-0.012, 0.0, 0.08), Vector3(0.0, 0.0, 0.12), Vector3(0.012, 0.0, 0.08)]:
			st.add_vertex(v)
		_malha_corpo_passaro = st.commit()
	var n := Node3D.new()
	add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = _malha_corpo_passaro
	mi.material_override = _mat_passaro(cor)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = ALCANCE_PASSARO
	mi.visibility_range_end_margin = 4.0
	n.add_child(mi)
	return n


func _passaro_asa(pai: Node3D, lado: float, cor: Color) -> Node3D:
	if _malha_asa_passaro == null:
		# asa direita (x para fora): a raiz larga e a ponta fina, para trás
		var pts := [Vector3(0.0, 0.0, -0.03), Vector3(0.07, 0.0, -0.028), Vector3(0.15, 0.0, 0.0), Vector3(0.21, 0.0, 0.05),
			Vector3(0.12, 0.0, 0.03), Vector3(0.05, 0.0, 0.035), Vector3(0.0, 0.0, 0.035)]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		for i in range(1, pts.size() - 1):
			var t := float(i) / pts.size()
			st.set_color(Color(1, 1, 1).darkened(0.25 * t))
			st.add_vertex(pts[0])
			st.add_vertex(pts[i])
			st.add_vertex(pts[i + 1])
		_malha_asa_passaro = st.commit()
	var piv := Node3D.new()
	piv.position = Vector3(lado * 0.012, 0.012, -0.01)
	pai.add_child(piv)
	var mi := MeshInstance3D.new()
	mi.mesh = _malha_asa_passaro
	mi.material_override = _mat_passaro(cor)
	mi.scale = Vector3(lado, 1.0, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = ALCANCE_PASSARO
	mi.visibility_range_end_margin = 4.0
	piv.add_child(mi)
	return piv


func _borboleta(centro: Vector3) -> void:
	var cor: Color = [Color(1.0, 0.65, 0.1), Color(0.95, 0.95, 0.4), Color(0.3, 0.55, 1.0), Color(1.0, 1.0, 1.0)][_rng.randi() % 4]
	var b := _bicho(Color(0.1, 0.08, 0.06), Vector3(0.008, 0.0, 0.04), ALCANCE_BORBOLETA)
	var asas := [_asa(b, -1.0, Vector2(0.05, 0.06), cor, ALCANCE_BORBOLETA), _asa(b, 1.0, Vector2(0.05, 0.06), cor, ALCANCE_BORBOLETA)]
	b.position = centro + Vector3(0.0, 0.6, 0.0)
	_borboletas.append({"n": b, "asas": asas, "centro": centro, "fase": _rng.randf() * 100.0})


func _beija_flor(centro: Vector3) -> void:
	var b := _bicho(Color(0.1, 0.45, 0.3), Vector3(0.015, 0.0, 0.09), ALCANCE_BEIJA_FLOR)
	var asas := [_asa(b, -1.0, Vector2(0.07, 0.025), Color(0.25, 0.3, 0.28), ALCANCE_BEIJA_FLOR), _asa(b, 1.0, Vector2(0.07, 0.025), Color(0.25, 0.3, 0.28), ALCANCE_BEIJA_FLOR)]
	b.position = centro + Vector3(0.0, 0.8, 0.0)
	_beija.append({"n": b, "asas": asas, "alvo": centro, "t": 0.0, "parado": 0.0})


var custo_us := 0   ## D-137: tempo gasto (para a linha de desempenho)


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cam := camera.global_position if camera != null else Vector3.ZERO
	var tempo := Time.get_ticks_msec() / 1000.0
	_voar_passaros(delta, cam, tempo)
	for b in _borboletas:
		var d: Dictionary = b
		var n: Node3D = d["n"]
		var perto := n.global_position.distance_to(cam) < 45.0
		n.visible = perto
		if not perto:
			continue
		d["fase"] = float(d["fase"]) + delta
		var f: float = d["fase"]
		var c: Vector3 = d["centro"]
		# voo de borboleta: sobe e desce aos trancos, sem caminho fixo
		var alvo := c + Vector3(sin(f * 0.53) * 1.3 + sin(f * 1.7) * 0.3, 0.55 + sin(f * 0.9) * 0.35 + absf(sin(f * 2.9)) * 0.15, cos(f * 0.41) * 1.2 + sin(f * 1.3) * 0.3)
		var dir := alvo - n.position
		n.position = n.position.lerp(alvo, 1.0 - exp(-2.0 * delta))
		if dir.length() > 0.01:
			n.rotation.y = atan2(-dir.x, -dir.z)
		var bat := sin(tempo * 26.0 + f) * 1.1
		(d["asas"][0] as Node3D).rotation.z = bat
		(d["asas"][1] as Node3D).rotation.z = -bat
	for b in _beija:
		var d: Dictionary = b
		var n: Node3D = d["n"]
		var perto := n.global_position.distance_to(cam) < 45.0
		n.visible = perto
		if not perto:
			continue
		d["t"] = float(d["t"]) - delta
		if float(d["t"]) <= 0.0:
			# vai para outra flor perto e para nela um pouco
			var base: Vector3 = d["alvo"]
			var outro: Vector3 = base
			for k in 6:
				var cand: Vector3 = _canteiros[_rng.randi() % _canteiros.size()]
				if cand.distance_to(base) < 14.0:
					outro = cand
					break
			d["destino"] = outro + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.3, 0.55), _rng.randf_range(-0.4, 0.4))
			d["t"] = _rng.randf_range(2.5, 5.0)
		var destino: Vector3 = d.get("destino", n.position)
		var falta := destino - n.position
		n.position += falta.limit_length(6.0 * delta)
		if falta.length() > 0.05:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-falta.x, -falta.z), 1.0 - exp(-10.0 * delta))
		n.position.y += sin(tempo * 7.0) * 0.002
		var bat := sin(tempo * 60.0) * 1.2
		(d["asas"][0] as Node3D).rotation.z = bat
		(d["asas"][1] as Node3D).rotation.z = -bat
	custo_us += Time.get_ticks_usec() - t0


func _voar_passaros(dt: float, cam: Vector3, tempo: float) -> void:
	for p in _passaros:
		var d: Dictionary = p
		var n: Node3D = d["n"]
		d["t"] = float(d["t"]) - dt
		match String(d["estado"]):
			"voa":
				var vel: Vector3 = d["vel"]
				# vira devagar, sobe e desce; fica dentro do bairro
				vel = vel.rotated(Vector3.UP, sin(tempo * 0.21 + float(d["fase"])) * 0.35 * dt)
				var volta := Vector3(-n.position.x, 0.0, -20.0 - n.position.z) * 0.002
				vel += volta
				vel.y = (24.0 + sin(tempo * 0.13 + float(d["fase"])) * 6.0 - n.position.y) * 0.3
				vel = vel.normalized() * 7.0 if vel.length() > 0.1 else Vector3(7, 0, 0)
				d["vel"] = vel
				n.position += vel * dt
				if float(d["t"]) <= 0.0 and not _fios.is_empty():
					var f: Array = _fios[_rng.randi() % _fios.size()]
					d["alvo"] = (f[0] as Vector3).lerp(f[1], _rng.randf_range(0.15, 0.85)) + Vector3(0.0, 0.06, 0.0)
					d["estado"] = "desce"
			"desce":
				var alvo: Vector3 = d["alvo"]
				var falta := alvo - n.position
				if falta.length() < 0.15:
					n.position = alvo
					d["estado"] = "pousado"
					d["t"] = _rng.randf_range(6.0, 16.0)
				else:
					d["vel"] = falta.normalized() * minf(7.0, falta.length() * 2.0 + 1.0)
					n.position += (d["vel"] as Vector3) * dt
			"pousado":
				if float(d["t"]) <= 0.0 or n.position.distance_to(cam) < 3.0:
					d["estado"] = "voa"
					d["vel"] = Vector3(_rng.randf_range(-1, 1), 0.6, _rng.randf_range(-1, 1)).normalized() * 7.0
					d["t"] = _rng.randf_range(20.0, 45.0)
		var v: Vector3 = d["vel"]
		if String(d["estado"]) != "pousado" and Vector2(v.x, v.z).length() > 0.1:
			n.rotation.y = atan2(-v.x, -v.z)
		var longe := n.global_position.distance_to(cam) > 140.0
		n.visible = not longe
		if longe:
			continue
		var bat := 0.0 if String(d["estado"]) == "pousado" else sin(tempo * 13.0 + float(d["fase"])) * 0.9
		(d["asas"][0] as Node3D).rotation.z = bat
		(d["asas"][1] as Node3D).rotation.z = -bat
