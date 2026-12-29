extends "res://tests/test_case.gd"
## D-347: a pipa que acabou de subir fica uns segundos sem poder ser cortada
## (nem cortar), e ninguém coloca a pipa no alto colado em outro pipeiro.

const DT := 1.0 / 120.0
const FreeMode := preload("res://game/modes/free_mode.gd")


## a linha fraca de propósito encostada numa linha fixa (como no test_combate)
func _linha_fraca() -> SimWorld:
	var w := SimWorld.create_flight(WindField.new(5.0), KiteDefinition.raia_laboratorio(), 30.0, 30.0, 0.0, 4, true)
	var fixa := w.add_fixed_line(Vector3(-15.0, 9.5, -10.0), Vector3(15.0, 9.5, -10.0))
	fixa.strength = 1e9
	w.line.strength = 0.005
	return w


func _rompe_em(protegida: bool) -> float:
	var w := _linha_fraca()
	var f: Flyer = w.flyers[0]
	for i in roundi(15.0 / DT):
		if protegida:
			f.protecao = 4.0
		w.step(DT)
		if f.cut:
			return w.time
	return -1.0


func test_protegida_a_linha_nao_rompe() -> void:
	var livre := _rompe_em(false)
	var prot := _rompe_em(true)
	print("      [proteção] sem: rompe em %.1f s · protegida: %s" % [livre, "não rompe" if prot < 0.0 else "%.1f s" % prot])
	assert_true(livre > 0.0, "sem proteção, a linha fraca rompe")
	assert_true(prot < 0.0, "protegida, não rompe")


func test_a_protecao_acaba_sozinha() -> void:
	var w := _linha_fraca()
	var f: Flyer = w.flyers[0]
	f.protecao = 4.0
	var acabou := -1.0
	for i in roundi(20.0 / DT):
		w.step(DT)
		if acabou < 0.0 and f.protecao <= 0.0:
			acabou = w.time
		if f.cut:
			break
	print("      [proteção] acabou em %.2f s; cortou depois: %s" % [acabou, f.cut])
	assert_near(acabou, 4.0, 0.1, "a proteção dura 4 s")
	assert_true(f.cut, "depois dela a linha volta a poder romper")


## a rabiola de B atravessada em cima da linha de A, A no PUXAR (D-344)
func _fatiou(prot_a: float, prot_b: float) -> bool:
	var w := SimWorld.new()
	w.wind = WindField.new(6.0)
	w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(0.0, 0.0, 0.0), 40.0, 30.0, 0.0, true)
	w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(8.0, 0.0, 0.0), 30.0, 30.0, 0.0, true)
	for f in w.flyers:
		(f as Flyer).esteira = false
	for i in roundi(12.0 / DT):
		w.step(DT)
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	for i in roundi(3.0 / DT):
		a.protecao = prot_a
		b.protecao = prot_b
		var p: Vector3 = a.line.pos[a.line.size() / 2]
		var n := b.tail.size()
		for k in range(1, n):
			var q := p + Vector3((k - n * 0.5) * 0.25, 0.02, 0.0)
			b.tail.pos[k] = q
			b.tail.prev[k] = q
		a.input.haul_speed = 4.0
		w.step(DT)
		for e in w.combat.take_events():
			if e["type"] == "fatiou":
				return true
	return false


func test_protegida_nao_fatia_nem_e_fatiada() -> void:
	assert_true(_fatiou(0.0, 0.0), "sem proteção, o PUXAR fatia a rabiola")
	assert_false(_fatiou(0.0, 4.0), "a rabiola da recém-subida não é fatiada")
	assert_false(_fatiou(4.0, 0.0), "a recém-subida também não fatia ninguém")


func test_distancia_minima_para_subir() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 60:
		modo.update(DT)
	var bot: Dictionary = modo.players[1]
	assert_not_null(bot["flyer"], "o bot está com a pipa no ar")
	var b: Vector3 = bot["base"]
	modo.players[0]["base"] = b + Vector3(6.0, 0.0, 0.0)
	assert_near(modo.pipeiro_perto(0), 6.0, 0.01, "você está a 6 m do bot")
	modo.players[0]["base"] = b + Vector3(30.0, 0.0, 0.0)
	assert_near(modo.pipeiro_perto(0), 30.0, 0.01, "longe")
	# o bot espera você se afastar para colocar a dele no alto
	modo.distancia_minima = 15.0
	modo.largada_da_mao = true
	modo.world.remove_flyer(bot["flyer"])
	bot["flyer"] = null
	bot["espera"] = 0.01
	modo.players[0]["base"] = b + Vector3(5.0, 0.0, 0.0)
	for i in 120:
		modo.update(DT)
	assert_true(bot["flyer"] == null, "com você colado, o bot não sobe")
	modo.players[0]["base"] = b + Vector3(25.0, 0.0, 0.0)
	for i in 180:
		modo.update(DT)
	assert_not_null(bot["flyer"], "você se afastou: o bot sobe a dele")


func test_jogo_liga_a_protecao_ao_subir() -> void:
	var modo := FreeMode.new(1, 3, false)
	modo.protecao_subida = 4.0
	modo.distancia_minima = 15.0
	modo.players[0]["base"] = Vector3(200.0, 0.0, 200.0)
	modo.launch_you(-1, -1, true)
	for i in 30:
		modo.subir(DT)
		modo.update(DT)
	var eu := modo.you()
	assert_not_null(eu)
	assert_true(eu.protecao > 3.5, "subindo: protegida (%.2f)" % eu.protecao)
