extends "res://tests/test_case.gd"
## D-304: o aparo sem cola. Encostou, engancha (meia volta por cima da sua
## linha); cada volta a mais segura muito mais (corda enrolada); desenrolando,
## escapa; as voltas aparecem desenhadas.


const DT := 1.0 / 120.0


## A mesma montagem da test_manda_busca: a avoada de B cai na linha de A.
func _montagem(linha := 30.0) -> SimWorld:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(0.0, 0.0, 0.0), linha, 30.0, 0.0, true)
	w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(0.0, 0.0, 15.0), linha, 30.0, 0.0, true)
	for f in w.flyers:
		(f as Flyer).esteira = false
	for i in roundi(15.0 / DT):
		w.step(DT)
	return w


func _eventos_do_tipo(eventos: Array, tipo: String) -> Array:
	var out: Array = []
	for e in eventos:
		if e["type"] == tipo:
			out.append(e)
	return out


func _pegar(w: SimWorld) -> Dictionary:
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	b.cut_line(b.line.size() / 2)
	for i in roundi(10.0 / DT):
		w.step(DT)
		if b.caught_by == a:
			break
	for l in w.combat.links:
		if l["avoada"] == b and l["cchain"] == a.line:
			return l
	return {}


func test_girando_da_voltas_e_firma() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var l := _pegar(w)
	assert_false(l.is_empty(), "enganchou pela linha")
	var v0 := absf(float(l["voltas"]))
	var f0 := w.combat.firmeza(b)
	a.input.haul_speed = -1.0   # manda linha: a pipa gira em volta
	for i in roundi(2.0 / DT):
		w.step(DT)
	a.input.clear()
	var v1 := absf(float(l["voltas"]))
	print("      [voltas] %.2f → %.2f; firmeza %.1f → %.1f" % [v0, v1, f0, w.combat.firmeza(b)])
	assert_true(v1 > v0 + 1.0, "girando, a linha dela dá voltas na sua")
	assert_true(w.combat.firmeza(b) > f0, "mais voltas, mais firme")


func test_enrolada_vem_junto_sem_escorregar() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var l := _pegar(w)
	assert_false(l.is_empty())
	l["voltas"] = 3.0   # três voltas (como depois de rodar bastante)
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	var falta0 := a.line.rest_total() - float(l["m"])
	var linha0 := a.line_length()
	a.input.haul_speed = 3.0
	for i in roundi(1.0 / DT):
		w.step(DT)
	a.input.clear()
	var recolheu := linha0 - a.line_length()
	var falta1 := a.line.rest_total() - float(l["m"])
	print("      [enrolada] faltava %.1f m, falta %.1f m; recolheu %.1f m" % [falta0, falta1, recolheu])
	assert_true(b.caught_by == a or b.captured)
	assert_true(falta0 - falta1 > recolheu * 0.85, "três voltas: vem junto com a linha (não escorrega)")


func test_desenrolou_escapa() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var l := _pegar(w)
	assert_false(l.is_empty())
	l["voltas"] = 0.0   # girou para o outro lado: saiu de cima da sua linha
	w.step(DT)
	var ev := _eventos_do_tipo(w.combat.take_events(), "escapou")
	assert_eq(ev.size(), 1, "desenrolada, escapa")
	assert_true(b.caught_by == null)
	assert_eq(a.holding, 0)


func test_voltas_para_desenhar() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var l := _pegar(w)
	assert_false(l.is_empty())
	l["voltas"] = 2.0
	var vd: Array = w.combat.voltas_desenho(a)
	assert_true(vd.size() >= 1)
	assert_true(float(vd[0][2]) >= 1.5, "as voltas vão para o desenho")
	assert_true((vd[0][0] as Vector3).is_finite())


## D-307: segurando o PUXAR uns 3 s, a avoada do aparo é fatiada (mesmo bem
## enrolada); enrolando com o ENROLAR, nunca.
func test_puxar_3s_fatia_o_aparo() -> void:
	var w := _montagem(60.0)
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var l := _pegar(w)
	assert_false(l.is_empty())
	l["voltas"] = 3.0
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	w.combat.take_events()
	var fatiou_em := -1.0
	for i in roundi(5.0 / DT):
		a.input.haul_speed = 4.0   # o PUXAR
		w.step(DT)
		if _eventos_do_tipo(w.combat.take_events(), "decepou").size() > 0:
			fatiou_em = i * DT
			break
		if b.captured:
			break
	a.input.clear()
	print("      [PUXAR no aparo] fatiou em %.1f s; aparada %s; linha_rate %.1f; spin %d; m %.1f/%.1f" % [fatiou_em, b.captured, a.line_rate, a.kite.spin_mode, float(l["m"]), a.line.rest_total()])
	assert_true(fatiou_em >= 2.5 and fatiou_em <= 3.6, "puxando uns 3 s, fatia (%.1f s)" % fatiou_em)
	assert_true(b.caught_by == null)


func test_enrolar_nao_fatia() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var l := _pegar(w)
	assert_false(l.is_empty())
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	w.combat.take_events()
	var decepou := 0
	for i in roundi(8.0 / DT):
		a.input.haul_speed = 2.0
		a.input.enrolar = true   # o ENROLAR
		w.step(DT)
		decepou += _eventos_do_tipo(w.combat.take_events(), "decepou").size()
		if b.captured:
			break
	a.input.clear()
	print("      [ENROLAR] decepou %d; aparada %s" % [decepou, b.captured])
	assert_eq(decepou, 0, "enrolando não fatia")
	assert_true(b.caught_by == a or b.captured)
