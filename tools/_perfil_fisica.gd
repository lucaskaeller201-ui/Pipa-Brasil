extends SceneTree
const Bairro := preload("res://game/world/bairro.gd")
## Onde vai o tempo da física numa partida como a do celular (9 rivais).
func _initialize() -> void:
	var bots := 9
	var mapa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bots="): bots = int(a.substr(7))
		if a.begins_with("--mapa="): mapa = a.substr(7)
	if mapa != "":
		var raiz := Node3D.new()
		get_root().add_child(raiz)
		Bairro.criar(raiz, Bairro.LAJES.size(), 7, mapa)
	ParticleChain.turbulencia_rabiola = 0.2
	var m := FreeMode.new(bots, 7, true)
	m.vento_do_jogo()
	if mapa != "":
		m.world.obstacles = Bairro.obstaculos
	m.world.substeps = 3
	m.world.leve = true
	m.rabiola_bots = 16
	m.segmento_bots = 2.5
	m.passadas_bots = 1
	m.passadas_extras = 5
	m.trocar_rabiola_bots(FreeMode.RABIOLA_MIN)
	var dt := 1.0 / 60.0
	for i in 20 * 60:
		m.update(dt)
	m.world.medir = true
	m.world.perfil.clear()
	var t0 := Time.get_ticks_usec()
	var seg := 30.0
	var pip := 0
	var pts := 0
	var pares := 0
	for i in roundi(seg * 60):
		m.update(dt)
		pares += m.world.combat._pairs.size()
		if i % 60 == 0:
			pip += m.world.flyers.size()
			for f in m.world.flyers:
				for c in (f as Flyer).chains():
					pts += (c as ParticleChain).size()
	var total := (Time.get_ticks_usec() - t0) / 1000.0
	print("PERFIL %d rivais: %.1f ms de CPU por quadro (60 Hz); pipas %.1f, pontos %d, pares %.0f" % [bots, total / (seg * 60), float(pip) / seg, pts / int(seg), pares / (seg * 60)])
	var cb := m.world.combat
	var t1 := Time.get_ticks_usec()
	for r in 100:
		LineContact.find_pairs(cb._chains, cb._groups, KiteCombatSystem.CONTACT_RADIUS * 2.0 + KiteCombatSystem.FOLGA_LEVE)
	print("   find_pairs: %.2f ms cada (%d cadeias)" % [(Time.get_ticks_usec() - t1) / 100000.0, cb._chains.size()])
	var t2 := Time.get_ticks_usec()
	for r in 100:
		for c in cb._chains:
			(c as ParticleChain).medir_mov_max()
	print("   medir_mov_max (todas): %.2f ms" % [(Time.get_ticks_usec() - t2) / 100000.0])
	var ks := m.world.perfil.keys()
	for k in ks:
		print("   %-28s %5.2f ms/quadro" % [k, float(m.world.perfil[k]) / 1000.0 / (seg * 60)])
	quit()
