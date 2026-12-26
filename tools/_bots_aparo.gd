extends SceneTree
## D-328: bots com avoada no aparo: quanto tempo a pipa deles fica no chão ou
## baixa (rente) enquanto trazem. Uso: -- --antigo (jeito de antes) --s=240
const DT := 1.0 / 60.0
func _initialize() -> void:
	var antigo := OS.get_cmdline_user_args().has("--antigo")
	var traço := OS.get_cmdline_user_args().has("--traco")
	var dur := 240.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--s="):
			dur = float(a.trim_prefix("--s="))
	var semente := 21
	for a2 in OS.get_cmdline_user_args():
		if a2.begins_with("--semente="):
			semente = int(a2.trim_prefix("--semente="))
	var m := FreeMode.new(6, semente, true)
	m.vento_do_jogo()
	m.rabiola_bots = 16
	for i in range(1, m.players.size()):
		(m.players[i]["bot"] as BotPilot).manda_busca_antigo = antigo
	m.desafogar_ligado = not OS.get_cmdline_user_args().has("--sem-desafogar")
	var com := 0.0
	var chao := 0.0
	var baixo := 0.0
	var segurou := 0
	var voando := 0.0
	var afundada := 0.0
	var ep := {}        ## bot -> [inicio, chão contínuo atual, maior chão contínuo]
	var eps: Array = []
	for passo in roundi(dur / DT):
		m.update(DT)
		if OS.get_cmdline_user_args().has("--ver2") and passo % 30 == 0 and m.world.time > 50.0 and m.world.time < 64.0:
			var f9: Flyer = m.players[2]["flyer"]
			if f9 != null:
				var o9: Dictionary = (m.players[2]["bot"] as BotPilot).perception.observe(f9, m.world.time)
				var b9: BotPilot = m.players[2]["bot"]; print("  V t=%.1f el=%.0f nariz=%.0f linha=%.0f alvo_l=%.0f state=%d dec=%s in: slack=%.1f haul=%.1f reel=%s pull=%.1f free=%s" % [m.world.time, float(o9["el"]), float(o9["nose"]), f9.line.rest_total() if f9.line else -1.0, b9.line_target, b9.state, str(b9._decision), f9.input.slack, f9.input.haul_speed, f9.input.reel_in, f9.input.pull, f9.input.free_spool])
		for i in range(1, m.players.size()):
			var fv: Flyer = m.players[i]["flyer"]
			if fv != null and not fv.cut and not bool(m.players[i].get("sub", false)) and fv.line != null and fv.line_length() > 25.0:
				voando += DT
				if fv.elevation_deg() < 8.0 or fv.kite_on_ground:
					afundada += DT
					if OS.get_cmdline_user_args().has("--ver-baixas") and passo % 60 == 0:
						var bb: BotPilot = m.players[i]["bot"]
						print("  B t=%.0f bot %d el=%.0f nariz=%.0f linha=%.0f alvo_l=%.0f chão=%s hold=%d humor=%s dec=%s in: slack=%.0f haul=%.1f reel=%s free=%s base_y=%.1f" % [m.world.time, i, fv.elevation_deg(), fv.nose_angle_deg(), fv.line_length(), bb.line_target, fv.kite_on_ground, fv.holding, m.players[i].get("humor"), str(bb._decision), fv.input.slack, fv.input.haul_speed, fv.input.reel_in, fv.input.free_spool, fv.hand_position.y])
		for i in range(1, m.players.size()):
			var f: Flyer = m.players[i]["flyer"]
			if f == null or f.cut or f.holding <= 0:
				if ep.has(i):
					var e: Array = ep[i]
					eps.append([m.world.time - float(e[0]), float(e[2]), f != null and not f.cut])
					ep.erase(i)
				continue
			if not ep.has(i):
				ep[i] = [m.world.time, 0.0, 0.0]
			var e2: Array = ep[i]
			e2[1] = float(e2[1]) + DT if f.kite_on_ground else 0.0
			e2[2] = maxf(float(e2[2]), float(e2[1]))
			com += DT
			if traço and passo % 30 == 0:
				var o: Dictionary = (m.players[i]["bot"] as BotPilot).perception.observe(f, m.world.time)
				print("  t=%.1f bot %d el=%.0f nariz=%.0f linha=%.0f m tensão=%.0f N chão=%s haul=%.1f reel=%s slack=%.1f pull=%.1f" % [m.world.time, i, float(o["el"]), float(o["nose"]), f.line.rest_total(), f.tension, f.kite_on_ground, f.input.haul_speed, f.input.reel_in, f.input.slack, f.input.pull])
			if f.kite_on_ground:
				chao += DT
			var d := f.kite.position - f.hand_position
			if d.length() > 3.0 and d.y / d.length() < sin(deg_to_rad(12.0)):
				baixo += DT
	print("BOTS %s: com avoada no aparo %.0f s; no chão %.1f s (%.0f%%); baixa (<12°) %.1f s (%.0f%%)" % ["antigo" if antigo else "novo", com, chao, 100.0 * chao / maxf(com, 1.0), baixo, 100.0 * baixo / maxf(com, 1.0)])
	print("VOO todos os bots: %.0f s voando com mais de 25 m de linha; afundada (<8° ou no chão) %.1f s (%.1f%%)" % [voando, afundada, 100.0 * afundada / maxf(voando, 1.0)])
	var trouxe := 0
	var maior_preso := 0.0
	var dur_soma := 0.0
	for e in eps:
		if bool(e[2]):
			trouxe += 1
		maior_preso = maxf(maior_preso, float(e[1]))
		dur_soma += float(e[0])
	for i in ep:
		maior_preso = maxf(maior_preso, float((ep[i] as Array)[2]))
	print("EPISODIOS %d terminados (%d trazidos), %d ainda segurando no fim; duração média %.1f s; maior tempo parado no chão %.1f s" % [eps.size(), trouxe, ep.size(), dur_soma / maxf(eps.size(), 1), maior_preso])
	quit()
