extends "res://tests/test_case.gd"
## D-281: o relô como no Manda Busca — "ARREBENTA A LINHA QUE LEVA O ATRITO
## SEMPRE NO MESMO PONTO". Com ele parado: puxar reto (a sua linha corre pelo
## cruzamento) corta; puxar para a mão dele (o cruzamento anda pela linha dele
## e fica parado na sua) te serra; puxar para a pipa dele não te corta. Ele
## puxando e você parado: você é cortado. Os dois parados: ninguém corta logo.
const DT := 1.0 / 120.0


## giro: graus que o bico da minha pipa foi virado em volta da linha quando as
## linhas se encostaram (para onde a puxada leva a minha pipa).
func _relo(va: float, vb: float, giro := 0.0, limite := 6.0) -> Dictionary:
	var w := SimWorld.new()
	w.wind = WindField.new(FreeMode.VENTO_JOGO)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var b := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, -9.6), 35.0, 56.0, -65.0, true, 3.0)
	var t := 0.0
	var t0 := -1.0
	var ult := {}
	var mb0 := 0.0
	var wa := 0.0
	var wb := 0.0
	while not a.cut and not b.cut and t < limite:
		for e in w.combat.engagements:
			wa = maxf(wa, float(e.get("wa", 0.0)))
			wb = maxf(wb, float(e.get("wb", 0.0)))
			if float(e.get("solto", 0.0)) == 0.0:
				ult = e
				if t0 < 0.0:
					t0 = t
					mb0 = float(e["mb"])
					var eixo := (a.kite.position - a.hand_position).normalized()
					a.kite.rotation = Quaternion(eixo, deg_to_rad(giro)) * a.kite.rotation
		a.input.haul_speed = va if t0 >= 0.0 and a.line_length() > 8.0 else 0.0
		b.input.haul_speed = vb if t0 >= 0.0 and b.line_length() > 8.0 else 0.0
		w.step(DT)
		t += DT
	var tr := maxf(float(ult.get("t_relo", 0.0)), 0.01)
	return {"eu_cortei": b.cut, "fui_cortado": a.cut, "t": t - t0, "laco": t0 >= 0.0,
		"ren_eu": float(ult.get("soma_ren_a", 0.0)) / tr, "ren_ele": float(ult.get("soma_ren_b", 0.0)) / tr,
		"anda_na_dele": float(ult.get("mb", mb0)) - mb0, "gasto_eu": wa, "gasto_ele": wb}


func _txt(r: Dictionary) -> String:
	return "%s em %.2f s, linha renovada: sua %.1f, dele %.1f m/s" % ["cortou" if r.eu_cortei else ("foi cortado" if r.fui_cortado else "ninguém"), r.t, r.ren_eu, r.ren_ele]


func test_parado_puxar_reto_corta() -> void:
	var r := _relo(8.0, 0.0, 0.0)
	print("      [D-281 Relo 2] ele parado, puxo reto: " + _txt(r))
	assert_true(r.laco, "as linhas se encostaram")
	assert_true(r.eu_cortei and not r.fui_cortado, "puxando reto, a minha linha corre e a dele gasta num ponto só: corto")
	assert_true(r.t < 1.5, "corta rápido como no Manda Busca (~0,7 s): %.2f s" % r.t)
	assert_true(r.ren_eu > 2.0 * r.ren_ele, "a minha linha renova mais (%.1f × %.1f)" % [r.ren_eu, r.ren_ele])


func test_parado_puxar_para_a_mao_dele_se_serra() -> void:
	var r := _relo(8.0, 0.0, 80.0)
	print("      [D-281 Relo 1] ele parado, puxo para a mão dele: " + _txt(r))
	assert_true(r.fui_cortado, "o toque anda na linha dele e fica num ponto só da minha: me serro")
	assert_true(r.anda_na_dele > 1.0, "o cruzamento andou pela linha dele para a mão dele (%.1f m)" % r.anda_na_dele)
	assert_true(r.ren_ele > 2.0 * r.ren_eu, "a linha dele renova mais (%.1f × %.1f)" % [r.ren_ele, r.ren_eu])


func test_parado_puxar_para_a_pipa_dele_nao_me_corta() -> void:
	var r := _relo(8.0, 0.0, -80.0)
	print("      [D-281] ele parado, puxo para a pipa dele: " + _txt(r))
	assert_false(r.fui_cortado, "puxando para a pipa dele eu não me serro")


func test_ele_descarrega_e_eu_puxo_corto() -> void:
	var r := _relo(8.0, -5.0)
	print("      [D-281 Relo 4] ele descarrega, eu puxo: " + _txt(r))
	assert_false(r.fui_cortado, "puxando contra quem descarrega eu não me serro")
	assert_true(r.eu_cortei or r.gasto_ele > 3.0 * r.gasto_eu, "ele descarregando leva o cruzamento na linha dele: a dele gasta (%.2f × %.2f)" % [r.gasto_ele, r.gasto_eu])
	assert_true(r.ren_eu > 2.0 * r.ren_ele, "a minha linha renova mais (%.1f × %.1f)" % [r.ren_eu, r.ren_ele])


func test_os_dois_parados_ninguem_corta_logo() -> void:
	var r := _relo(0.0, 0.0, 0.0, 3.0)
	print("      [D-281] os dois parados: " + _txt(r))
	assert_false(r.eu_cortei or r.fui_cortado, "sem linha correndo, ninguém corta em 3 s")
