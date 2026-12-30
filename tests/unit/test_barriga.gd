extends "res://tests/test_case.gd"
## D-086: experimento — barriga e "V" perto do cabresto nas linhas, conforme o
## jeito de rodar a física (passo, subpassos, passadas extras). A referência é
## 120 Hz × 4 (subpasso de 1/480 s), a física de todos os outros testes.
## Imprime uma tabela; o critério numérico fica em test_linha_firme_no_jogo.


func _medir(passo: float, sub: int, extras: int, leve := false, segundos := 30.0, da_mao := false, extras_sua := -1) -> Dictionary:
	var modo := FreeMode.new(6, 7, not da_mao)
	modo.world.substeps = sub
	modo.world.leve = leve
	modo.passadas_extras = extras
	for p in modo.players:
		if p["flyer"] != null:
			(p["flyer"] as Flyer).extra_sweeps = extras
	# D-155: como no jogo, a sua linha (a 0) com mais passadas
	if extras_sua >= 0 and modo.players[0]["flyer"] != null:
		(modo.players[0]["flyer"] as Flyer).extra_sweeps = extras_sua
	if da_mao:
		modo.bots_para_a_mao()   # como no jogo: cada bot sobe da mão (D-088)
	var inicio := 12.0 if not da_mao else segundos - 15.0
	var barriga := 0.0
	var v_max := 0.0
	var v_med := 0.0
	var tensao := 0.0
	var elev := 0.0
	var n := 0
	var custo := 0
	for k in roundi(segundos / passo):
		var t0 := Time.get_ticks_usec()
		modo.update(passo)
		custo += Time.get_ticks_usec() - t0
		if k * passo < inicio or k % 6 != 0:
			continue
		for f in modo.world.flyers:
			var fl: Flyer = f
			if fl.cut or fl.line == null or fl.line_length() < 15.0:
				continue
			# D-258: pipa caída abaixo da mão (linha frouxa largada no ar) não
			# é linha voando: a dobra ali é da linha solta, não do cabresto
			if fl.elevation_deg() < 3.0:
				continue
			# D-305: linha frouxa (pipa caindo, quase sem tensão) também não:
			# a dobra ali é da linha solta
			if fl.tension < 0.1:
				continue
			# D-356: linha laçada/aparando tem a dobra de verdade (a outra linha
			# empurra ali); com os bots mais agressivos isso aparece mais
			if _em_contato(modo, fl):
				continue
			var pos := fl.line.pos
			var a := pos[0]
			var b := pos[pos.size() - 1]
			var corda := b - a
			var L := corda.length()
			if L < 1.0:
				continue
			var dir := corda / L
			var maior := 0.0
			for i in range(1, pos.size() - 1):
				var r := pos[i] - a
				maior = maxf(maior, (r - dir * r.dot(dir)).length())
			barriga += maior / L * 100.0
			# "V": maior dobra entre segmentos vizinhos nos 6 últimos (perto do cabresto)
			var dobra := 0.0
			for i in range(maxi(1, pos.size() - 7), pos.size() - 1):
				var s1 := (pos[i] - pos[i - 1]).normalized()
				var s2 := (pos[i + 1] - pos[i]).normalized()
				dobra = maxf(dobra, rad_to_deg(acos(clampf(s1.dot(s2), -1.0, 1.0))))
			v_max = maxf(v_max, dobra)
			v_med += dobra
			tensao += fl.tension
			elev += fl.elevation_deg()
			n += 1
	var m := maxf(n, 1.0)
	return {"barriga": barriga / m, "v": v_med / m, "v_max": v_max, "tensao": tensao / m,
		"elev": elev / m, "ms_por_s": float(custo) / 1000.0 / segundos}


func _em_contato(modo: FreeMode, fl: Flyer) -> bool:
	var c := modo.world.combat
	if fl.holding > 0 or c.no_embolo(fl):
		return true
	for e in c.engagements:
		if e["a"] == fl or e["b"] == fl:
			return true
	for l in c.links:
		if l["catcher"] == fl or l["avoada"] == fl:
			return true
	return false


func _linha(nome: String, r: Dictionary) -> void:
	print("      [barriga] %-22s barriga %4.1f%% · V médio %4.1f° (pior %4.0f°) · tensão %5.1f N · elevação %3.0f° · %4.0f ms de CPU por s de jogo" % [
		nome, r["barriga"], r["v"], r["v_max"], r["tensao"], r["elev"], r["ms_por_s"]])


func test_linha_firme_no_jogo() -> void:
	var ref := _medir(1.0 / 120.0, 4, 0)
	_linha("120 Hz × 4 (referência)", ref)
	_linha("60 Hz × 2 + 2 (0.30.3)", _medir(1.0 / 60.0, 2, 2))
	var jogo := _medir(1.0 / 60.0, 3, 4, true, 30.0, false, 10)
	_linha("60 Hz × 3 + 4 leve (jogo)", jogo)
	var mao := _medir(1.0 / 60.0, 3, 4, true, 60.0, true, 10)
	_linha("jogo, bots subindo da mão", mao)
	assert_true(mao["barriga"] < ref["barriga"] + 1.5, "bots que subiram da mão: barriga perto da referência")
	assert_true(ref["barriga"] < 30.0, "referência com barriga razoável")
	assert_true(jogo["barriga"] < ref["barriga"] + 1.5, "barriga do jogo perto da referência")
	assert_true(jogo["v"] < ref["v"] + 1.5, "dobra perto do cabresto perto da referência")
	assert_true(jogo["v_max"] < 35.0, "sem \"V\" forte perto do cabresto")
	assert_true(absf(jogo["elev"] - ref["elev"]) < 8.0, "pipas voam na mesma altura")


## D-155: a sua linha um pouco mais esticada: mais passadas de cálculo na sua
## linha (10, eram 4) deixam ela mais perto da física de referência, sem mudar
## o voo. Com ~80 m de linha a barriga era 6,5% do comprimento.
func test_sua_linha_mais_esticada() -> void:
	var modo := FreeMode.new(1, 3, false)
	modo.world.substeps = 3
	modo.world.leve = true
	modo.passadas_extras = 10
	modo.world.combat.enabled = false   # D-356: o bot (mais agressivo) cortava a sua no meio da medida
	modo.put_you_on_hand()
	modo.launch_you(0, 0)
	var eu := modo.you()
	eu.extra_sweeps = 10
	var dt := 1.0 / 60.0
	for k in 12 * 60:
		modo.update(dt)
	for k in 20 * 60:
		eu.input.haul_speed = -3.0
		modo.update(dt)
	eu.input.haul_speed = 0.0
	for k in 13 * 60:
		modo.update(dt)
	var a: Vector3 = eu.line.pos[0]
	var b: Vector3 = eu.line.pos[eu.line.size() - 1]
	var ab := b - a
	var m := 0.0
	for q in eu.line.pos:
		var t := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		m = maxf(m, q.distance_to(a + ab * t))
	var barriga := m / ab.length() * 100.0
	var pos := eu.line.pos
	var dobra := 0.0
	for i in range(maxi(1, pos.size() - 7), pos.size() - 1):
		var s1 := (pos[i] - pos[i - 1]).normalized()
		var s2 := (pos[i + 1] - pos[i]).normalized()
		dobra = maxf(dobra, rad_to_deg(acos(clampf(s1.dot(s2), -1.0, 1.0))))
	print("      [barriga] dobra perto do cabresto %.0f°" % dobra)
	assert_true(dobra < 25.0, "sem \"V\" perto do cabresto")
	print("      [barriga] %.0f m de linha: barriga %.1f%% do comprimento (era 6,5%%; 4,4%% antes da D-245)" % [eu.line_length(), barriga])
	assert_true(barriga < 5.6, "linha mais esticada")
	assert_true(barriga > 0.3, "mas ainda com um pouco de barriga (linha de verdade)")
	assert_true(modo.world.is_finite_state())


## D-245 (etapa 5 do plano visual): a sua linha como no jogo (5 passadas a
## mais), com a linha resolvida inteira (Flyer.passadas_diretas) e com o
## cálculo antigo (uma restrição por vez). A barriga cai para perto da conta
## de uma linha de verdade (peso + vento na linha, ~1 a 2%), e o voo não muda:
## mesma tensão, mesma altura, mesmo comprimento de linha.
func _sua_linha(diretas: int) -> Dictionary:
	var antes := Flyer.passadas_diretas
	Flyer.passadas_diretas = diretas
	var modo := FreeMode.new(1, 3, false)
	modo.world.substeps = 3
	modo.world.leve = true
	modo.passadas_extras = 5
	# D-258: aqui só se mede o desenho da linha; o bot (que agora chega mais
	# fácil de lado) não corta a sua no meio da medida
	modo.world.combat.wear_rate = 0.0
	modo.put_you_on_hand()
	modo.launch_you(0, 0)
	var eu := modo.you()
	eu.extra_sweeps = 5
	var dt := 1.0 / 60.0
	for k in 12 * 60:
		modo.update(dt)
	for k in 20 * 60:
		eu.input.haul_speed = -3.0
		modo.update(dt)
	eu.input.haul_speed = 0.0
	var soma := {"barriga": 0.0, "tensao": 0.0, "elev": 0.0, "dobra": 0.0}
	var n := 0
	for k in 13 * 60:
		modo.update(dt)
		if k < 300 or k % 10 != 0:
			continue
		var pos := eu.line.pos
		var a: Vector3 = pos[0]
		var b: Vector3 = pos[pos.size() - 1]
		var ab := b - a
		var m := 0.0
		for q in pos:
			var t := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			m = maxf(m, q.distance_to(a + ab * t))
		var dobra := 0.0
		for i in range(maxi(1, pos.size() - 7), pos.size() - 1):
			var s1 := (pos[i] - pos[i - 1]).normalized()
			var s2 := (pos[i + 1] - pos[i]).normalized()
			dobra = maxf(dobra, rad_to_deg(acos(clampf(s1.dot(s2), -1.0, 1.0))))
		soma["barriga"] += m / ab.length() * 100.0
		soma["tensao"] += eu.tension
		soma["elev"] += eu.elevation_deg()
		soma["dobra"] = maxf(soma["dobra"], dobra)
		n += 1
	Flyer.passadas_diretas = antes
	assert_true(modo.world.is_finite_state())
	return {"barriga": soma["barriga"] / n, "tensao": soma["tensao"] / n, "elev": soma["elev"] / n,
		"dobra": soma["dobra"], "linha": eu.line_length()}


func test_linha_inteira_sem_barriga_d245() -> void:
	var velha := _sua_linha(0)
	var nova := _sua_linha(1000)
	for par in [["antes", velha], ["D-245", nova]]:
		var r: Dictionary = par[1]
		print("      [barriga D-245] %-6s barriga %.2f%% · tensão %.2f N · elevação %.1f° · linha %.1f m · dobra no cabresto %.0f°" % [
			par[0], r["barriga"], r["tensao"], r["elev"], r["linha"], r["dobra"]])
	# D-319: com a rabiola de 30 m, aqui (vento fraco, a pipa a 17°) a ponta
	# dela arrasta no chão e a linha balança mais: a D-245 ainda tira ~40% da
	# barriga (5,4% → 3,2%); com a de 15 m eram 1,5%
	assert_true(nova["barriga"] < 3.6, "linha quase reta (era %.1f%%)" % velha["barriga"])
	assert_true(nova["barriga"] < velha["barriga"] * 0.7, "bem menos barriga que antes")
	assert_true(absf(nova["tensao"] - velha["tensao"]) < 0.05 * velha["tensao"] + 0.1, "mesma tensão")
	assert_true(absf(nova["elev"] - velha["elev"]) < 2.0, "mesma altura da pipa")
	assert_true(absf(nova["linha"] - velha["linha"]) < 0.5, "mesmo comprimento de linha")
	assert_true(nova["dobra"] < 25.0, "sem \"V\" perto do cabresto")
