extends SceneTree
## Mede a rabiola da sua pipa em voo: comprimento de repouso, distância de
## ponta a ponta e quanto dela aparece na tela (sessão do Claude).
var cena: Node
var q := 0
var saida := "/tmp/rab"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _medir(n: String) -> void:
	var modo = cena.get("modo")
	var f: Flyer = modo.call("you")
	if f == null or f.tail == null:
		print("SEM RABIOLA")
		return
	var t := f.tail
	var cam := root.get_viewport().get_camera_3d()
	var a := t.pos[0]
	var b := t.pos[t.size() - 1]
	var arco := 0.0
	for i in range(1, t.size()):
		arco += t.pos[i - 1].distance_to(t.pos[i])
	var sa := cam.unproject_position(a)
	var sb := cam.unproject_position(b)
	var sk := cam.unproject_position(f.kite.position)
	var maxpx := 0.0
	for i in t.size():
		maxpx = maxf(maxpx, cam.unproject_position(t.pos[i]).distance_to(sa))
	print("RAB %s repouso %.1f arco %.1f ponta-a-ponta %.1f queda %.1f | dist cam %.0f m | tela: %.0f px (pipa %s)" % [n, t.rest_total(), arco, a.distance_to(b), a.y - b.y, cam.global_position.distance_to(a), maxpx, str(sk)])
	print("  def tail_length %.1f segs %d" % [f.kite.definition.tail_length, t.size()])
	for g in modo.world.flyers:
		var fl: Flyer = g
		if fl == f or fl.tail == null or fl.cut:
			continue
		var t2 := fl.tail
		var a2 := t2.pos[0]
		var b2 := t2.pos[t2.size() - 1]
		var h := Vector2(b2.x - a2.x, b2.z - a2.z).length()
		var paracam := (a2 - cam.global_position).normalized()
		var dirr := (b2 - a2).normalized()
		print("  bot repouso %.1f ponta %.1f queda %.1f horiz %.1f | dist %.0f m | alinhada c/ câmera %.2f | tela %.0f px" % [t2.rest_total(), a2.distance_to(b2), a2.y - b2.y, h, cam.global_position.distance_to(a2), absf(paracam.dot(dirr)), cam.unproject_position(a2).distance_to(cam.unproject_position(b2))])
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)

func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 80:
		cena.call("_colocar_no_alto")
		cena.call("_definir", "hora", "meio_dia")
	if q > 120 and q < 420:
		var fl: Flyer = cena.get("modo").call("you")
		if fl != null and fl.line != null and fl.line.rest_total() < 90.0:
			fl.line.change_length(0.25)
	if q == 900:
		_medir("1p")
		cena.call("_definir", "camera", false)
	if q == 930:
		_medir("3p")
		return true
	return false
