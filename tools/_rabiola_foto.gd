extends SceneTree
## Foto de lado da sua pipa no alto (ver o tamanho da rabiola).
var cena: Node
var q := 0
var cam: Camera3D
var tag := "r"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="): tag = a.substr(6)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 60:
		cena.call("_colocar_no_alto")
	if q == 400:
		var f: Flyer = cena.get("modo").you()
		var k := f.kite.position
		var t0 := f.tail.pos[0]
		var t1 := f.tail.pos[f.tail.size() - 1]
		var meio := (k + t1) * 0.5
		var lado := (t1 - k).cross(Vector3.UP).normalized()
		cam = Camera3D.new()
		cena.add_child(cam)
		cam.fov = 50
		cam.look_at_from_position(meio + lado * 22.0 + Vector3(0, 2, 0), meio)
		cam.current = true
		print("rabiola ", f.kite.definition.tail_length, " m, ponta ", k.distance_to(t1))
	if q == 404:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/hud/%s_lado.jpg" % tag, 0.85)
		var f: Flyer = cena.get("modo").you()
		var c: Camera3D = cena.get("_camera")
		cam.current = false
		c.current = true
	if q == 408:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/hud/%s_olhos.jpg" % tag, 0.85)
		return true
	return false
