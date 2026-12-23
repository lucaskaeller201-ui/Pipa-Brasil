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
	assert_near(d.tail_mass, (0.012 + 0.001) * FreeMode.RABIOLA_LEVE, 1e-6, "rabiola de 10 m 35% mais leve")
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


## D-212: a rabiola de 15 m voa como a de 10 m (mesmo peso e arrasto total).
func _voo(r: float) -> Vector2:
	var d := KiteDefinition.pipa_rio()
	FreeMode.rabiola_comprida(d, r)
	if r > FreeMode.RABIOLA_VOO_IGUAL:
		FreeMode.rabiola_voo_igual(d, r)
	var w := _mundo()
	var f := w.add_flyer(d, Vector3.ZERO, 40.0, 45.0, 0.0, true, 3.0)
	var el := 0.0
	var te := 0.0
	var n := 0
	for k in 900:
		w.step(1.0 / 60.0)
		if k > 300:
			el += f.elevation_deg()
			te += f.tension
			n += 1
	return Vector2(el / n, te / n)


func test_rabiola_de_15_voa_como_a_de_10() -> void:
	var a := _voo(10.0)
	var b := _voo(15.0)
	print("      [rabiola] 10 m: elevação %.1f°, tensão %.2f N · 15 m: %.1f°, %.2f N" % [a.x, a.y, b.x, b.y])
	assert_true(absf(a.x - b.x) < 2.0, "mesma altura no céu")
	assert_true(absf(a.y - b.y) < 0.3, "mesma força na linha")
	var i15 := -1
	for i in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[i]
		if int(e.get("rabiola", 0)) == 15 and not bool(e.get("gigante", false)):
			i15 = i
			break
	var d15 := FreeMode.kite_for(i15)
	var d10 := KiteDefinition.pipa_rio()
	FreeMode.rabiola_comprida(d10, 10.0)
	assert_near(d15.tail_length, Estilos.RABIOLA_COMUM_M, 1e-6, "rabiola comum (D-318/D-319)")
	assert_true(d15.tail_mass <= d10.tail_mass * 1.12, "quase o peso da de 10 m (%.4f × %.4f kg)" % [d15.tail_mass, d10.tail_mass])
	assert_near(d15.tail_drag_coefficient * d15.tail_length, d10.tail_drag_coefficient * 10.0, 1e-6, "o mesmo arrasto total")
