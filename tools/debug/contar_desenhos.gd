extends SceneTree
## D-256: quantos desenhos (peças visíveis × superfícies) cada parte da cena
## tem perto da câmera (até 160 m), agrupado pelo nome do grupo.
## xvfb-run godot --path . --rendering-method gl_compatibility --script res://tools/debug/contar_desenhos.gd -- --auto --celular
var raiz: Node
var q := 0

func _initialize() -> void:
	raiz = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(raiz)
	process_frame.connect(_quadro)

func _quadro() -> void:
	q += 1
	if q < 200:
		return
	var cam := root.get_viewport().get_camera_3d()
	var grupos := {}
	var exemplos := {}
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		if gi.global_position.distance_to(cam.global_position) > 160.0 and not (gi is MultiMeshInstance3D):
			continue
		var n := 1
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			n = (gi as MeshInstance3D).mesh.get_surface_count()
		var p := str(gi.get_path()).replace(str(raiz.get_path()), "").split("/")
		var prof := 4 if (p.size() > 2 and (p[2] == "Trafego" or p[1] == "Camera")) else 3
		var chave := "/".join(p.slice(0, mini(prof, p.size() - 1)))
		# nomes gerados (@Node3D@123) viram um grupo só
		var rx := RegEx.create_from_string("@[A-Za-z0-9]+@[0-9]+")
		chave = rx.sub(chave, "@", true)
		grupos[chave] = int(grupos.get(chave, 0)) + n
		exemplos[chave] = gi.name
	var lista := []
	for k in grupos:
		lista.append([grupos[k], k, exemplos[k]])
	lista.sort_custom(func(a, b): return a[0] > b[0])
	var tot := 0
	for r in lista:
		tot += int(r[0])
	print("TOTAL superfícies perto: %d; desenhos no quadro: %d" % [tot, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	for r in lista.slice(0, 30):
		print("  %4d  %s  (ex.: %s)" % [r[0], r[1], r[2]])
	quit()
