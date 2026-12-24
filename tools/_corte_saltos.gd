extends SceneTree
## Procura saltos (teletransporte) nas pipas e linhas em volta dos cortes.
const DT := 1.0 / 60.0

func _initialize() -> void:
	var m := FreeMode.new(5, 7, true)
	m.vento_do_jogo()
	var antes := {}
	var antes_v := {}
	var cortes := 0
	var piores := []
	for passo in roundi(240.0 / DT):
		m.update(DT)
		var houve := false
		for e in m.world.combat.peek_events() if m.world.combat.has_method("peek_events") else []:
			houve = true
		for f in m.world.flyers:
			var fl: Flyer = f
			var p := fl.kite.position
			if antes.has(fl):
				var d: float = p.distance_to(antes[fl])
				var v: float = antes_v.get(fl, 0.0)
				# salto: andou bem mais do que a velocidade permitia
				if d > maxf(v * DT * 3.0, 0.25):
					piores.append([passo, fl.tag, fl.cut, d, v])
			antes_v[fl] = fl.kite.velocity.length()
			antes[fl] = p
		for s in m.take_screen_events():
			if s["type"] == "corte":
				cortes += 1
				print("corte no passo %d (t=%.1f)" % [passo, passo * DT])
	print("cortes: ", cortes)
	print("saltos: ", piores.size())
	for p in piores.slice(0, 30):
		print("  passo %d tag %d cortada %s andou %.2f m (vel %.1f m/s)" % p)
	quit()
