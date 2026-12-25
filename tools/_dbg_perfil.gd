extends SceneTree
var cena: Node
var f := 0
func _initialize() -> void:
	cena = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(cena)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		cena.get("_lobby").call("abrir_perfil")
	if f == 40:
		var c: Node3D = (cena.get("_corpos") as Array)[0]
		var cam: Camera3D = cena.get("_camera")
		print("mapa ", cena.get("_mapa"), " corpo ", c.global_position, " rot ", c.rotation_degrees.y)
		print("cam ", cam.global_position, " fov ", cam.fov, " h ", cam.h_offset, " v ", cam.v_offset)
		print("frente ", cena.get("_frente_perfil"), " rect ", cena.get("rect_boneco"))
		print("base ", (cena.get("modo") as Object).get("players")[0]["base"])
		quit()
	return false
