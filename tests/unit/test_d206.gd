extends "res://tests/test_case.gd"
## D-206: rabiola saindo embolada e desembolando no ar; rabiola mais leve;
## linha mais esticada (menos arrasto); a sua linha esquece o contato.

const Estilos := preload("res://game/views/estilos_pipa.gd")


func _mundo() -> SimWorld:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0, 0.15, 3)
	w.substeps = 3
	w.leve = true
	return w


func test_rabiola_desembola_no_ar() -> void:
	var w := _mundo()
	var def := KiteDefinition.pipa_rio()
	FreeMode.rabiola_comprida(def, 10.0)
	var f := w.add_flyer(def, Vector3.ZERO, 10.0, 40.0, 0.0, true, 3.0)
	f.rabiola_solta = 0.0
	var cheio := def.tail_length / float(f.tail.rest.size())
	for k in 30:
		w.step(1.0 / 60.0)
	var meio := f.tail.rest_total()
	print("      [rabiola] 0,5 s depois de sair da mão: %.1f m de %.1f m" % [meio, def.tail_length])
	assert_true(meio < def.tail_length * 0.6, "logo depois de sair da mão a rabiola está embolada")
	for k in 150:
		w.step(1.0 / 60.0)
	assert_near(f.tail.rest[0], cheio, 1e-6, "em 2,5 s a rabiola fica esticada (tamanho certo)")
	assert_near(f.tail.rest_total(), def.tail_length, 1e-3, "o comprimento inteiro")
	for v in f.tail.pos:
		assert_true(is_finite((v as Vector3).length()), "física estável desembolando")


func test_rabiola_mais_leve_e_estabilizador_igual() -> void:
	var d := KiteDefinition.pipa_rio()
	FreeMode.rabiola_comprida(d, 10.0)
	assert_near(d.tail_mass, (0.012 + 0.001) * 0.65, 1e-6, "rabiola de 10 m 35% mais leve")
	# pipa sem rabiola: o estabilizador invisível com o peso de antes
	for i in Estilos.ESTILOS.size():
		if float((Estilos.ESTILOS[i] as Dictionary).get("rabiola", 5)) <= 0.0:
			var ds := FreeMode.kite_for(i)
			var r := FreeMode.ESTAB_SEM_RABIOLA
			assert_near(ds.tail_mass, 0.0015 * r, 1e-6, "estabilizador com o peso da D-202")
			break


func test_linha_mais_esticada_e_contato_esquece() -> void:
	var w := _mundo()
	var f := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 45.0, 0.0, true, 3.0)
	var c0 := f.line.drag_coefficient
	FreeMode.esticar_linha(f, FreeMode.LINHA_ESTICADA)
	assert_near(f.line.drag_coefficient, c0 * 0.7, 1e-9, "menos arrasto na linha")
	f.line.contato_resta = 1.0
	for k in 90:
		w.step(1.0 / 60.0)
	assert_true(f.line.contato_resta <= 0.0, "1 s depois do atrito a sua linha não conta mais como encostada")
