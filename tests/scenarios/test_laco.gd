extends "res://tests/test_case.gd"
## Laço e relô (D-027, D-174): as linhas só ficam juntas enquanto se cruzam
## apertando uma na outra (o contato só empurra; não há ímã). Cruzadas, quem
## descarrega corre a linha por cima da outra e gasta a linha parada. Quando
## a geometria deixa de cruzar, elas se separam sem cortar.

const DT := 1.0 / 120.0


## A parada; B com a linha cruzando a de A por cima, no meio dela (sem ajudar:
## o laço tem que acontecer sozinho, pelo contato).
func _cruzadas(acima_graus := 2.0) -> SimWorld:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	var meio := a.kite.position * 0.5
	w.add_flyer(KiteDefinition.pipa_rio(), Vector3(12.0, 0.0, meio.z), 35.0, 54.0 + acima_graus, -65.0, true, 3.0)
	return w


## Mesma montagem, com o laço já feito (para o teste da largada).
func _mundo() -> SimWorld:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	w.add_flyer(KiteDefinition.pipa_rio(), Vector3.ZERO, 30.0, 50.0, 0.0, true, 3.0)
	w.add_flyer(KiteDefinition.pipa_rio(), Vector3(1.5, 0.0, 0.0), 30.0, 44.0, 0.0, true, 3.0)
	for i in roundi(6.0 / DT):
		w.step(DT)
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	w.combat.engagements.append({"a": a, "b": b, "ma": a.line.rest_total() * 0.5, "mb": b.line.rest_total() * 0.5})
	return w


func test_cruzadas_quem_descarrega_leva_o_atrito() -> void:
	var w := _cruzadas()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	for i in roundi(1.0 / DT):
		w.step(DT)
	assert_false(w.combat.engagements.is_empty(), "laçaram sozinhas, pelo contato")
	assert_false(a.cut or b.cut, "ninguém corta só com as linhas paradas")
	b.input.haul_speed = -1.5   # B descarrega devagar; A fica parada
	var t := 0.0
	var wa := 0.0
	var wb := 0.0
	while not a.cut and not b.cut and t < 20.0:
		w.step(DT)
		t += DT
		for e in w.combat.engagements:
			wa = maxf(wa, float(e.get("wa", 0.0)))
			wb = maxf(wb, float(e.get("wb", 0.0)))
	var quem := "A" if a.cut else ("B" if b.cut else "ninguém")
	print("      [laço] %.1f s; cortada: %s; desgaste A %.2f, B %.2f" % [t, quem, wa, wb])
	# D-281 (Manda Busca): descarregando, a linha de B leva o cruzamento junto
	# (o toque fica num ponto só da linha dele e corre pela de A): quem gasta
	# é B, não a linha parada. Antes (D-027) quem descarregava cortava.
	assert_false(a.cut, "a linha parada não é cortada por quem só descarrega")
	assert_true(wb > wa, "quem descarrega leva o atrito no mesmo ponto (%.2f × %.2f)" % [wb, wa])
	assert_true(w.is_finite_state())


func test_largada_puxa_e_solta_de_uma_vez_serra_mais() -> void:
	var w := _mundo()
	var b: Flyer = w.flyers[1]
	b.input.haul_speed = 3.0   # puxa: pressão na linha
	for i in roundi(0.4 / DT):
		w.step(DT)
	var memo := b.tension_memo
	b.input.haul_speed = -3.0  # solta de uma vez
	for i in roundi(0.15 / DT):
		w.step(DT)
	var fator := w.combat._largada(b)
	print("      [largada] pressão antes %.1f N; fator de corte %.1f" % [memo, fator])
	assert_true(memo > KiteCombatSystem.LARGADA_PRESSAO, "puxando, a linha ganhou pressão")
	assert_eq(fator, 2.0, "soltando de uma vez depois de puxar: largada")
