extends SceneTree
## Conta o que gera chamadas de desenho no mapa: MeshInstance3D por nome do
## pai/mesh, superfícies, MultiMesh, e o total visto pela câmera do jogo.
var cena: Node
var q := 0
func _initialize() -> void:
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _grupo(n: Node) -> String:
	var p := n.get_parent()
	var nome := String(n.name).rstrip("0123456789@_ ")
	var pn := String(p.name).rstrip("0123456789@_ ") if p != null else ""
	return pn + "/" + nome
func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 150:
		var cam: Camera3D = cena.get("_camera")
		var por := {}
		var total_sup := 0
		var vis_sup := 0
		var mm := 0
		var detalhe := 0
		var planos := cam.get_frustum()
		for n in root.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = n
			if not g.is_visible_in_tree():
				continue
			var sup := 0
			var aabb := AABB()
			if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
				sup = (g as MeshInstance3D).mesh.get_surface_count()
				aabb = (g as MeshInstance3D).get_aabb()
			elif g is MultiMeshInstance3D:
				mm += 1
				sup = 1
				var m3 := (g as MultiMeshInstance3D).multimesh
				if m3 != null and m3.mesh != null:
					sup = m3.mesh.get_surface_count()
					aabb = m3.get_aabb()
			else:
				sup = 1
				aabb = g.get_aabb()
			var ga := g.global_transform * aabb
			var dentro := true
			for pl in planos:
				var c := ga.get_center()
				var r := ga.size.length() * 0.5
				if pl.distance_to(c) > r:
					dentro = false
					break
			var vr: float = g.visibility_range_end
			if vr > 0.0 and ga.get_center().distance_to(cam.global_position) > vr:
				dentro = false
			total_sup += sup
			if dentro and String(g.name).begins_with("@") and String(g.get_parent().name).begins_with("@") and detalhe < 25:
				detalhe += 1
				var mat := ""
				if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
					var m := (g as MeshInstance3D).mesh
					mat = "%s sup=%d mat0=%s" % [m.get_class(), sup, str(g.get_surface_override_material(0) if (g as MeshInstance3D).get_surface_override_material_count() > 0 else m.surface_get_material(0))]
				print("  DET ", g.get_path(), " ", mat, " pos=", ga.get_center())
			if dentro:
				vis_sup += sup
				var k := _grupo(g)
				por[k] = int(por.get(k, 0)) + sup
		print("SUPERFICIES total %d, na tela %d, multimesh %d" % [total_sup, vis_sup, mm])
		var ks := por.keys()
		ks.sort_custom(func(a, b): return por[a] > por[b])
		for k in ks.slice(0, 40):
			print("  %5d  %s" % [por[k], k])
		print("render draw calls: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/desenhos_%s.jpg" % OS.get_environment("FOTO"), 0.85)
		return true
	return false
