extends "res://tests/test_case.gd"
## D-348: só desenho — a rabiola enrolada na pipa da mão (rolo + fitinhas que
## balançam), o cabresto mole e a linha áspera da carretilha.
const RoloRabiola := preload("res://game/views/rolo_rabiola.gd")
const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")


func _rolo() -> Node3D:
	var r: Node3D = RoloRabiola.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(r)
	r.call("cores", [Color.RED, Color.WHITE, Color.BLUE])
	return r


func _media(p: PackedVector3Array) -> Vector3:
	var s := Vector3.ZERO
	for x in p:
		s += x
	return s / maxf(1.0, p.size())


func test_rolo_na_pipa_e_fitinhas_no_vento() -> void:
	var r := _rolo()
	var ancora := Vector3(0, 2, 0)
	var alvo := Vector3(0, 2.13, 0.04)
	for i in 120:
		r.call("atualizar", ancora, alvo, Vector3.RIGHT, Vector3.ZERO, 1.0 / 60.0)
	var c: Vector3 = r.call("centro")
	assert_true(c.distance_to(alvo) < 0.01, "o rolo fica segurado junto com a pipa")
	var parado := _media(r.call("pontas"))
	assert_true(parado.y < c.y, "sem vento, as fitinhas caem")
	for i in 180:
		r.call("atualizar", ancora, alvo, Vector3.RIGHT, Vector3(10, 0, 0), 1.0 / 60.0)
	var vento := _media(r.call("pontas"))
	print("      [rolo] fitas sem vento x=%.3f · com vento x=%.3f" % [parado.x, vento.x])
	assert_true(vento.x > parado.x + 0.02, "as fitinhas tremulam para o lado do vento")
	# mexer a mão: as fitinhas ficam para trás e o rolo balança um tiquinho
	var antes := _media(r.call("pontas"))
	for i in 3:
		r.call("atualizar", ancora + Vector3(0, 0, 0.1 * (i + 1)), alvo + Vector3(0, 0, 0.1 * (i + 1)), Vector3.RIGHT, Vector3.ZERO, 1.0 / 60.0)
	var depois := _media(r.call("pontas"))
	var c2: Vector3 = r.call("centro")
	assert_true(depois.z - antes.z < 0.3, "as fitinhas ficam para trás quando a mão mexe")
	assert_true(c2.distance_to(alvo + Vector3(0, 0, 0.3)) <= RoloRabiola.FOLGA_ROLO + 1e-4, "e o rolo não sai da mão")
	r.free()


func test_cabresto_mole_e_linha_aspera_compilam() -> void:
	for caminho in ["res://game/world/shaders/cabresto_mole.gdshader", "res://game/world/shaders/rolo_rabiola.gdshader", "res://game/views/shaders/linha_enrolada.gdshader"]:
		var sh := load(caminho) as Shader
		assert_not_null(sh, caminho)
		assert_true(sh.get_shader_uniform_list().size() > 0, "compila: " + caminho)
	var v: Node3D = KiteView.new()
	v.call("construir", FreeMode.kite_for(0), Estilos.ESTILOS[0])
	var m: ShaderMaterial = v.get("_mat_cabresto")
	assert_not_null(m, "o cabresto usa o shader mole")
	v.call("cabresto_mole", 1.0, 2.0, Vector3(0.01, 0, 0))
	assert_eq(float(m.get_shader_parameter("folga")), 1.0)
	var k := KiteBody.new(KiteDefinition.pipa_rio())
	k.pull_taut = true
	for i in 40:
		v.call("atualizar", k)
	assert_true(float(m.get_shader_parameter("folga")) < 0.15, "com a linha esticada, quase reto")
	v.free()
