extends "res://tests/test_case.gd"
## D-305: a rabiola com o arrasto de fita (fluxo cruzado): pende com o peso em
## vez de ficar reta como uma vara na direção do vento (de frente parecia ter
## 5 m), e a pipa continua voando firme.

const DT := 1.0 / 120.0


func _voar(ao_longo: float, vento: float) -> Dictionary:
	var antes := FreeMode.RABIOLA_AO_LONGO
	FreeMode.RABIOLA_AO_LONGO = ao_longo
	var d := FreeMode.kite_for(0)
	FreeMode.RABIOLA_AO_LONGO = antes
	var w := SimWorld.new()
	w.wind = WindField.new(vento)
	var f := w.add_flyer(d, Vector3.ZERO, 60.0, 60.0, 0.0, true)
	var queda := 0.0
	var n := 0
	var el_min := 999.0
	var el_max := -999.0
	for i in roundi(30.0 / DT):
		w.step(DT)
		if i * DT > 15.0:
			queda += f.tail.pos[0].y - f.tail.pos[f.tail.size() - 1].y
			n += 1
			var el := rad_to_deg(atan2(f.kite.position.y, Vector2(f.kite.position.x, f.kite.position.z).length()))
			el_min = minf(el_min, el)
			el_max = maxf(el_max, el)
	return {"queda": queda / n, "el_min": el_min, "el_max": el_max, "finito": w.is_finite_state(), "comp": f.tail.rest_total()}


func test_rabiola_pende_e_aparece_inteira() -> void:
	var antes := _voar(1.0, 6.0)
	var agora := _voar(FreeMode.RABIOLA_AO_LONGO, 6.0)
	print("      [rabiola 15 m, vento 6] queda %.1f m → %.1f m; elevação %.0f–%.0f°" % [antes["queda"], agora["queda"], agora["el_min"], agora["el_max"]])
	assert_true(agora["finito"])
	assert_near(float(agora["comp"]), 15.0, 0.01, "continua com 15 m")
	assert_true(float(agora["queda"]) > 2.5 * float(antes["queda"]), "pende bem mais que a vara reta de antes")
	assert_true(float(agora["el_max"]) - float(agora["el_min"]) < 8.0, "a pipa voa firme (sem gangorrar)")


func test_vento_forte_continua_estavel() -> void:
	var r := _voar(FreeMode.RABIOLA_AO_LONGO, 11.0)
	print("      [rabiola 15 m, vento 11] queda %.1f m; elevação %.0f–%.0f°" % [r["queda"], r["el_min"], r["el_max"]])
	assert_true(r["finito"])
	assert_true(float(r["queda"]) > 1.0)
	assert_true(float(r["el_max"]) - float(r["el_min"]) < 8.0)
