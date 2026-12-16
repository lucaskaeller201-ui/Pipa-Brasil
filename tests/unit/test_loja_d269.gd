extends "res://tests/test_case.gd"
## D-269: Loja de Pipa no Bairro, no Campo e na Praia (no lugar da lojinha de
## lona do Campo): casa de 8 × 6,5 m grafitada com a logo, porta de 2,6 m,
## pipas com e sem rabiola, linhas, carretilhas, varetas e balcão; leve
## (poucos desenhos); paredes que seguram a linha e o boneco.

const Bairro := preload("res://game/world/bairro.gd")
const LojaPipa := preload("res://game/world/loja_pipa.gd")


func test_loja_por_dentro() -> void:
	var pai := Node3D.new()
	tree.root.add_child(pai)
	var info: Dictionary = LojaPipa.montar(pai, Vector3(10.0, 0.0, -20.0), 1.0)
	assert_true(int(info["pipas"]) >= 20, "pipas nas paredes, no toldo e no teto (%d)" % info["pipas"])
	assert_true(int(info["linhas"]) >= 30, "linhas nas prateleiras (%d)" % info["linhas"])
	assert_true(int(info["carretilhas"]) >= 15, "carretilhas (%d)" % info["carretilhas"])
	var no: Node3D = info["no"]
	var desenhos := no.find_children("*", "MeshInstance3D", true, false).size()
	assert_true(desenhos <= 6, "poucos desenhos (%d)" % desenhos)
	for nome in ["LojaEstrutura", "LojaDentro", "LojaGrafite", "LojaPipas", "LojaLogo"]:
		var mi := no.find_child(nome, false, false) as MeshInstance3D
		assert_not_null(mi, nome)
		assert_true(mi.mesh != null and mi.mesh.get_surface_count() > 0, nome + " com malha")
	var graf := no.find_child("LojaGrafite", false, false) as MeshInstance3D
	assert_not_null((graf.material_override as StandardMaterial3D).albedo_texture, "a fachada grafitada (imagem)")
	# a porta fica livre: nenhuma caixa no vão (x de -2,6 a 0, frente z = +3,25)
	var na_porta := 0
	for c in info["caixas"]:
		var centro: Vector3 = c[0]
		var t: Vector3 = c[1]
		var mn := centro - t * 0.5
		var mx := centro + t * 0.5
		var p := Vector3(10.0 - 1.3, 1.0, -20.0 + 3.15)
		if p.x > mn.x and p.x < mx.x and p.y > mn.y and p.y < mx.y and p.z > mn.z and p.z < mx.z:
			na_porta += 1
	assert_eq(na_porta, 0, "dá para entrar pela porta")
	# o balcão fica dentro da loja
	var b: Vector3 = info["balcao"]
	assert_true(absf(b.x - 10.0) < 4.0 and absf(b.z + 20.0) < 3.25, "balcão dentro")
	pai.free()


func test_loja_nos_mapas() -> void:
	for mapa in ["bairro", "campo", "praia", "morro"]:
		var raiz := Node3D.new()
		tree.root.add_child(raiz)
		Bairro.criar(raiz, 6, 7, mapa)
		var loja := raiz.find_child("LojaDePipa", true, false)
		if mapa == "morro":
			assert_null(loja, "no Morro não tem (ladeira)")
			assert_eq(Bairro.loja_balcao, Vector3.INF)
		else:
			assert_not_null(loja, "%s: Loja de Pipa" % mapa)
			assert_true(Bairro.loja_balcao != Vector3.INF, "%s: dá para comprar no balcão" % mapa)
			assert_eq(Bairro.loja_vendedor.size(), 2, "%s: lugar do vendedor" % mapa)
			# o boneco consegue estar no balcão (dentro dos limites de andar)
			assert_true(Bairro.solidos.limites.has_point(Vector2(Bairro.loja_balcao.x, Bairro.loja_balcao.z)), "%s: dentro do mapa" % mapa)
		raiz.free()


func test_lojinha_antiga_saiu() -> void:
	var b := FileAccess.get_file_as_string("res://game/world/bairro.gd")
	assert_false(b.contains("Vector3(3.4, 0.08, 2.4), Color(0.9, 0.2, 0.15)"), "a lona da lojinha saiu")
	var l := FileAccess.get_file_as_string("res://game/match/livre.gd")
	assert_true(l.contains("\"LOJA DE PIPA\""), "o botão diz LOJA DE PIPA")
