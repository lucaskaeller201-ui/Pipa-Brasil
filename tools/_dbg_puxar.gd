extends SceneTree
## Reproduz: pipa no alto, segura o PUXAR por 20 s; mede a pipa (posição,
## velocidade, giro, pressão) a cada 0,25 s.
var raiz: Node
var f := 0
func _initialize() -> void:
	raiz = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(raiz)

func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		raiz.call("_jogar")
		raiz.call("_colocar_no_alto")
		var modo: Object = raiz.get("modo")
		for i in 60 * 12:
			raiz.call("_process", 1.0 / 60.0)
			raiz.call("_physics_process", 1.0 / 60.0)
		var eu: Object = modo.call("you")
		# dá linha até ~65 m (dedo deslizando para cima)
		var dedos: Dictionary = raiz.get("_dedos")
		dedos[7] = {"ini": Vector2(600, 400), "t0": 0, "ult": Vector2(600, 400), "puxou": false, "so_olhar": false}
		var g := 0
		while eu.call("line_length") < float(OS.get_environment("LINHA") if OS.get_environment("LINHA") != "" else "65") and g < 60 * 40:
			raiz.set("_dy_quadro", -30.0)
			raiz.call("_process", 1.0 / 60.0)
			raiz.call("_physics_process", 1.0 / 60.0)
			g += 1
		dedos.erase(7)
		for i in 60 * 4:
			raiz.call("_process", 1.0 / 60.0)
			raiz.call("_physics_process", 1.0 / 60.0)
		print("antes: linha %.1f m, pipa %s" % [eu.call("line_length"), eu.get("kite").get("position")])
		raiz.set("_dedo_puxar", 0)
		var ant: Vector3 = eu.get("kite").get("position")
		for i in 60 * 22:
			raiz.call("_process", 1.0 / 60.0)
			raiz.call("_physics_process", 1.0 / 60.0)
			if i % 15 == 0:
				var k: Object = eu.get("kite")
				var p: Vector3 = k.get("position")
				var v := (p - ant).length() / 0.25
				ant = p
				var q: Quaternion = k.get("rotation")
				var nariz := q * Vector3.UP
				var el := rad_to_deg(asin(clampf((p - Vector3(0, 6, 0)).normalized().y, -1, 1)))
				print("t=%5.2f L=%5.1f pos=(%6.1f %5.1f %6.1f) v=%5.1f el=%4.0f nariz=(%5.2f %5.2f %5.2f) aoa=%5.1f aero=%5.1f tens=%5.1f segAlt=%s compAlt=%.2f lockAng=%.2f taut=%s" % [i / 60.0, eu.call("line_length"), p.x, p.y, p.z, v, el, nariz.x, nariz.y, nariz.z, float(k.get("last_aoa_deg")), (k.get("last_aero_force") as Vector3).length(), float(eu.get("tension")), str(k.get("_segurando_alt")), float(k.get("_comp_alt")), float(k.get("_lock_ang")), str(k.get("pull_taut"))])
			if bool(eu.get("cut")) or bool(modo.get("you_on_hand")):
				print("parou: cut/na mão em ", i / 60.0)
				break
		quit()
	return false
