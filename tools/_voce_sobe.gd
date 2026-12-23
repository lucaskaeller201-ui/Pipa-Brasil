extends SceneTree
func _initialize() -> void:
	var modo := FreeMode.new(3, 5, true)
	var dt := 1.0 / 120.0
	for i in 150 * 120:
		modo.update(dt)
		if i % (5 * 120) == 0 and modo.world.time > 40.0:
			var f: Flyer = modo.players[0]["flyer"]
			if f != null:
				print("t %.0f | você: altura %.1f linha %.1f cortada %s chão %s tensão %.1f rabiola %.0f m (fim a %.1f m de altura) | na mão %s" % [modo.world.time, f.kite.position.y, f.line_length(), f.cut, f.kite_on_ground, f.tension, f.tail.rest_total() if f.tail else 0.0, f.tail.pos[f.tail.size()-1].y if f.tail else 0.0, modo.you_on_hand])
			else:
				print("t %.0f | sem pipa; na mão %s" % [modo.world.time, modo.you_on_hand])
	quit()
