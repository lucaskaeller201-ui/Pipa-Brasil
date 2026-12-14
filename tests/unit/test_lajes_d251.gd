extends "res://tests/test_case.gd"
## D-251: "algumas casas ficaram com as lajes transparentes: em cima da laje
## você vê a grama". Para cada laje onde se anda (o alto de um sólido largo,
## acima de 2,5 m), confere que existe um piso desenhado (um triângulo virado
## para cima, de um material que não é transparente) logo ali, na altura
## em que se pisa.

const Bairro := preload("res://game/world/bairro.gd")
const CEL := 2.0


class Grade:
	var cel := {}   ## Vector2i -> Array de [a, b, c] (triângulos virados para cima)

	var dois_lados := false

	func add(a: Vector3, b: Vector3, c: Vector3) -> void:
		var mn := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
		var mx := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
		for gx in range(floori(mn.x / CEL), floori(mx.x / CEL) + 1):
			for gz in range(floori(mn.y / CEL), floori(mx.y / CEL) + 1):
				var k := Vector2i(gx, gz)
				if not cel.has(k):
					cel[k] = []
				(cel[k] as Array).append([a, b, c, dois_lados])

	## Alturas dos pisos desenhados que cobrem (x, z).
	func alturas(x: float, z: float) -> Array:
		var out: Array = []
		var k := Vector2i(floori(x / CEL), floori(z / CEL))
		for t in cel.get(k, []):
			var a: Vector3 = t[0]
			var b: Vector3 = t[1]
			var c: Vector3 = t[2]
			var p := Vector2(x, z)
			var a2 := Vector2(a.x, a.z)
			var b2 := Vector2(b.x, b.z)
			var c2 := Vector2(c.x, c.z)
			var den := (b2.y - c2.y) * (a2.x - c2.x) + (c2.x - b2.x) * (a2.y - c2.y)
			if absf(den) < 1e-9:
				continue
			var l1 := ((b2.y - c2.y) * (p.x - c2.x) + (c2.x - b2.x) * (p.y - c2.y)) / den
			var l2 := ((c2.y - a2.y) * (p.x - c2.x) + (a2.x - c2.x) * (p.y - c2.y)) / den
			var l3 := 1.0 - l1 - l2
			if l1 < -1e-4 or l2 < -1e-4 or l3 < -1e-4:
				continue
			out.append([l1 * a.y + l2 * b.y + l3 * c.y, signf((b - a).cross(c - a).y), t.size() > 3 and bool(t[3])])
		return out


static func _transparente(m: Material) -> bool:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		if sh != null:
			var code := sh.code
			return code.contains("ALPHA") or code.contains("blend_") or code.contains("discard")
	return false


static func _dois_lados(m: Material) -> bool:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		return (m as ShaderMaterial).shader.code.contains("cull_disabled")
	return false


func _grade_de(raiz: Node3D) -> Grade:
	var g := Grade.new()
	for no in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var tr := mi.global_transform
		for sf in mi.mesh.get_surface_count():
			var mat: Material = mi.material_override if mi.material_override != null else mi.get_active_material(sf)
			if _transparente(mat):
				continue
			g.dois_lados = _dois_lados(mat)
			var arr := mi.mesh.surface_get_arrays(sf)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var n := (idx as PackedInt32Array).size() if idx != null else v.size()
			for i in range(0, n - 2, 3):
				var a := tr * v[idx[i] if idx != null else i]
				var b := tr * v[idx[i + 1] if idx != null else i + 1]
				var c := tr * v[idx[i + 2] if idx != null else i + 2]
				var nn := (b - a).cross(c - a)
				if nn.length_squared() < 1e-10:
					continue
				# virado para cima (a cara de cima de uma caixa); o sentido não
				# importa aqui: o renderizador desenha a face da frente pelos dois
				# lados só com cull_disabled, então conferimos o sentido à parte
				if absf(nn.normalized().y) < 0.9:
					continue
				g.add(a, b, c)
	return g


var sentido := 0.0   ## o sinal de (b-a)×(c-a).y das faces de cima das caixas que se vê de cima


func _conferir(mapa: String) -> Array:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 6, 7, mapa)
	var g := _grade_de(raiz)
	var m: MundoSolido = Bairro.solidos
	# o sentido da face de cima de uma caixa comum do Godot (BoxMesh), que se vê de cima
	var bm := BoxMesh.new()
	var av: PackedVector3Array = bm.get_mesh_arrays()[Mesh.ARRAY_VERTEX]
	var ai: PackedInt32Array = bm.get_mesh_arrays()[Mesh.ARRAY_INDEX]
	for i in range(0, ai.size(), 3):
		var a := av[ai[i]]
		var b := av[ai[i + 1]]
		var c := av[ai[i + 2]]
		if a.y > 0.49 and b.y > 0.49 and c.y > 0.49:
			sentido = signf((b - a).cross(c - a).y)
			break
	print("      [lajes] sentido das faces de cima: %.0f" % sentido)
	var furos: Array = []
	var contagem := {}
	var lajes := 0
	for s in m.solidos:
		var sd: Dictionary = s
		if int(sd["tipo"]) != MundoSolido.CAIXA:
			continue
		var mn: Vector3 = sd["mn"]
		var mx: Vector3 = sd["mx"]
		if mx.y < 2.5 or mx.x - mn.x < 3.0 or mx.z - mn.z < 3.0:
			continue
		lajes += 1
		var faltam := 0
		for fx in [0.3, 0.5, 0.7]:
			for fz in [0.3, 0.5, 0.7]:
				var x := lerpf(mn.x, mx.x, fx)
				var z := lerpf(mn.z, mx.z, fz)
				var ok := false
				for yy in g.alturas(x, z):
					var y := float(yy[0])
					if y > mx.y - 0.35 and y < mx.y + 0.45:
						# visível de cima: a face da frente para cima (ou dos dois lados)
						if bool(yy[2]) or float(yy[1]) == sentido:
							ok = true
							break
				if not ok:
					faltam += 1
		if faltam > 0:
			furos.append([(mn + mx) * 0.5, mx - mn, faltam])
		# sinais dos pisos no meio
		var sinais := {}
		for yy in g.alturas((mn.x + mx.x) * 0.5, (mn.z + mx.z) * 0.5):
			if float(yy[0]) > mx.y - 0.35 and float(yy[0]) < mx.y + 0.45:
				var kk := "%+.0f%s" % [float(yy[1]), "d" if bool(yy[2]) else ""]
				sinais[kk] = int(sinais.get(kk, 0)) + 1
		var chave_s := str(sinais.keys())
		contagem[chave_s] = int(contagem.get(chave_s, 0)) + 1
	print("      [lajes %s] sinais: %s" % [mapa, contagem])
	print("      [lajes %s] %d lajes conferidas, %d sem piso desenhado" % [mapa, lajes, furos.size()])
	for f in furos.slice(0, 8):
		print("        sem piso: centro %s tamanho %s (%d de 9 pontos)" % [f[0], f[1], f[2]])
	raiz.free()
	return furos


func test_lajes_com_piso_no_bairro() -> void:
	assert_eq(_conferir("bairro").size(), 0, "toda laje do Bairro tem piso desenhado")


func test_lajes_com_piso_na_praia() -> void:
	assert_eq(_conferir("praia").size(), 0, "toda laje da Praia tem piso desenhado")


## D-251: peças "do avesso": a face que o Godot desenha olha para um lado e
## a normal (a luz) para o outro. Conta, por nome do nó, os triângulos assim.
func _avesso(mapa: String) -> Dictionary:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, 6, 7, mapa)
	var por_no := {}
	var total := 0
	for no in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if mi.mesh == null:
			continue
		for sf in mi.mesh.get_surface_count():
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(sf) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr := mi.mesh.surface_get_arrays(sf)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nrm = arr[Mesh.ARRAY_NORMAL]
			if nrm == null or (nrm as PackedVector3Array).size() != v.size():
				continue
			var idx = arr[Mesh.ARRAY_INDEX]
			var n := (idx as PackedInt32Array).size() if idx != null else v.size()
			var ruins := 0
			for i in range(0, n - 2, 3):
				var ia: int = idx[i] if idx != null else i
				var ib: int = idx[i + 1] if idx != null else i + 1
				var ic: int = idx[i + 2] if idx != null else i + 2
				var g := -(v[ib] - v[ia]).cross(v[ic] - v[ia])   # a face da frente (sentido horário)
				if g.length_squared() < 1e-12:
					continue
				var nn: Vector3 = (nrm[ia] + nrm[ib] + nrm[ic])
				if nn.length_squared() > 1e-8 and g.dot(nn) < 0.0:
					ruins += 1
			if ruins > 0:
				var nome := String(mi.name).rstrip("0123456789")
				por_no[nome] = int(por_no.get(nome, 0)) + ruins
				total += ruins
	raiz.free()
	print("      [avesso %s] %d triângulos com a normal ao contrário da face: %s" % [mapa, total, por_no])
	return por_no


func test_pecas_nao_estao_do_avesso() -> void:
	var b := _avesso("bairro")
	assert_false(b.has("CasasEstilo"), "as casas do estilo novo com a luz do lado certo")
	assert_false(b.has("Fachadas"), "os detalhes das fachadas (janelas, canos, escadas de mão) também")
