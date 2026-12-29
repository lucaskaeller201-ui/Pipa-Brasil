extends "res://tests/test_case.gd"
## "Manda busca": aparar a pipa avoada e trazer para a mão (regras da D-029:
## só embola mandando linha em contato; puxada rápida decepa; devagar traz).
##
## Montagem determinística: o pipeiro A (que vai aparar) voa normalmente; o
## pipeiro B fica 15 m atrás de A, no mesmo alinhamento do vento, com a pipa
## bem acima da linha de A. A linha de B é cortada no meio: a pipa de B sai
## avoada vento abaixo e os 15 m de linha pendurados nela caem sobre a linha
## de A lá no alto, longe da mão. (Se a ponta solta chegar na mão de quem está
## embaixo, a pipa já conta como aparada: a linha dela está na mão.)

const DT := 1.0 / 120.0


func _montagem(com_aparador := true) -> SimWorld:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	if com_aparador:
		w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(0.0, 0.0, 0.0), 30.0, 30.0, 0.0, true)
	w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(0.0, 0.0, 15.0), 30.0, 30.0, 0.0, true)
	# D-199: o balanço da avoada (esteira) deixa o caminho dela caótico; estes
	# testes conferem as regras do aparo num caminho exato. (A taxa de embolar
	# com e sem o balanço é parecida: 7 e 9 em 27 montagens variadas.)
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


## Espera a avoada encostar e embolar na linha de A, com A mandando linha.
func _embolar(w: SimWorld) -> bool:
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	b.cut_line(12)
	# Espera encostar; aí manda linha (gira) enquanto está encostado.
	var mandando := 0.0
	var em_contato_mandando := 0
	for i in roundi(15.0 / DT):
		w.step(DT)
		if w.combat.contacts_last_step > 0 and mandando <= 0.0:
			mandando = 3.0
		if mandando > 0.0:
			a.input.haul_speed = -0.3   # manda pouca linha: a pipa gira e a linha continua encostada
			mandando -= DT
			if w.combat.contacts_last_step > 0:
				em_contato_mandando += 1
		else:
			a.input.clear()
		if b.caught_by != null:
			break
	a.input.clear()
	print("      [embolar] passos em contato mandando linha: %d; modo do giro de A: %d" % [em_contato_mandando, a.kite.spin_mode])
	return b.caught_by == a


## D-304 (inverte a D-029/D-178): pegou na linha ou na rabiola da avoada, já
## enganchou — sem precisar mandar linha nem girar.
func test_so_encostar_ja_engancha() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	b.cut_line(12)
	var encostou := false
	var pegou := false
	for i in roundi(10.0 / DT):
		w.step(DT)
		if w.combat.contacts_last_step > 0:
			encostou = true
		if b.caught_by == a:
			pegou = true
			break
	print("      [só encostar] encostou: %s; enganchou: %s" % [encostou, pegou])
	assert_true(encostou)
	assert_true(pegou, "encostou, enganchou (sem mandar linha)")


func test_mandando_linha_em_contato_embola() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var t0 := w.time
	assert_true(_embolar(w), "mandando linha com a avoada encostada, embola")
	print("      [embolou] %.1f s depois do corte" % (w.time - t0))
	assert_eq(a.holding, 1)
	assert_eq(_eventos_do_tipo(w.combat.take_events(), "enroscou").size(), 1)


func test_puxar_devagar_traz_para_a_mao() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	var linha_antes := a.line_length()
	a.input.reel_in = true   # 1,2 m/s: devagar
	var aparou_em := -1.0
	var giro_max := 0.0
	var giro_plano := 0.0
	var pela_rabiola := false
	for i in roundi(40.0 / DT):
		w.step(DT)
		pela_rabiola = pela_rabiola or b.caught_by_tail
		if i > 120 and not b.captured:
			giro_max = maxf(giro_max, rad_to_deg(b.kite.angular_velocity.length()))
			var n := b.kite.rotation * Vector3(0.0, 0.0, 1.0)
			giro_plano = maxf(giro_plano, absf(rad_to_deg(b.kite.angular_velocity.dot(n))))
		if b.captured:
			aparou_em = i * DT
			break
	var eventos := _eventos_do_tipo(w.combat.take_events(), "aparada")
	print("      [manda busca] aparada %.1f s depois de começar a recolher; linha %.1f → %.1f m; giro máximo da rebocada %.0f°/s" % [
		aparou_em, linha_antes, a.line_length(), giro_max])
	assert_true(aparou_em > 0.0, "puxando devagar, a pipa embolada chega na mão")
	assert_eq(eventos.size(), 1)
	assert_eq(a.catches, 1)
	assert_eq(a.holding, 0)
	print("      [manda busca] giro da rebocada no próprio plano: até %.1f°/s; pela rabiola também: %s" % [giro_plano, pela_rabiola])
	if not pela_rabiola:
		# D-304: enganchada também pela rabiola ela vem rodando (D-053)
		assert_true(giro_max < 200.0, "a rebocada não gira como furacão (%.0f°/s)" % giro_max)
		assert_true(giro_plano < 5.0, "a aparada vem reta, sem rodar (D-037) (%.1f°/s)" % giro_plano)
	assert_true(w.is_finite_state())


func test_puxar_rapido_decepa_e_a_avoada_escapa() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	var soltos_antes := w.loose_chains.size()
	a.input.haul_speed = 6.0
	w.step(DT)
	w.step(DT)
	var no_tranco := _eventos_do_tipo(w.combat.take_events(), "decepou").size()
	assert_eq(no_tranco, 0, "um tranco curto não decepa")
	for i in roundi(1.0 / DT):
		w.step(DT)
	a.input.clear()
	var eventos := _eventos_do_tipo(w.combat.take_events(), "decepou")
	print("      [decepou] eventos %d; pedaços soltos %d → %d" % [eventos.size(), soltos_antes, w.loose_chains.size()])
	assert_eq(eventos.size(), 1, "a puxada rápida decepa")
	assert_true(b.caught_by == null, "a avoada escapa")
	assert_eq(a.holding, 0)
	assert_true(w.loose_chains.size() > soltos_antes, "o pedaço decepado cai solto")
	for i in 240:
		w.step(DT)
	assert_true(w.is_finite_state())


func test_avoada_sem_ninguem_embaixo_e_pipa_perdida() -> void:
	var w := _montagem(false)
	var b: Flyer = w.flyers[0]
	b.cut_line(12)
	var perdida := false
	for i in roundi(30.0 / DT):
		w.step(DT)
		if b.lost:
			perdida = true
			break
	var eventos := _eventos_do_tipo(w.combat.take_events(), "perdida")
	print("      [perdida] caiu no chão em %.1f s, %.1f m vento abaixo" % [w.time - 15.0, -b.kite.position.z])
	assert_true(perdida)
	assert_eq(eventos.size(), 1)
	assert_true(b.caught_by == null)


func test_bot_traz_a_pipa_embolada_sem_decepar() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	var bot := BotPilot.new(BotDifficulty.create(BotDifficulty.Level.NORMAL), 3)
	var aparou := false
	for i in roundi(60.0 / DT):
		bot.update(a, w.time)
		w.step(DT)
		if b.captured:
			aparou = true
			break
	print("      [bot manda busca] aparou: %s em %.1f s" % [aparou, w.time - 15.0])
	assert_true(aparou, "o bot sente a pipa embolada e recolhe devagar até a mão")


func test_quem_aparou_e_cortado_a_avoada_se_solta() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var embolou := _embolar(w)
	assert_true(embolou)
	a.cut_line(2)
	w.step(DT)
	assert_true(b.caught_by == null, "sem a linha de A, nada segura a avoada")
	assert_eq(w.combat.links.size(), 0)



func test_avoada_desce_devagar_e_da_tempo_de_aparar() -> void:
	var w := _montagem(false)
	var b: Flyer = w.flyers[0]
	var p0 := b.kite.position
	b.cut_line(12)
	_rodar_seg(w, 5.0)
	var p1 := b.kite.position
	var longe := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	print("      [avoada] em 5 s andou %.1f m e desceu %.1f m" % [longe, p0.y - p1.y])
	assert_true(longe < 22.0, "não vai embora rápido demais (%.1f m em 5 s)" % longe)
	assert_true(longe > 2.0, "mas também não fica parada (%.1f m em 5 s)" % longe)


func _rodar_seg(w: SimWorld, s: float) -> void:
	for i in roundi(s / DT):
		w.step(DT)


## D-044: puxando num ritmo normal (3 m/s) a aparada vem, não decepa.
func test_puxar_normal_nao_decepa() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	a.input.haul_speed = 3.0
	for i in roundi(2.0 / DT):
		w.step(DT)
	a.input.clear()
	var eventos := _eventos_do_tipo(w.combat.take_events(), "decepou")
	assert_eq(eventos.size(), 0, "puxar normal não decepa")
	assert_true(b.caught_by == a or b.captured, "a avoada continua no aparo")


## D-044: tenteando sem parar uns 3 s, a avoada sai do aparo.
func test_tentear_sai_do_aparo() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	var soltou := -1.0
	var t0 := w.time
	for k in 20:
		a.input.kick_side = 1.0 if k % 2 == 0 else -1.0
		a.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, w.time)
		for i in roundi(0.3 / DT):
			w.step(DT)
		if b.caught_by == null and not b.captured:
			soltou = w.time - t0
			break
	print("      [sair do aparo] soltou depois de %.1f s tenteando" % soltou)
	# D-304: sem cola, tenteando ela pode desenrolar e escapar antes dos 3 s
	assert_true(soltou > 0.0 and soltou <= 4.5, "sai do aparo tenteando (até uns 3 s) (%.1f s)" % soltou)
	var ev := w.combat.take_events()
	assert_true(_eventos_do_tipo(ev, "soltou").size() + _eventos_do_tipo(ev, "escapou").size() >= 1)


## D-053: aparada pela rabiola vem rodando em volta do eixo; pela linha, reta.
func test_aparada_pela_rabiola_vem_rodando() -> void:
	var giro_rabiola := _giro_rebocada(true)
	var giro_linha := _giro_rebocada(false)
	print("      [aparada] giro em volta do eixo: pela rabiola %.0f°/s, pela linha %.0f°/s" % [giro_rabiola, giro_linha])
	# D-349: rodando devagar (era 300 °/s, "furacão" para o Lucas; agora 120)
	assert_true(giro_rabiola > 60.0 and giro_rabiola < 170.0, "pela rabiola vem rodando devagar (%.0f°/s)" % giro_rabiola)
	assert_true(giro_linha < 40.0, "pela linha vem sem rodar (%.0f°/s)" % giro_linha)


func _giro_rebocada(pela_rabiola: bool) -> float:
	var w := _montagem(true)
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	b.cut_line(12)
	b.caught_by = a
	# um embolo de verdade, pela rabiola ou pela linha da avoada
	var pedaco: ParticleChain = b.tail if pela_rabiola else b.trailing_line
	w.combat.links.append({"avoada": b, "chain": pedaco, "idx": mini(3, pedaco.size() - 1), "catcher": a,
		"cchain": a.line, "m": a.line.rest_total() * 0.5, "captured": false})
	var soma := 0.0
	var n := 0
	for i in roundi(2.0 / DT):
		w.step(DT)
		if i > 60:
			var eixo := b.kite.rotation * Vector3.UP
			soma += absf(rad_to_deg(b.kite.angular_velocity.dot(eixo)))
			n += 1
	assert_true(w.is_finite_state())
	return soma / maxf(1.0, n)


## D-056: abraçando (puxando forte) com a linha em cima da rabiola de uma pipa
## em voo, a rabiola dela é fatiada — sem ela estar avoada. (O contato em si é
## o mesmo de sempre; aqui ele é informado direto a cada passo.)
func test_fatiar_a_rabiola_de_quem_esta_voando() -> void:
	var r := _fatiar(6.0)
	assert_true(bool(r["fatiou"]), "fatiou a rabiola")
	assert_false(bool(r["cortada"]), "a pipa do rival continua voando")
	assert_true(int(r["depois"]) < int(r["antes"]), "sobrou um pedaço da rabiola (%d de %d pontos)" % [r["depois"], r["antes"]])


func test_puxar_devagar_nao_fatia_a_rabiola() -> void:
	var r := _fatiar(2.0)
	assert_false(bool(r["fatiou"]), "devagar não fatia")
	assert_eq(int(r["depois"]), int(r["antes"]))


func _fatiar(velocidade: float) -> Dictionary:
	var w := _montagem(true)
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var antes := b.tail.size()
	a.input.haul_speed = velocidade
	var fatiou := false
	for i in roundi(1.5 / DT):
		if a.kite.spin_mode == KiteBody.SpinMode.SPIN_LOCK and a.line_rate > KiteCombatSystem.DECEPAR_RAPIDO:
			w.combat._fatia_want[b] = [b.tail, b.tail.size() / 2, a]
		w.step(DT)
		for e in w.combat.take_events():
			if e["type"] == "fatiou" and bool(e["voando"]):
				fatiou = true
		if fatiou:
			break
	a.input.clear()
	assert_true(w.is_finite_state())
	return {"fatiou": fatiou, "cortada": b.cut, "antes": antes, "depois": b.tail.size()}


## D-061: já no seu aparo pela linha, dá para embolar também pela rabiola.
func test_aparada_pela_linha_tambem_embola_pela_rabiola() -> void:
	var w := _montagem(true)
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	assert_eq(b.caught_by, a)
	var primeiro: ParticleChain = w.combat.links[0]["chain"]
	var outro: ParticleChain = b.tail if primeiro != b.tail else b.trailing_line
	assert_not_null(outro, "a avoada tem o outro pedaço")
	# o embolo do outro pedaço já formado (o contato em si é o de sempre)
	var chave := [b.get_instance_id(), a.get_instance_id(), outro.get_instance_id()]
	w.combat._tangle[chave] = {"t": KiteCombatSystem.TANGLE_TIME + 0.1, "last": w.time, "av": b, "ct": a,
		"chain": outro, "idx": 2, "cchain": a.line, "m": 1.0}
	a.input.haul_speed = -1.0   # mandando linha (girando)
	w.step(DT)
	a.input.clear()
	var dela := 0
	for l in w.combat.links:
		if l["avoada"] == b:
			dela += 1
	assert_eq(dela, 2, "presa pela linha e pela rabiola")
	if outro == b.tail:
		w.step(DT)
		assert_true(b.caught_by_tail, "presa pela rabiola: vem rodando")
	# D-107: trazida até a mão, é UMA aparada (não uma por embolo)
	w.combat.take_events()
	a.input.haul_speed = 3.0
	var aparadas := 0
	for i in roundi(20.0 / DT):
		w.step(DT)
		aparadas += _eventos_do_tipo(w.combat.take_events(), "aparada").size()
		if b.captured:
			for k in 30:
				w.step(DT)
				aparadas += _eventos_do_tipo(w.combat.take_events(), "aparada").size()
			break
	a.input.clear()
	print("      [uma aparada] chegou: %s; avisos de aparada: %d; aparadas de A: %d" % [b.captured, aparadas, a.catches])
	assert_true(b.captured, "chegou na mão")
	assert_eq(aparadas, 1, "um aviso só")
	assert_eq(a.catches, 1, "conta uma pipa só")
	assert_true(w.is_finite_state())


## D-105: mandando linha com a avoada no aparo, o embolo firma; aí dá para
## trazer na braçada rápida (5,5 m/s) sem decepar.
func test_embolo_firme_aguenta_puxada_rapida() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	var f0 := w.combat.firmeza(b)
	a.input.haul_speed = -1.0   # manda linha: a pipa gira e o embolo aperta
	for i in roundi(2.5 / DT):
		w.step(DT)
	a.input.clear()
	var f1 := w.combat.firmeza(b)
	w.combat.take_events()
	a.input.haul_speed = 5.5
	var decepou := 0
	for i in roundi(2.0 / DT):
		w.step(DT)
		decepou += _eventos_do_tipo(w.combat.take_events(), "decepou").size()
		if b.captured:
			break
	a.input.clear()
	print("      [embolo firme] firmeza %.1f → %.1f; limite de decepar %.1f m/s; decepou %d; aparada %s" % [
		f0, f1, w.combat.decepar_rapido(b) if not b.captured else 0.0, decepou, b.captured])
	assert_true(f1 >= KiteCombatSystem.FIRMEZA_AVISO, "mandando linha o embolo firmou (%.1f)" % f1)
	assert_eq(decepou, 0, "embolo firme: a braçada rápida não decepa")
	assert_true(b.caught_by == a or b.captured, "a avoada continua vindo")


## D-304 (substitui a D-105 "desce mais rápido"): enganchada com meia volta,
## a avoada escorrega pela sua linha quando você puxa rápido (sem cola), mas
## não cai; com duas voltas ou mais ela vem junto com a linha, sem escorregar.
func test_avoada_desce_pela_linha_mais_rapido_que_a_puxada() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	var l: Dictionary = w.combat.links[0]
	var falta0 := a.line.rest_total() - float(l["m"])
	var linha0 := a.line_length()
	a.input.haul_speed = 3.0
	for i in roundi(1.0 / DT):   # 1 s: ainda longe da mão (a 3 m ela já conta como aparada)
		w.step(DT)
	a.input.clear()
	assert_false(b.captured, "em 1 s ainda não chegou")
	var recolheu := linha0 - a.line_length()
	var falta1 := a.line.rest_total() - float(l["m"])
	print("      [desce pela linha] faltava %.1f m até a mão, falta %.1f m; linha recolhida %.1f m; voltas %.2f" % [falta0, falta1, recolheu, float(l.get("voltas", 0.0))])
	assert_true(b.caught_by == a, "escorregou mas continua enganchada")


## D-150: a avoada no aparo de outro pipeiro pode ser tirada dele (decepada)
## por quem passa abraçando, como uma pipa normal; antes, quem não era o dono
## do aparo nem encostava nela.
func test_tirar_a_pipa_do_aparo_de_outro() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w), "A aparou a avoada")
	var c := w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3(8.0, 0.0, 0.0), 30.0, 30.0, 0.0, true)
	c.esteira = false
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	c.kite.spin_mode = KiteBody.SpinMode.SPIN_LOCK
	c.line_rate = KiteCombatSystem.DECEPAR_RAPIDO + 1.0
	assert_true(KiteCombatSystem.abracando(c), "C passa abraçando")
	assert_true(KiteCombatSystem.pode_decepar(b, c), "C pode tirar a avoada do aparo de A")
	assert_false(KiteCombatSystem.pode_decepar(b, b), "ninguém decepa a si mesmo")
	b.lost = true
	assert_false(KiteCombatSystem.pode_decepar(b, c), "pipa perdida (no chão) não")


## D-152: no aparo a pipa continua no alto: a linha dela entra no relô
## comandada por quem aparou. Monta: A aparou a avoada B; C voando ao lado; a
## linha de B laçada com a de C (o laço começa feito, como em test_laco).
var C_ACIMA := 0.0
var C_ALEM := 12.0


func _aparo_com_relo() -> SimWorld:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w), "A aparou a avoada")
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	# C sobe de um lugar em que a linha dela passa pelo meio da linha da aparada
	var meio := b.trailing_line.pos[b.trailing_line.size() / 2]
	var el := deg_to_rad(30.0)
	var s_m := meio.y / sin(el)
	var base_c := Vector3(meio.x, 0.0, meio.z + s_m * cos(el))
	# D-174: a linha de C cruza a da aparada apertando (sem ímã: o laço só
	# existe enquanto as linhas se apertam)
	var c := w.add_flyer(KiteDefinition.raia_laboratorio(), base_c, s_m + C_ALEM, 30.0 + C_ACIMA, 0.0, true)
	c.esteira = false
	for k in roundi(0.3 / DT):
		w.step(DT)
	assert_true(b.caught_by == a, "ainda no aparo de A")
	assert_true(KiteCombatSystem.piloto_da_linha(b, b.trailing_line) == a, "quem comanda a linha da aparada é quem aparou")
	assert_true(KiteCombatSystem.piloto_da_linha(c, c.line) == c)
	# o laço começa no ponto em que as duas linhas estão mais perto
	var lb := b.trailing_line
	var lc := c.line
	var melhor := INF
	var ma := 0.0
	var mb := 0.0
	for i in lb.size() - 1:
		for j in lc.size() - 1:
			var st := LineContact.closest_params(lb.pos[i], lb.pos[i + 1], lc.pos[j], lc.pos[j + 1])
			var d := lb.pos[i].lerp(lb.pos[i + 1], st.x).distance_to(lc.pos[j].lerp(lc.pos[j + 1], st.y))
			if d < melhor:
				melhor = d
				ma = lb.material_coordinate(i, st.x)
				mb = lc.material_coordinate(j, st.y)
	var sozinho := false
	for e in w.combat.engagements:
		if (e["a"] == b and e["b"] == c) or (e["a"] == c and e["b"] == b):
			sozinho = true
	print("      [aparo] linhas a %.1f m; laçou sozinho: %s" % [melhor, sozinho])
	if not sozinho:
		w.combat.engagements.append({"a": b, "b": c, "pa": a, "pb": c, "ca": lb, "cb": lc, "ma": ma, "mb": mb})
	for k in roundi(1.0 / DT):   # o laço assenta (ninguém corre linha)
		w.step(DT)
	return w


## D-174: sem ímã, se a linha de C e a da aparada se separam o laço some;
## o tempo do relô de verdade é testado em test_laco (linhas cruzadas). Aqui
## vale a regra do D-152: quem comanda a linha da aparada é quem aparou, e o
## laço gasto até o fim rompe a linha certa, com o aviso certo.
func _laco_aparada_c(w: SimWorld) -> Dictionary:
	var b: Flyer = w.flyers[1]
	var c: Flyer = w.flyers[2]
	for e in w.combat.engagements:
		if (e["a"] == b and e["b"] == c) or (e["a"] == c and e["b"] == b):
			return e
	return {}


func test_tira_do_aparo_cortando_a_linha_da_aparada() -> void:
	var w := _aparo_com_relo()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var c: Flyer = w.flyers[2]
	var e := _laco_aparada_c(w)
	if e.is_empty():
		e = {"a": b, "b": c, "pa": a, "pb": c, "ca": b.trailing_line, "cb": c.line, "ma": b.trailing_line.rest_total() * 0.5, "mb": c.line.rest_total() * 0.5}
		w.combat.engagements.append(e)
	w.combat._solve_engagements(DT, 0.0)
	e["ia"] = int(e.get("ia", 1))
	e["ib"] = int(e.get("ib", 1))
	# a linha da aparada gastou no relô com C
	var lado_aparada := "wa" if e["a"] == b else "wb"
	e[lado_aparada] = b.trailing_line.strength + 0.01
	e["wa" if lado_aparada == "wb" else "wb"] = 0.0
	w.combat.take_events()
	w.combat.check_breaks(w.flyers, w.loose_chains)
	var tirou := _eventos_do_tipo(w.combat.take_events(), "tirou_do_aparo")
	print("      [aparo] tirou do aparo: %s; C cortado: %s" % [not tirou.is_empty(), c.cut])
	assert_false(c.cut, "quem corre linha não perde")
	assert_true(b.caught_by == null, "a pipa saiu do aparo de A")
	assert_eq(tirou.size(), 1, "aviso de que tiraram do aparo")
	assert_eq(int(tirou[0]["by"]), c.id, "quem tirou foi C")
	assert_eq(int(tirou[0]["catcher"]), a.id, "do aparo de A")
	assert_false(a.cut, "A continua voando")
	assert_eq(a.holding, 0, "A não segura mais nada")
	assert_true(w.is_finite_state())


func test_corta_com_a_linha_da_pipa_no_aparo() -> void:
	var w := _aparo_com_relo()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	var c: Flyer = w.flyers[2]
	var e := _laco_aparada_c(w)
	if e.is_empty():
		e = {"a": b, "b": c, "pa": a, "pb": c, "ca": b.trailing_line, "cb": c.line, "ma": b.trailing_line.rest_total() * 0.5, "mb": c.line.rest_total() * 0.5}
		w.combat.engagements.append(e)
	w.combat._solve_engagements(DT, 0.0)
	e["ia"] = int(e.get("ia", 1))
	e["ib"] = int(e.get("ib", 1))
	assert_true(KiteCombatSystem.piloto(e, "a" if e["a"] == b else "b") == a, "quem comanda a aparada no relô é A")
	# a linha de C gastou no relô com a aparada
	var lado_c := "wa" if e["a"] == c else "wb"
	e[lado_c] = c.line.strength + 0.01
	e["wa" if lado_c == "wb" else "wb"] = 0.0
	w.combat.take_events()
	w.combat.check_breaks(w.flyers, w.loose_chains)
	var cortes := _eventos_do_tipo(w.combat.take_events(), "ruptura")
	print("      [aparo] C cortado: %s; aparada ainda no aparo: %s" % [c.cut, b.caught_by == a])
	assert_true(c.cut, "a linha da aparada cortou C")
	assert_true(b.caught_by == a, "e a aparada continua no aparo de A")
	assert_false(cortes.is_empty())
	assert_eq(int(cortes[0]["by"]), a.id, "o corte é de A (quem comanda a aparada)")
	assert_true(w.is_finite_state())


func test_a_sua_aparada_nao_briga_com_voce() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	assert_true(_embolar(w))
	while b.cut_age < KiteCombatSystem.DECEPAR_GRACE + 0.1:
		w.step(DT)
	for k in roundi(3.0 / DT):
		w.step(DT)
		for e in w.combat.engagements:
			assert_false(KiteCombatSystem.piloto(e, "a") == KiteCombatSystem.piloto(e, "b"), "sem laço consigo mesmo")
	assert_true(b.caught_by == a)


## D-162: fora do aparo, puxando (recolhendo) por cima da linha da avoada, ela
## é fatiada logo (não fica grudada) e o pedaço de fora cai separado.
func test_puxando_fatia_a_linha_da_avoada_fora_do_aparo() -> void:
	var w := _montagem()
	var a: Flyer = w.flyers[0]
	var b: Flyer = w.flyers[1]
	b.cut_line(12)
	var soltos0 := w.loose_chains.size()
	var fatiou := false
	var puxou := 0.0
	for i in roundi(14.0 / DT):
		w.step(DT)
		if b.cut_age > KiteCombatSystem.FATIAR_AVOADA_GRACA and w.combat.contacts_last_step > 0:
			a.input.haul_speed = 3.0
		if a.input.haul_speed > 0.0:
			puxou += DT
		if not _eventos_do_tipo(w.combat.take_events(), "decepou").is_empty():
			fatiou = true
			break
		if puxou > 2.0:
			break
	a.input.clear()
	print("      [fatiar avoada] fatiou: %s depois de %.2f s puxando" % [fatiou, puxou])
	assert_true(fatiou, "puxando em cima da linha da avoada, fatia")
	assert_true(puxou < 1.0, "fatia rápido (não gruda)")
	assert_true(b.caught_by == null, "não aparou")
	assert_true(w.loose_chains.size() > soltos0, "o pedaço de fora caiu solto")


## D-162: um pedaço de linha solto caindo em cima da sua linha (com a pipa
## voando) é fatiado em dois e as pontas se separam.
func test_pedaco_solto_e_fatiado_e_as_pontas_se_separam() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0)
	var a := w.add_flyer(KiteDefinition.raia_laboratorio(), Vector3.ZERO, 30.0, 30.0, 0.0, true)
	a.esteira = false
	for i in roundi(10.0 / DT):
		w.step(DT)
	var m := a.line.pos.size() / 2
	var p := a.line.pos[m]
	var t := (a.line.pos[m + 1] - a.line.pos[m - 1]).normalized()
	var lado := t.cross(Vector3.UP).normalized()
	var solta := ParticleChain.new(ParticleChain.Kind.LINE, p + Vector3.UP * 0.06 - lado * 2.0, p + Vector3.UP * 0.06 + lado * 2.0, 16, 0.004, 0.0, a.line.thickness, a.line.drag_coefficient)
	w.loose_chains.append(solta)
	a.input.haul_speed = 2.0
	var fatias := 0
	for i in roundi(3.0 / DT):
		w.step(DT)
		for e in w.combat.take_events():
			if e["type"] == "fatiou_solta":
				fatias += 1
		if fatias > 0:
			break
	a.input.clear()
	print("      [pedaço solto] fatias: %d, pedaços soltos: %d" % [fatias, w.loose_chains.size()])
	assert_true(fatias > 0, "o pedaço solto foi fatiado")
	assert_true(w.loose_chains.size() >= 2, "virou dois pedaços")
	# as pontas se separam (cada uma recua para o seu lado)
	for k in roundi(0.3 / DT):
		w.step(DT)
	var c0: ParticleChain = w.loose_chains[0]
	var c1: ParticleChain = w.loose_chains[1]
	var gap := c0.pos[c0.pos.size() - 1].distance_to(c1.pos[0])
	print("      [pedaço solto] pontas separadas %.2f m depois de 0,3 s" % gap)
	assert_true(gap > 0.15, "as pontas se separaram")
