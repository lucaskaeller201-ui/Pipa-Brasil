extends "res://tests/test_case.gd"
## D-267: prédios da Praia de apartamento (varandas, portaria, casa de
## máquinas), mar com a água subindo na areia e espuma, branco de tinta sem
## estourar no sol, urubus, bandos, gaivotas e barcos ao fundo.

const CasaEstilo := preload("res://game/world/casa_estilo.gd")
const FundoVivo := preload("res://game/vida/fundo_vivo.gd")


func _predio(op: Dictionary) -> Array:
	var c = CasaEstilo.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	c.casa(Vector3(10.0, 0.0, 50.0), Vector3(12.0, 18.0, 9.0), -1.0, rng, op)
	var m: ArrayMesh = c.malha()
	return [m.surface_get_array_len(0), c.caixas.size(), rng.randi(), c]


func test_predio_de_apartamento() -> void:
	var casa := _predio({"andares": 6, "telhado": false})
	var predio := _predio({"andares": 6, "telhado": false, "predio": true})
	assert_true(int(predio[0]) > int(casa[0]), "o prédio tem mais detalhe que a casa (%d x %d pontos)" % [predio[0], casa[0]])
	# o sorteio anda igual (o resto do mapa não muda de lugar)
	assert_eq(int(predio[2]), int(casa[2]), "mesmo sorteio depois do prédio")
	# colisão: corpo, varandas, muro, topo e casa de máquinas
	assert_true(int(predio[1]) >= 4, "obstáculos do prédio (%d)" % predio[1])
	var corpo: Array = (predio[3] as RefCounted).get("caixas")[0]
	assert_vec_near(corpo[0], Vector3(10.0, 9.0, 50.0), 0.01, "o corpo do prédio no lugar")


func test_so_na_praia() -> void:
	var codigo := FileAccess.get_file_as_string("res://game/world/bairro.gd")
	assert_true(codigo.contains("op[\"predio\"] = andares >= 4 and not no_morro and _ruas == RUAS_PRAIA"), "prédio só na orla da Praia")


func test_mar_sobe_na_areia() -> void:
	var sh := (load("res://game/world/shaders/agua.gdshader") as Shader).code
	assert_true(sh.contains("lavada(") and sh.contains("franja") and sh.contains("crista"), "água subindo, franja de espuma e cristas")
	assert_false(sh.contains("discard"), "sem discard (pesado no celular)")
	# D-358: a malha do mar agora é a do Oceano (pontos a cada 2,5 m na beira;
	# o teste dela está em test_d358)
	var amb := FileAccess.get_file_as_string("res://game/world/ambiente.gd")
	assert_true(amb.contains("Oceano.criar("), "a praia usa o Oceano (a beira tem pontos para subir trecho a trecho)")


func test_branco_de_tinta() -> void:
	for p in ["res://game/world/shaders/casa_estilo.gdshader", "res://game/world/shaders/parede.gdshader"]:
		assert_true((load(p) as Shader).code.contains("D-267: branco de tinta"), p)
	var B = load("res://game/world/bairro.gd")
	for c: Color in B.CORES_LAJE:
		assert_true(maxf(c.r, maxf(c.g, c.b)) < 0.94, "nenhuma laje branca estourada (%s)" % c)


func test_fundo_vivo() -> void:
	var f := FundoVivo.new()
	tree.root.add_child(f)
	f.montar("ultra", "praia")
	assert_true(f.n_passaros >= 25, "urubus, bandos e gaivotas (%d)" % f.n_passaros)
	assert_not_null(f.find_child("Gaivotas", false, false), "gaivotas na Praia")
	assert_not_null(f.find_child("Barco0", false, false), "barcos no mar")
	var mm := f.find_child("UrubusEBandos", false, false) as MultiMeshInstance3D
	assert_not_null(mm)
	assert_eq(mm.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "sem sombra (leve)")
	assert_false(f.has_method("_process"), "nada por quadro no processador")
	f.free()
	var g := FundoVivo.new()
	tree.root.add_child(g)
	g.montar("leve", "bairro")
	assert_null(g.find_child("Gaivotas", false, false), "gaivota só na Praia")
	assert_true(g.n_passaros > 0 and g.n_passaros < 30, "no Leve, menos (%d)" % g.n_passaros)
	g.free()
