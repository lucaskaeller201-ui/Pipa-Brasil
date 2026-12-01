extends "res://tests/test_case.gd"
## D-127/D-128: bicicleta, moto e carro (dirigir de verdade, colisão), trânsito,
## pedestres e cachorros (não atravessam nada), natureza.

const Bairro := preload("res://game/world/bairro.gd")
const Veiculo := preload("res://game/vida/veiculo.gd")
const Trafego := preload("res://game/vida/trafego.gd")
const DT := 1.0 / 60.0

var _raiz: Node3D


func _mundo() -> MundoSolido:
	if _raiz == null:
		_raiz = Node3D.new()
		tree.root.add_child(_raiz)
		Bairro.criar(_raiz, Bairro.LAJES.size(), 7, "bairro")
	return Bairro.solidos


func _veiculo(tipo: String, pos: Vector3, rumo: float) -> Node3D:
	var v: Node3D = Veiculo.new()
	_raiz.add_child(v)
	v.call("construir", tipo, Color.RED)
	v.position = pos
	v.set("rumo", rumo)
	return v


func _dentro(v: Node3D, m: MundoSolido) -> bool:
	var tipo := String(v.get("tipo"))
	for c in Veiculo.PARAM[tipo]["circulos"]:
		var p: Vector3 = v.position + (v.call("frente") as Vector3) * float(c)
		if m.dentro_de_algo(p, float(Veiculo.PARAM[tipo]["raio"]) - 0.05, 1.2):
			return true
	return false


func test_dirigir_acelera_vira_freia_e_da_re() -> void:
	var m := _mundo()
	for tipo in ["carro", "moto", "bicicleta"]:
		var v := _veiculo(tipo, Vector3(0.0, 0.0, 32.0), -PI * 0.5)   # na rua, para +x
		for i in roundi(4.0 / DT):
			v.call("dirigir", 1.0, 0.0, DT, m, [])
		var andou: float = v.position.x
		var vel: float = v.get("v")
		print("      [%s] 4 s acelerando: %.1f m, %.1f m/s" % [tipo, andou, vel])
		assert_true(andou > 8.0, "%s anda" % tipo)
		assert_true(vel <= float(Veiculo.PARAM[tipo]["vmax"]) + 0.01, "respeita a velocidade máxima")
		var rumo0: float = v.get("rumo")
		for i in roundi(1.0 / DT):
			v.call("dirigir", 0.5, 1.0, DT, m, [])
		assert_true(absf(wrapf(float(v.get("rumo")) - rumo0, -PI, PI)) > 0.2, "%s vira" % tipo)
		for i in roundi(4.0 / DT):
			v.call("dirigir", -1.0, 0.0, DT, m, [])
		assert_true(float(v.get("v")) <= 0.0, "freia e depois dá ré")
		v.queue_free()


func test_veiculo_nao_atravessa_casa_nem_muro() -> void:
	var m := _mundo()
	# a partir da rua, aponta para várias direções e acelera tudo por 8 s
	var batidas := 0
	for tipo in ["carro", "moto", "bicicleta"]:
		for k in 8:
			var v := _veiculo(tipo, Vector3(-40.0 + k * 11.0, 0.0, 30.0), k * PI / 4.0)
			var dentro := 0
			for i in roundi(8.0 / DT):
				v.call("dirigir", 1.0, 0.25 * sin(i * 0.01), DT, m, [])
				if _dentro(v, m):
					dentro += 1
			batidas += dentro
			var p: Vector3 = v.position
			assert_true(m.limites.grow(1.5).has_point(Vector2(p.x, p.z)), "não sai do mapa")
			v.queue_free()
	print("      [veículos] quadros dentro de casas/muros: %d" % batidas)
	assert_eq(batidas, 0, "nunca dentro de um sólido")


func test_transito_anda_na_rua_e_para_para_o_jogador() -> void:
	_mundo()
	var t: Node3D = Trafego.new()
	_raiz.add_child(t)
	t.call("montar", "ultra", Bairro.solidos)
	var veics: Array = t.get("veiculos")
	assert_true(veics.size() >= 8, "carros, motos e bicicletas na rua")
	var cruzou := 0
	for i in roundi(20.0 / DT):
		t.call("_process", DT)
		# D-137: nunca dois veículos de eixos diferentes no mesmo cruzamento
		var ocup := {}
		for e in veics:
			var c := int(e["cruz"])
			if c >= 0 and not bool(e["fora"]):
				var eixo := int((t.get("_faixas")[int(e["f"])] as Dictionary)["eixo"])
				if ocup.has(c) and int(ocup[c]) != eixo and absf((e["v"] as Node3D).position.x) < 200.0:
					cruzou += 1
				ocup[c] = eixo
	assert_eq(cruzou, 0, "um eixo de cada vez no cruzamento")
	var andaram := 0
	for k in veics.size():
		var e: Dictionary = veics[k]
		if float(e["andou"]) > 20.0:
			andaram += 1
		var p: Vector3 = (e["v"] as Node3D).position
		var na_rua := false
		for r in Bairro._ruas:
			var rv: Vector4 = r
			if p.x > rv.x - 0.5 and p.x < rv.y + 0.5 and p.z > rv.z - 0.5 and p.z < rv.w + 0.5:
				na_rua = true
		assert_true(na_rua, "veículo do trânsito na rua (%s)" % p)
	print("      [trânsito] %d de %d andaram mais de 20 m em 20 s" % [andaram, veics.size()])
	assert_true(andaram >= veics.size() - 2, "o trânsito anda")
	# o jogador entra na frente de um carro: ele para antes
	var e0: Dictionary = veics[0]
	for e in veics:
		var fx: Dictionary = t.get("_faixas")[int(e["f"])]
		if not bool(e["fora"]) and float(fx["len"]) - float(e["s"]) > 40.0:
			e0 = e
			break
	var v0: Node3D = e0["v"]
	t.set("jogador_pos", v0.position + (v0.call("frente") as Vector3) * 9.0)
	for i in roundi(4.0 / DT):
		t.call("_process", DT)
	var d := v0.position.distance_to(t.get("jogador_pos"))
	print("      [trânsito] parou a %.1f m do jogador" % d)
	assert_true(d > 3.5, "não atropela")
	# nenhum par encostado
	for a in veics.size():
		for b in range(a + 1, veics.size()):
			if bool(veics[a]["fora"]) or bool(veics[b]["fora"]):
				continue
			var pa: Vector3 = (veics[a]["v"] as Node3D).position
			var pb: Vector3 = (veics[b]["v"] as Node3D).position
			assert_true(pa.distance_to(pb) > 2.0, "veículos não se atravessam")
	t.queue_free()


func test_pedestres_e_cachorros_nao_atravessam_paredes() -> void:
	var m := _mundo()
	var t: Node3D = Trafego.new()
	_raiz.add_child(t)
	t.call("montar", "ultra", m)
	var peds: Array = t.get("pedestres")
	var caes: Array = t.get("caes")
	print("      [rua] %d pedestres, %d cachorros" % [peds.size(), caes.size()])
	assert_true(peds.size() >= 8, "gente na rua")
	assert_true(caes.size() >= 4, "cachorros")
	var dentro := 0
	for i in roundi(25.0 / DT):
		t.call("_process", DT)
		if i % 15 == 0:
			for e in peds:
				var p: Vector3 = (e["p"] as Node3D).position
				if m.dentro_de_algo(p, 0.2, 1.6):
					dentro += 1
					if dentro <= 4:
						print("        pedestre (%s) dentro em %s: %s" % [e.get("papel", "?"), p, _qual(m, p, 0.2)])
			for c in caes:
				var pc: Vector3 = (c["c"] as Node3D).position
				if m.dentro_de_algo(pc, 0.15, 0.5):
					dentro += 1
					if dentro <= 4:
						print("        cachorro dentro em %s: %s" % [pc, _qual(m, pc, 0.15)])
	print("      [rua] amostras dentro de sólidos: %d" % dentro)
	assert_eq(dentro, 0)
	t.queue_free()


func _qual(m: MundoSolido, p: Vector3, r: float) -> String:
	var out := ""
	for i in m.perto(p.x, p.z, r + 0.5):
		var sd: Dictionary = m.solidos[i]
		out += "[t%d %s..%s] " % [int(sd["tipo"]), sd["mn"], sd["mx"]]
	return out


func test_natureza_flores_grama_e_bichos() -> void:
	_mundo()
	var Natureza := load("res://game/vida/natureza.gd")
	var n: Node3D = Natureza.new()
	_raiz.add_child(n)
	n.call("montar", "ultra")
	print("      [natureza] %d canteiros" % Bairro.canteiros.size())
	assert_true(Bairro.canteiros.size() >= 20, "canteiros de flores")
	assert_true((n.get("_passaros") as Array).size() >= 8, "pássaros")
	assert_true((n.get("_borboletas") as Array).size() >= 6, "borboletas")
	for i in roundi(10.0 / DT):
		n.call("_process", DT)
	for p in n.get("_passaros"):
		assert_true(((p as Dictionary)["n"] as Node3D).position.is_finite())
	n.queue_free()


## D-136: a linha raspando na copa solta folhas, que caem até o chão.
func test_linha_na_copa_solta_folhas_que_caem() -> void:
	var m := _mundo()
	var Folhas: GDScript = load("res://game/vida/folhas.gd")
	var f: Node3D = Folhas.new()
	_raiz.add_child(f)
	f.set("mundo", m)
	var bolas := [[Vector3(200.0, 6.0, 200.0), 2.0, 0.12]]
	var pos := PackedVector3Array()
	var prev := PackedVector3Array()
	for i in 10:
		pos.append(Vector3(199.0 + i * 0.2, 6.0, 200.0))
		prev.append(Vector3(199.0 + i * 0.2, 5.95, 200.0))
	for k in 20:
		f.call("passo", DT, [[pos, prev]], bolas)
	assert_true(int(f.call("quantas")) >= 2, "soltou folhas")
	var longe := [[PackedVector3Array([Vector3(0, 50, 0), Vector3(0, 51, 0)]), PackedVector3Array([Vector3(0, 49, 0), Vector3(0, 50, 0)])]]
	for k in 900:
		f.call("passo", DT, longe, bolas)
	var todas_no_chao := true
	for fo in f.get("_folhas"):
		if not bool(fo[6]) or (fo[0] as Vector3).y > 0.5:
			todas_no_chao = false
	assert_true(todas_no_chao, "as folhas caíram e pararam no chão")
	f.queue_free()


## D-135: à noite os postes acendem em todas as ruas (com poça de luz).
func test_noite_tem_postes_acesos() -> void:
	_mundo()
	var no := Node3D.new()
	_raiz.add_child(no)
	Bairro.luzes_da_noite(no, Vector3.ZERO, 4)
	var luzes := no.find_children("*", "OmniLight3D", true, false)
	assert_eq(luzes.size(), 4, "luzes de verdade perto do jogador")
	var malhas := no.find_children("*", "MeshInstance3D", true, false)
	# D-150: + as janelas acesas (uma malha só)
	assert_eq(malhas.size(), 4, "postes, luminárias, poças e janelas acesas num desenho só cada")
	assert_eq(String(malhas[3].name), "JanelasAcesas")
	var lamp: MeshInstance3D = malhas[1]
	assert_true(lamp.mesh.get_faces().size() > 12 * 3 * 20, "pelo menos 20 postes")
	no.queue_free()


## D-139: nenhum tronco (árvore, coqueiro, poste) em cima do asfalto.
func test_nada_plantado_no_asfalto() -> void:
	_mundo()
	var ruins := 0
	for h in Bairro.obstaculos.hastes:
		var a: Vector3 = h[0]
		if a.y > 0.5:
			continue
		for r in Bairro._ruas:
			var rv: Vector4 = r
			if a.x > rv.x + 0.5 and a.x < rv.y - 0.5 and a.z > rv.z + 0.5 and a.z < rv.w - 0.5:
				ruins += 1
				print("      [asfalto] tronco em %s" % a)
	assert_eq(ruins, 0, "nada plantado no meio da rua")
