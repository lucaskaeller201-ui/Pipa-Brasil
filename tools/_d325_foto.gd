extends SceneTree
## D-325: o boneco em 3ª pessoa: recarga, puxando a rabiola, marimba.
var cena: Node
var q := 0
var saida := "/tmp/d325"
var av: Flyer
var cam2: Camera3D

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	print("FOTO ", n)

func _centro(no: String) -> Vector2:
	var c: Control = cena.get(no)
	return c.get_global_rect().get_center()

func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q >= 85 and (cena.get("_corpos") as Array).size() > 0:
		var c0: Node3D = (cena.get("_corpos") as Array)[0]
		if cam2 == null:
			cam2 = Camera3D.new()
			root.add_child(cam2)
			cam2.fov = 50.0
		var lado := c0.global_basis.x
		var fr := -c0.global_basis.z
		var alvo := c0.global_position + Vector3(0, 1.1, 0)
		cam2.look_at_from_position(alvo + lado * 2.2 + fr * 1.6 + Vector3(0, 0.5, 0), alvo, Vector3.UP)
		cam2.current = true
	if q == 20:
		cena.call("_jogar")
	if q == 40:
		cena.call("_definir", "camera", false)
	if q == 80:
		var eco = cena.get("economia")
		eco.carretel_jd = 100.0
		eco.estoque[eco.carretel_tipo] = 5000
		cena.call("_recarregar")
	if q == 95:
		_foto("a_recarga")
	if q == 130:
		av = modo.players[1]["flyer"]
		if av != null:
			av.cut_line(2)
			av.tag = -1
			modo.players[1]["flyer"] = null
			modo.players[1]["respawn"] = 99.0
			var base: Vector3 = modo.players[0]["base"]
			var c0: Node3D = (cena.get("_corpos") as Array)[0]
			var fr := -c0.global_basis.z
			av.kite.reset_pose(base + fr * 7.0 + Vector3(0, 3.0, 0), Quaternion.IDENTITY)
			modo.rabiola_na_mao = {"av": av, "idx": av.tail.size() - 1, "t": modo.world.time}
	if q == 150:
		_foto("b_rabiola")
	if q == 157:
		_foto("c_rabiola")
	if q == 200:
		modo.rabiola_na_mao = {}
		cena.call("_alternar_marimba")
	if q == 215:
		cena.call("_toque", 7, _centro("_botao_jogar_marimba"), true)
	if q == 222:
		_foto("d_marimba_gira")
	if q == 227:
		_foto("e_marimba_gira")
		return true
	return false
