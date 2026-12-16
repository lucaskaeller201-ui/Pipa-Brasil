extends "res://tests/test_case.gd"
## D-272: lojinhas de bairro (bar, padaria, borracharia...), cachorro
## dormindo na calçada.

const Bairro := preload("res://game/world/bairro.gd")
const Cachorro := preload("res://game/vida/cachorro.gd")
const Lojinha := preload("res://game/world/lojinha.gd")


func test_lojinhas_nos_mapas() -> void:
	for mapa: String in ["bairro", "campo", "praia"]:
		var raiz := Node3D.new()
		tree.root.add_child(raiz)
		Bairro.criar(raiz, 6, 7, mapa)
		var minimo := 3 if mapa == "bairro" else 2
		assert_true(Bairro.lojinhas.size() >= minimo, "%s: lojinhas (%d)" % [mapa, Bairro.lojinhas.size()])
		assert_not_null(raiz.find_child("LojinhasLetreiro", true, false), "%s: os letreiros" % mapa)
		var tipos := {}
		for lj: Dictionary in Bairro.lojinhas:
			tipos[lj["tipo"]] = true
			var c: Vector3 = lj["centro"]
			var f: Vector3 = lj["frente"]
			assert_false(Bairro._na_rua(c.x, c.z, 5.0, 5.0), "%s: %s fora da rua" % [mapa, lj["tipo"]])
			# entra pela porta: lá dentro o chão é o chão (não o telhado)
			var dentro := c + f * 0.5
			assert_near(Bairro.solidos.chao(dentro.x, dentro.z, c.y + 1.0), c.y, 0.15, "%s: anda dentro da %s" % [mapa, lj["tipo"]])
			# a parede do fundo é sólida (em cima dela fica o telhado)
			var fundo := c - f * (Lojinha.D * 0.5 - 0.1)
			assert_true(Bairro.solidos.chao(fundo.x, fundo.z, c.y + 6.0) > c.y + 3.0, "%s: parede do fundo da %s" % [mapa, lj["tipo"]])
		assert_eq(tipos.size(), Bairro.lojinhas.size(), "%s: uma de cada tipo" % mapa)
		# o letreiro acende à noite
		var lt := raiz.find_child("LojinhasLetreiro", true, false) as MeshInstance3D
		var m := lt.material_override as StandardMaterial3D
		assert_near(m.emission_energy_multiplier, 0.0, 0.001, "%s: de dia apagado" % mapa)
		Bairro.acender_noite(raiz, true)
		assert_true(m.emission_energy_multiplier > 0.5, "%s: aceso à noite" % mapa)
		Bairro.acender_noite(raiz, false)
		raiz.free()


func test_cachorro_dormindo_fica_no_lugar() -> void:
	var cao: Node3D = Cachorro.new()
	tree.root.add_child(cao)
	cao.call("construir", 0, 1.0)
	cao.set("dorme", true)
	cao.position = Vector3(3.0, 0.0, 4.0)
	for k in 240:
		cao.call("passo", 1.0 / 60.0, Vector3(5.0, 1.6, 5.0))
	assert_vec_near(Vector3(cao.position.x, 0.0, cao.position.z), Vector3(3.0, 0.0, 4.0), 0.001, "não sai do lugar")
	cao.call("carinho", Vector3(4.0, 0.0, 4.0))
	assert_true(float(cao.get("feliz")) > 0.0, "acorda com carinho")
	for k in 360:
		cao.call("passo", 1.0 / 60.0, Vector3(5.0, 1.6, 5.0))
	assert_true(bool(cao.get("dorme")), "volta a dormir")
	assert_vec_near(Vector3(cao.position.x, 0.0, cao.position.z), Vector3(3.0, 0.0, 4.0), 0.001, "continua no lugar")
	cao.free()
