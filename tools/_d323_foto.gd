extends SceneTree
## D-323: fotos da recarga (enrolando), da rabiola puxada mão sobre mão e do
## bot erguendo a pipa.
var cena: Node
var q := 0
var saida := "/tmp/d323"
var av: Flyer

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	var bm: Dictionary = cena.get("_bot_pipa_mao")
	var vis := 0
	for k in bm:
		if (bm[k] as Node3D).visible:
			vis += 1
	var pc: Node3D = cena.get("_pipa_carregada")
	var pm: Node3D = cena.get("_pipa_mao")
	var mv: Node3D = cena.get("_maos")
	print("FOTO ", n, " bots_erguendo=", vis, " carregada=", pc.visible if pc != null else "-", " pipa_mao=", pm.visible if pm != null else "-", " maos=", mv.visible, " rolo=", cena.get("_rolo_recarga"))

func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q == 20:
		cena.call("_jogar")
	if q == 80:
		var eco = cena.get("economia")
		eco.carretel_jd = 100.0
		var tipo: int = eco.carretel_tipo
		eco.estoque[tipo] = 5000
		cena.call("_recarregar")
	if q == 90:
		_foto("a_recarga")
	if q == 100:
		_foto("b_recarga")
	if q == 130:
		# uma avoada com a rabiola na sua mão
		av = modo.players[1]["flyer"]
		if av != null:
			av.cut_line(2)
			av.tag = -1
			modo.players[1]["flyer"] = null
			modo.players[1]["respawn"] = 99.0
			var base: Vector3 = modo.players[0]["base"]
			var cam: Camera3D = cena.get("_camera")
			var fr := -cam.global_transform.basis.z
			fr.y = 0.0
			av.kite.reset_pose(base + fr.normalized() * 7.0 + Vector3(0, 3.0, 0), Quaternion.IDENTITY)
			modo.rabiola_na_mao = {"av": av, "idx": av.tail.size() - 1, "t": modo.world.time}
	if q == 160:
		_foto("c_rabiola")
	if q == 166:
		_foto("d_rabiola")
	if q == 172:
		_foto("e_rabiola")
	if q == 180:
		_foto("f_fim")
		return true
	return false
