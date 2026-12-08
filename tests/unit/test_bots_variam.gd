extends "res://tests/test_case.gd"
## D-149: cada partida tem bots diferentes (semente), o bot com a pipa presa
## numa casa tenta soltar com os comandos do jogador e desiste se não der, e a
## linha da avoada que você pega é calculada como a sua.

const DT := 1.0 / 60.0


func _perfis(modo: FreeMode) -> Array:
	var out := []
	for i in range(1, modo.players.size()):
		out.append(String(modo.players[i]["profile"]))
	return out


func test_cada_partida_os_jeitos_mudam() -> void:
	var a := _perfis(FreeMode.new(6, 1, false, true))
	var b := _perfis(FreeMode.new(6, 4, false, true))
	print("      [bots] semente 1: %s | semente 4: %s" % [a, b])
	assert_eq(_perfis(FreeMode.new(6, 4, false)), _perfis(FreeMode.new(6, 1, false)), "sem variar (testes/capturas), sempre igual")
	assert_true(a != b, "outra partida, outros jeitos")


func test_no_comeco_nao_decidem_todos_juntos() -> void:
	var modo := FreeMode.new(6, 5, false, true)
	modo.update(DT)
	var tempos := {}
	for i in range(1, modo.players.size()):
		tempos[snappedf(float(modo.players[i].get("humor_t", -1.0)), 0.01)] = true
	assert_true(tempos.size() >= 4, "cada bot espera um tempo diferente para decidir")


func test_pipa_presa_tenta_soltar_e_depois_desiste() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 120:
		modo.update(DT)
	var p: Dictionary = modo.players[1]
	var f: Flyer = p["flyer"]
	# presa (encostada num telhado e parada): dá linha e puxa, alternando
	f.kite_snagged = 0.6
	f.kite.velocity = Vector3.ZERO
	var viu_dar := false
	var viu_puxar := false
	for k in 200:
		modo._desenroscar(p, f, DT)
		viu_dar = viu_dar or f.input.haul_speed < 0.0
		viu_puxar = viu_puxar or f.input.haul_speed > 0.0
	assert_true(viu_dar and viu_puxar, "dá linha e puxa (mesmos comandos do jogador)")
	# não soltou em PRESA_DESISTE s: sobe outra
	p["presa"] = FreeMode.PRESA_DESISTE + 0.5
	modo.update(DT)
	assert_true(p["flyer"] != f, "desistiu da presa e subiu outra")
	assert_false(modo.world.flyers.has(f), "a presa saiu do céu")
	for i in 120:
		modo.update(DT)
	assert_true(modo.world.is_finite_state())


func test_voando_parada_no_ceu_nao_conta_como_presa() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 120:
		modo.update(DT)
	var p: Dictionary = modo.players[1]
	var f: Flyer = p["flyer"]
	f.kite_snagged = 0.0
	f.kite.velocity = Vector3.ZERO
	for k in 200:
		modo._desenroscar(p, f, DT)
	assert_eq(float(p.get("presa", 0.0)), 0.0, "sem encostar em nada não está presa")


func test_linha_da_avoada_na_mao_calculada_como_a_sua() -> void:
	var modo := FreeMode.new(1, 3, false)
	modo.passadas_bots = 1
	modo.passadas_extras = 4
	for i in 240:
		modo.update(DT)
	var av := modo.you()
	av.extra_sweeps = 1   # como se fosse uma linha de bot
	av.cut_line(0)
	av.tag = -1
	modo.players[0]["flyer"] = null
	modo.you_on_hand = true
	var tl := av.trailing_line
	var mao := tl.pos[0].lerp(av.pilot.hand_position, 0.3)
	assert_eq(modo.xepar(mao), "segurou")
	assert_eq(av.extra_sweeps, 4, "a linha na sua mão tem as passadas da sua")


## D-211: bot com a pipa baixa e parada (afundada no chão, mesmo com pouca
## linha ou ainda "subindo") não fica preso para sempre: sobe outra.
func test_pipa_afundada_no_chao_o_bot_sobe_outra() -> void:
	var modo := FreeMode.new(1, 3, false)
	for i in 120:
		modo.update(DT)
	var p: Dictionary = modo.players[1]
	var f: Flyer = p["flyer"]
	p["sub"] = true   # mesmo no meio da subida
	# caída no chão, parada
	f.kite_on_ground = true
	f.kite.velocity = Vector3.ZERO
	var t := 0.0
	while t < FreeMode.BAIXA_DESISTE + 1.0 and float(p.get("presa", 0.0)) <= FreeMode.PRESA_DESISTE:
		modo._vigia_baixa(p, f, DT)
		t += DT
	print("      [bots] pipa afundada: o bot desiste em %.1f s" % t)
	assert_true(t <= FreeMode.BAIXA_DESISTE + 0.1, "desiste da pipa baixa e parada")
	assert_false(bool(p["sub"]), "sai da subida que não deu")
	modo.update(DT)
	assert_true(p["flyer"] != f, "e sobe outra")
	for i in 120:
		modo.update(DT)
	assert_true(modo.world.is_finite_state())
	# voando normal (rápida e alta) não conta
	var f2: Flyer = p["flyer"]
	p["baixa"] = 0.0
	f2.kite.velocity = Vector3(3.0, 0.0, 0.0)
	for k in 60:
		modo._vigia_baixa(p, f2, DT)
	assert_eq(float(p["baixa"]), 0.0, "pipa voando não conta como afundada")
