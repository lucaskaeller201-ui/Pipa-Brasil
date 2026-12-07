extends "res://tests/test_case.gd"
## D-198: o cabresto desenhado como o de verdade (só o desenho; a linha
## continua presa no mesmo ponto da física).
const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")


func _estilo(material: String) -> Dictionary:
	for e in Estilos.ESTILOS:
		var d: Dictionary = e
		if Estilos.material(d) == material and not Estilos.tem_aro(d) and Estilos.aberto(d):
			return d
	return {}


func test_seda_igual_a_de_plastico() -> void:
	# D-200: todos os cabrestos como o da pipa de plástico
	var def := KiteDefinition.pipa_rio()
	var est := _estilo("seda")
	assert_false(est.is_empty(), "achou uma pipa de seda")
	var pernas := KiteView.pernas_do_cabresto(def, est)
	assert_eq(pernas.size(), 2, "onde o papel começa e a ponta de baixo")
	var c := KiteView.contorno(def, est)
	assert_true(absf(pernas[0].y - (c[1] as Vector3).y) < 0.02, "perna de cima onde o papel começa")
	assert_true(pernas[1].y < (c[2] as Vector3).y, "perna de baixo na ponta de baixo")
	for p in pernas:
		assert_near(p.x, 0.0, 1e-6, "na vareta central")
		assert_true(p.z > 0.0 and p.z < def.tow_point.z, "na frente do papel, atrás do nó")


func test_plastico_tem_duas_pernas_sem_estirante() -> void:
	var def := KiteDefinition.pipa_rio()
	for mat in ["laminado", "transparente"]:
		var est := _estilo(mat)
		if est.is_empty():
			continue
		var pernas := KiteView.pernas_do_cabresto(def, est)
		assert_eq(pernas.size(), 2, "%s: onde o papel começa e ponta de baixo" % mat)
		var c := KiteView.contorno(def, est)
		assert_true(absf(pernas[0].y - (c[1] as Vector3).y) < 0.02, "%s: em cima, onde o papel começa (D-200)" % mat)
		for p in pernas:
			assert_near(p.x, 0.0, 1e-6, "%s: no meio (sem estirante)" % mat)
