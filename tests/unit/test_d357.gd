extends "res://tests/test_case.gd"
## D-357: muitas avoadas no seu aparo. Todas enroladas no mesmo ponto da sua
## linha, cada par de linha/rabiola delas virava contato e o celular caía para
## 20 FPS (relatório do Lucas: física de 6 para 25 ms). Agora as do mesmo aparo
## não se encostam entre si (cada uma continua presa na sua linha).

const DT := 1.0 / 60.0


func _aparo(grupo: bool, n: int) -> Dictionary:
	var antes := KiteCombatSystem.aparo_em_grupo
	KiteCombatSystem.aparo_em_grupo = grupo
	var m := FreeMode.new(7, 21, false)
	m.vento_do_jogo()
	m.world.substeps = 3
	m.world.leve = true
	m.rabiola_bots = 16
	m.segmento_bots = 2.5
	m.passadas_bots = 1
	m.passadas_extras = 5
	m.put_you_on_hand()
	m.launch_you(0, 0)
	var eu := m.you()
	for i in roundi(20.0 / DT):
		for f in m.world.flyers:
			(f as Flyer).equipe = 1   # ninguém corta ninguém: só o aparo conta
		eu.input.pay_out = eu.line_length() < 60.0
		m.update(DT)
	eu.input.pay_out = false
	var feitos := 0
	for k in range(1, m.players.size()):
		if feitos >= n:
			break
		var f: Flyer = m.players[k]["flyer"]
		if f == null or f.cut or f.line == null:
			continue
		f.cut_line(0)
		f.tag = -1
		m.players[k]["flyer"] = null
		m.players[k]["respawn"] = 999.0
		var idx := mini(eu.line.size() / 2 + feitos, eu.line.size() - 2)
		m.world.combat.links.append({"avoada": f, "chain": f.trailing_line, "idx": mini(3, f.trailing_line.size() - 1),
			"catcher": eu, "cchain": eu.line, "m": float(idx) / float(eu.line.size() - 1), "captured": false, "forca": 1.0,
			"fisico": true, "voltas": 1.0, "angs": [INF, INF], "contato": 0.0, "puxa": 0.0, "aperto": 0.0, "anel": 0.5})
		f.caught_by = eu
		eu.holding += 1
		feitos += 1
	var pares := 0
	var entre := 0
	for i in roundi(4.0 / DT):
		m.update(DT)
		var c := m.world.combat
		for p in c.get("_pairs"):
			var oa: Flyer = (c.get("_owners") as Array)[p[0]]
			var ob: Flyer = (c.get("_owners") as Array)[p[2]]
			pares += 1
			if oa != null and ob != null and oa != ob and oa.caught_by == eu and ob.caught_by == eu:
				entre += 1
	var presas := 0
	for f in m.world.flyers:
		if (f as Flyer).cut and (f as Flyer).caught_by == eu:
			presas += 1
	KiteCombatSystem.aparo_em_grupo = antes
	return {"pares": pares, "entre": entre, "presas": presas, "feitos": feitos, "ok": m.world.is_finite_state()}


func test_avoadas_do_mesmo_aparo_nao_se_encostam() -> void:
	var antes := _aparo(false, 6)
	var agora := _aparo(true, 6)
	print("      [aparo com 6] pares de contato: %d antes (%d entre as avoadas), %d agora (%d); presas %d/%d antes, %d/%d agora" % [
		antes["pares"], antes["entre"], agora["pares"], agora["entre"], antes["presas"], antes["feitos"], agora["presas"], agora["feitos"]])
	assert_eq(int(agora["feitos"]), 6, "aparou 6")
	assert_true(int(antes["entre"]) > 0, "antes as avoadas do aparo se encostavam")
	assert_eq(int(agora["entre"]), 0, "agora não se encostam entre si")
	assert_true(int(agora["pares"]) < int(antes["pares"]) * 0.6, "bem menos contas de contato")
	assert_true(int(agora["presas"]) >= int(antes["presas"]) - 1, "e continuam presas na sua linha")
	assert_true(bool(agora["ok"]))


func test_uma_avoada_so_igual() -> void:
	# com uma só no aparo nada muda (o grupo dela não tem mais ninguém)
	var antes := _aparo(false, 1)
	var agora := _aparo(true, 1)
	assert_eq(int(agora["pares"]), int(antes["pares"]), "mesmos contatos")
	assert_eq(int(agora["presas"]), int(antes["presas"]), "e presa igual")
