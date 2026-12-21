extends "res://tests/test_case.gd"
## D-172 a D-176: pedidos do Lucas de 05/12 (sem faísca e sem barra do relô,
## pipas maiores no desenho, linha passando pelo aparo).
const Estilos := preload("res://game/views/estilos_pipa.gd")
const KiteView := preload("res://game/views/kite_view.gd")


## D-176: a pipa desenhada 30% maior, em volta do cabresto (a física igual).
## D-299: o Lucas pediu "tamanhos verdadeiros": volta ao tamanho da física.
func test_pipa_maior_so_no_desenho() -> void:
	var def := KiteDefinition.pipa_rio()
	var v: Node3D = KiteView.new()
	v.call("construir", def, Estilos.ESTILOS[0])
	var vela: Node3D = v.get_node("Vela")
	assert_near(vela.transform.basis.get_scale().x, KiteView.ESCALA_DESENHO, 1e-4, "a vela cresce")
	assert_eq(KiteView.ESCALA_DESENHO, 1.0, "tamanho de verdade (D-299)")
	var tow: Vector3 = vela.transform * def.tow_point
	assert_true(tow.distance_to(def.tow_point) < 1e-4, "o cabresto (onde a linha prende) fica no lugar")
	assert_near((v.call("no_desenho", def.tow_point) as Vector3).distance_to(def.tow_point), 0.0, 1e-5)
	assert_eq(KiteDefinition.pipa_rio().corners, def.corners, "a física não muda")
	v.free()


## D-175: com uma avoada no seu aparo, a sua linha desenhada passa pelo
## ponto do aparo (antes o trecho perto e abaixo da mão era pulado).
func test_linha_desenhada_passa_pelo_aparo() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	var modo: FreeMode = raiz.get("modo")
	modo.launch_you(modo.you_style, modo.you_line)
	for k in 120:
		raiz.call("_physics_process", 1.0 / 60.0)
	raiz.call("_process", 1.0 / 60.0)
	var eu: Flyer = modo.you()
	assert_not_null(eu)
	if eu == null:
		raiz.queue_free()
		return
	raiz.set("_primeira_pessoa", true)
	(raiz.get("_maos") as Node3D).visible = true
	(raiz.get("_camera") as Camera3D).global_position = eu.line.pos[0] + Vector3(0, 0.3, 0)
	var sem_aparo: PackedVector3Array = raiz.call("_linha_da_mao", eu.line.pos)
	# aparo 2 m antes da mão (no trecho que a mão escondia)
	var m := eu.line.rest_total() - 2.0
	var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), eu.kite.position + Vector3(2, -1, 3), 10.0)
	av.cut = true
	av.tag = -1
	av.caught_by = eu
	modo.world.combat.links.append({"avoada": av, "catcher": eu, "chain": av.line, "idx": 1, "cchain": eu.line, "m": m, "captured": false, "forca": 1.0})
	var k_aparo := int(eu.line.locate_material(m).x)
	var desenho: PackedVector3Array = raiz.call("_linha_da_mao", eu.line.pos)
	var tem := false
	for p in desenho:
		if p.distance_to(eu.line.pos[k_aparo]) < 1e-4:
			tem = true
	print("      [aparo] ponto do aparo no desenho da linha: %s (%d pontos; sem aparo %d de %d)" % [tem, desenho.size(), sem_aparo.size(), eu.line.pos.size()])
	var tinha := false
	for p in sem_aparo:
		if p.distance_to(eu.line.pos[k_aparo]) < 1e-4:
			tinha = true
	assert_false(tinha, "sem aparo, esse trecho perto da mão é pulado (como antes)")
	assert_true(tem, "a linha desenhada passa pelo aparo")
	raiz.queue_free()


## D-179: carinho no cachorro: ele fica feliz uns segundos (abana, pula) e
## depois volta ao normal. E tem um cachorro na sua laje.
func test_carinho_no_cachorro() -> void:
	var C: GDScript = load("res://game/vida/cachorro.gd")
	var cao: Node3D = C.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(cao)
	cao.call("construir", 1, 1.0)
	cao.set("casa", Vector3(2, 3, 2))
	cao.set("piso", 3.0)
	cao.position = Vector3(2, 3, 2)
	cao.call("carinho", Vector3(0, 3, 0))
	assert_true(float(cao.get("feliz")) > 3.0, "ficou feliz")
	var ymax := 0.0
	for k in 60:
		cao.call("passo", 1.0 / 60.0, Vector3.ZERO)
		ymax = maxf(ymax, cao.position.y - 3.0)
	assert_true(ymax > 0.02, "dá pulinhos de alegria")
	for k in 240:
		cao.call("passo", 1.0 / 60.0, Vector3.ZERO)
	assert_true(float(cao.get("feliz")) <= 0.0, "depois volta ao normal")
	assert_near(cao.position.y, 3.0, 0.05, "fica no piso da laje")
	cao.queue_free()


func test_tem_cachorro_na_sua_laje() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(raiz)
	var tr: Node = raiz.get("_trafego")
	var cao: Node3D = tr.get_node_or_null("CachorroDaLaje")
	assert_not_null(cao, "um cachorro na sua laje")
	var base: Vector3 = (raiz.get("modo") as FreeMode).players[0]["base"]
	assert_near(float(cao.get("piso")), base.y, 0.01, "no piso da laje")
	assert_not_null(raiz.call("_cachorro_perto", base + Vector3(1.0, 0.0, 0.6)), "perto dele aparece o carinho")
	raiz.queue_free()
