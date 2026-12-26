extends SceneTree
## D-331: fotos do xepeiro pegando a linha, dando o nó, puxando, enrolando a
## rabiola e guardando nas costas.
var cena: Node
var q := 0
var saida := "/tmp/d331"
var av: Flyer
var c2: Camera3D
var pegou_q := -1
var fotos := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	var modo = cena.get("modo")
	var mo: Dictionary = modo.moleques[0]
	print("FOTO ", n, " est=", mo.get("estado", ""), " no=", mo.get("no_t", 0), " guarda=", (cena.get("_xepeiro_guarda") as Dictionary).get(0, {}).get("fase", -1), " costas=", (cena.get("_xepeiro_costas") as Dictionary).get(0, []).size())

func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q == 20:
		cena.call("_jogar")
	if q == 95 and modo != null and not modo.moleques.is_empty():
		(modo.moleques[0]["an"] as Andador).teleportar(Vector3(4.0, 0.0, -39.0))
	if q == 100 and modo != null and not modo.moleques.is_empty():
		var an: Andador = modo.moleques[0]["an"]
		av = modo.world.add_flyer(KiteDefinition.pipa_rio(), an.pos + Vector3(0.0, 1.2, 0.0), 12.0)
		av.cut_line(1)
		av.tag = -1
		c2 = Camera3D.new()
		c2.fov = 55.0
		root.add_child(c2)
		c2.make_current()
	if c2 != null and modo != null:
		var mo: Dictionary = modo.moleques[0]
		if pegou_q < 0 and mo.get("fl") != null:
			pegou_q = q
			mo["empina_t"] = 0.0
			mo["no_t"] = 2.5
		var an2: Andador = mo["an"]
		var c: Node3D = (cena.get("_moleques_corpos") as Array)[0]
		var fr := -c.global_basis.z
		var olho: Vector3 = an2.pos - fr * 2.4 + c.global_basis.x * 1.6 + Vector3(0.0, 2.7, 0.0)
		c2.global_transform = Transform3D(Basis.looking_at((an2.pos + Vector3(0.0, 1.1, 0.0)) - olho), olho)
		if pegou_q > 0:
			var dq := q - pegou_q
			var est := String(mo.get("estado", ""))
			var g: Dictionary = (cena.get("_xepeiro_guarda") as Dictionary).get(0, {})
			if dq == 12: _foto("a_no")
			if est == "linha" and float(mo.get("no_t", 0.0)) <= 0.0 and fotos == 0 and dq > 30 and not FileAccess.file_exists(saida + "/b_puxando.jpg"): _foto("b_puxando")
			if est == "guarda" and int(g.get("fase", -1)) == 5 and float(g.get("t", 0.0)) > 1.0 and fotos == 0:
				fotos = 1
				_foto("c_enrolando")
			if fotos == 1 and g.is_empty() and ((cena.get("_xepeiro_costas") as Dictionary).get(0, []) as Array).size() > 0:
				fotos = 2
				_foto("d_costas")
				return true
	return q > 1400
