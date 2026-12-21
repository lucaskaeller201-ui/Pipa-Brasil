extends SceneTree
## Mede o comprimento da rabiola no ar (ponta a ponta e pelo caminho).
const FreeMode := preload("res://game/modes/free_mode.gd")
func _initialize() -> void:
	for estilo in [0]:
		var modo := FreeMode.new(3, 7, false)
		modo.you_style = estilo
		modo.call("_lancar", 0, 40.0)
		for k in 60 * 25:
			modo.update(1.0 / 60.0)
		for i in modo.players.size():
			var f: Flyer = modo.players[i]["flyer"]
			if f == null or f.tail == null:
				continue
			var cam := 0.0
			for j in range(1, f.tail.size()):
				cam += f.tail.pos[j].distance_to(f.tail.pos[j - 1])
			var pontas := f.tail.pos[0].distance_to(f.tail.pos[f.tail.size() - 1])
			var tv := f.tail.pos[f.tail.size() - 1] - f.tail.pos[0]
			var olhar := (f.kite.position - f.hand_position).normalized()
			var na_tela := (tv - olhar * tv.dot(olhar)).length()
			print("   dir rabiola %s · vertical %.0f° · na tela %.1f m (%.0f%%)" % [str(tv.normalized()), rad_to_deg(acos(clampf(-tv.normalized().y, -1, 1))), na_tela, 100.0 * na_tela / maxf(tv.length(), 0.01)])
			print("estilo %d jogador %d: rabiola def %.1f m · caminho %.1f · ponta a ponta %.1f · pedaços %d · alt pipa %.1f · solta %.2f · envergadura %.2f" % [estilo, i, f.kite.definition.tail_length, cam, pontas, f.tail.size(), f.kite.position.y, f.rabiola_solta, f.kite.definition.reference_chord])
	quit()
