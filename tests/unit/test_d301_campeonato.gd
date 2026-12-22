extends "res://tests/test_case.gd"
## D-301: Campeonato 5 contra 5. Um time de cada lado da parede de luz azul,
## corte no time de lá vale ponto, 50 ganha; prêmio: Kcoins, troféu e a pipa
## exclusiva. Os bots só atacam o outro time (mesmos comandos do jogador).

const FreeMode := preload("res://game/modes/free_mode.gd")
const Economia := preload("res://game/loja/economia.gd")
const Bairro := preload("res://game/world/bairro.gd")


func _modo() -> FreeMode:
	var m := FreeMode.new(3, 7, false)
	m.iniciar_campeonato()
	return m


func test_dois_times_de_cinco_um_de_cada_lado() -> void:
	var m := _modo()
	assert_eq(m.players.size(), 10, "você e 9 bots")
	var n := [0, 0]
	for i in m.players.size():
		var t := m.time_de(i)
		n[t] += 1
		var x := (m.players[i]["base"] as Vector3).x
		if t == 0:
			assert_true(x < FreeMode.MEIO_X, "%d do azul do lado de cá (x %.1f)" % [i, x])
		else:
			assert_true(x > FreeMode.MEIO_X, "%d do vermelho do lado de lá (x %.1f)" % [i, x])
	assert_eq(n, [5, 5], "5 contra 5")
	assert_eq(m.time_de(0), 0, "você no azul")
	assert_false(m.bots_no_chao, "ninguém andando pelo chão (não cruza a parede)")


func test_bots_so_atacam_o_outro_time() -> void:
	var m := _modo()
	for k in 60 * 8:
		m.update(1.0 / 60.0)
	var alvos := 0
	for rodada in 40:
		for i in range(1, m.players.size()):
			var p: Dictionary = m.players[i]
			var f: Flyer = p["flyer"]
			if f == null or p["bot"] == null:
				continue
			p["humor_t"] = 0.0
			m._humor_do_bot(i, p, f, p["bot"], 0.1)
			var a := int(p.get("alvo", -1))
			if a >= 0:
				alvos += 1
				assert_false(m.aliados(i, a), "bot %d mirou o parceiro %d" % [i, a])
	assert_true(alvos > 50, "os bots atacam (%d alvos)" % alvos)


func test_placar_e_vencedor() -> void:
	var m := _modo()
	m._ponto_do_campeonato(0, 1)   # você corta um vermelho
	assert_eq(m.placar_times, [1, 0])
	m._ponto_do_campeonato(2, 4)   # fogo amigo: não vale
	assert_eq(m.placar_times, [1, 0], "corte no parceiro não vale ponto")
	m._ponto_do_campeonato(3, 0)
	assert_eq(m.placar_times, [1, 1])
	for k in FreeMode.META_CAMPEONATO - 1:
		m._ponto_do_campeonato(5, 2)
	assert_eq(m.vencedor_campeonato, 1, "o vermelho chegou a 50")
	var fim := false
	for e in m.take_screen_events():
		if e["type"] == "campeonato_fim":
			fim = true
			assert_eq(int(e["vencedor"]), 1)
	assert_true(fim, "avisa o fim")
	m._ponto_do_campeonato(0, 1)
	assert_eq(int(m.placar_times[0]), 1, "depois do fim o placar para")
	assert_eq(m.vencedor_campeonato, 1, "o vencedor fica")


func test_premio_trofeu_e_pipa_exclusiva() -> void:
	var arq := "user://carteira_teste_d301.json"
	var e := Economia.new(arq)
	var ex := Economia.pipa_exclusiva()
	assert_true(ex >= 0, "existe a pipa do campeão")
	assert_false(Economia.kit_pipas().has(ex), "não vem no kit")
	assert_true(e.comprar("pipa", ex) != "", "não se compra")
	assert_false(e.tem_pipa(ex))
	var antes := e.kcoins
	var q := e.premiar_campeonato(true)
	assert_eq(q, Economia.PREMIO_CAMPEAO)
	assert_eq(e.kcoins, antes + Economia.PREMIO_CAMPEAO, "Kcoins do campeão")
	assert_eq(e.trofeus, 1, "troféu")
	assert_true(e.tem_pipa(ex), "pipa exclusiva liberada")
	e.salvar_agora()
	var e2 := Economia.new(arq)
	e2.carregar()
	assert_eq(e2.trofeus, 1, "o troféu fica salvo")
	assert_eq(e2.premiar_campeonato(false), Economia.PREMIO_PARTICIPOU, "quem perde ganha um agrado")
	assert_eq(e2.trofeus, 1, "perder não dá troféu")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))


func test_partida_de_campeonato() -> void:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.set("_mapa", "campo")
	raiz.call("_trocar_modo_jogo")
	assert_true(bool(raiz.get("_campeonato")), "modo campeonato")
	assert_true(String(raiz.get("_mapa")) != "campo", "campeonato nas lajes")
	raiz.call("_jogar")
	var modo = raiz.get("modo")
	assert_true(bool(modo.campeonato), "começou")
	assert_eq((raiz.get("_corpos") as Array).size(), 10, "10 pipeiros")
	var muro := raiz.get("_muro") as MeshInstance3D
	assert_not_null(muro, "a parede de luz")
	assert_near(muro.global_position.x, FreeMode.MEIO_X, 0.01, "no meio")
	# o fim dá o prêmio uma vez só
	var eco = raiz.get("economia")
	var t0 := int(eco.trofeus)
	raiz.call("_fim_do_campeonato", 0, [50, 31])
	raiz.call("_fim_do_campeonato", 0, [50, 31])
	assert_eq(int(eco.trofeus), t0 + 1, "um troféu")
	assert_not_null(raiz.find_child("VoltarLobby", true, false), "botão para voltar")
	raiz.free()


## D-302: parceiro não corta parceiro. As linhas de quem está em voo no mesmo
## time passam uma pela outra (não se encostam, não gastam, não laçam); do
## outro time continuam brigando.
func _cruzar(fa: Flyer, fb: Flyer) -> void:
	for par in [[fa, Vector3(-5, 1, 0), Vector3(5, 20, -20)], [fb, Vector3(5, 1, 0), Vector3(-5, 20, -20)]]:
		var f: Flyer = par[0]
		var n := f.line.pos.size()
		for k in n:
			var p: Vector3 = (par[1] as Vector3).lerp(par[2], float(k) / float(n - 1))
			f.line.pos[k] = p
			f.line.prev[k] = p


func test_parceiro_nao_corta_parceiro() -> void:
	var m := _modo()
	for k in 60:
		m.update(1.0 / 60.0)
	var fa: Flyer = m.players[2]["flyer"]
	var fb: Flyer = m.players[4]["flyer"]
	var fv: Flyer = m.players[1]["flyer"]
	assert_eq(fa.equipe, 0, "azul")
	assert_eq(fb.equipe, 0, "azul")
	assert_eq(fv.equipe, 1, "vermelho")
	var cs = m.world.combat
	_cruzar(fa, fb)
	cs.solve([fa, fb], [], 1.0 / 120.0)
	assert_eq(int(cs.contacts_last_step), 0, "parceiros: as linhas não se encostam")
	_cruzar(fa, fv)
	cs.solve([fa, fv], [], 1.0 / 120.0)
	assert_true(int(cs.contacts_last_step) > 0, "time de lá: as linhas se encostam (briga)")
	# uma pipa nova (relançada) entra no time
	m._lancar(2, 30.0)
	assert_eq((m.players[2]["flyer"] as Flyer).equipe, 0, "relançou no mesmo time")
	# fora do campeonato tudo volta a se encostar
	m.encerrar_campeonato()
	assert_eq(fb.equipe, -1, "sem time")


## Muitos minutos de campeonato: nenhum corte entre parceiros.
func test_campeonato_sem_fogo_amigo() -> void:
	var m := _modo()
	var amigos := 0
	var cortes := 0
	for k in 120 * 150:
		m.update(1.0 / 120.0)
		for e in m.world.combat.events:
			pass
		for msg in m.take_messages() if m.has_method("take_messages") else []:
			if String(msg).begins_with("Fogo amigo"):
				amigos += 1
	cortes = int(m.placar_times[0]) + int(m.placar_times[1])
	print("      [campeonato] 150 s: %d pontos (azul %d × %d vermelho), fogo amigo %d" % [cortes, m.placar_times[0], m.placar_times[1], amigos])
	assert_eq(amigos, 0, "parceiro nunca corta parceiro")
