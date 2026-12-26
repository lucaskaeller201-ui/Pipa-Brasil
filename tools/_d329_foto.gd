extends SceneTree
## D-329: fotos dos moleques da rua correndo atrás de uma avoada.
var cena: Node
var q := 0
var saida := "/tmp/d329"
var av: Flyer
var alvo_cam := Transform3D()
var usar_cam := false
var c2: Camera3D

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
	RenderingServer.frame_pre_draw.connect(_antes_de_desenhar)

func _antes_de_desenhar() -> void:
	if usar_cam:
		var cam: Camera3D = cena.get("_camera")
		cam.global_transform = alvo_cam

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	var modo = cena.get("modo")
	var t := ""
	for mo in modo.moleques:
		t += " %s(%s)" % [str((mo["an"] as Andador).pos.snapped(Vector3.ONE * 0.1)), "corre" if mo["av"] != null else "anda"]
	print("FOTO ", n, t, " corpos=", (cena.get("_moleques_corpos") as Array).size())

func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q == 20:
		cena.call("_jogar")
	if q == 120 and modo != null and not modo.moleques.is_empty():
		var an: Andador = modo.moleques[0]["an"]
		var onde: Vector3 = an.pos + Vector3(7.0, 6.0, -4.0)
		av = modo.world.add_flyer(KiteDefinition.pipa_rio(), onde, 8.0)
		av.cut_line(av.line.size() - 3)
		av.tag = -1
		var olho: Vector3 = an.pos + Vector3(-6.0, 3.2, 7.0)
		alvo_cam = Transform3D(Basis.looking_at((an.pos + Vector3(3.0, 1.5, -2.0)) - olho), olho)
		c2 = Camera3D.new()
		c2.fov = 60.0
		root.add_child(c2)
		c2.global_transform = alvo_cam
		c2.make_current()

	if c2 != null and modo != null:
		var an2: Andador = modo.moleques[0]["an"]
		var olho2: Vector3 = an2.pos + Vector3(3.0, 6.0, 7.0)
		c2.global_transform = Transform3D(Basis.looking_at((an2.pos + Vector3(0.0, 1.0, 0.0)) - olho2), olho2)
	if q == 128:
		_foto("a_moleques")
	if q == 140:
		_foto("b_moleques")
	if q == 152:
		_foto("c_moleques")
		return true
	return false
