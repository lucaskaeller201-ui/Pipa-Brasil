extends SceneTree
## Conta triângulos na tela por grupo (frustum + visibility_range), no Bairro.
var cena: Node
var q := 0
func _initialize() -> void:
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _grupo(n: Node) -> String:
	var p := n.get_parent()
	var pp := p.get_parent() if p != null else null
	var f := func(x: Node) -> String: return String(x.name).rstrip("0123456789@_ ") if x != null else ""
	return "%s/%s/%s" % [f.call(pp), f.call(p), f.call(n)]
static func _tris(m: Mesh) -> int:
	var t := 0
	if m == null:
		return 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s) if m is ArrayMesh else m.surface_get_arrays(s)
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx != null and (idx as PackedInt32Array).size() > 0:
			t += (idx as PackedInt32Array).size() / 3
		else:
			t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t
func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q == 20:
		cena.call("_jogar")
	if q == 40:
		for i in modo.players.size():
			modo.players[i]["espera"] = -1.0
			modo._lancar(i, 45.0, 50.0)
	if q == 160:
		var cam: Camera3D = cena.get("_camera")
		var planos := cam.get_frustum()
		var por := {}
		var cache := {}
		var total := 0
		for n in root.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = n
			if not g.is_visible_in_tree():
				continue
			var tri := 0
			var aabb := g.get_aabb()
			if g is MeshInstance3D:
				var m := (g as MeshInstance3D).mesh
				if m == null: continue
				if not cache.has(m): cache[m] = _tris(m)
				tri = cache[m]
			elif g is MultiMeshInstance3D:
				var mm := (g as MultiMeshInstance3D).multimesh
				if mm == null or mm.mesh == null: continue
				if not cache.has(mm.mesh): cache[mm.mesh] = _tris(mm.mesh)
				var nvis := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
				tri = cache[mm.mesh] * nvis
			else:
				continue
			var ga := g.global_transform * aabb
			var dentro := true
			for pl in planos:
				if pl.distance_to(ga.get_center()) > ga.size.length() * 0.5:
					dentro = false
					break
			var vr: float = g.visibility_range_end
			if vr > 0.0 and ga.get_center().distance_to(cam.global_position) > vr:
				dentro = false
			if not dentro: continue
			var k := _grupo(g)
			por[k] = int(por.get(k, 0)) + tri
			total += tri
		print("TRI na tela (conta) %d  render: tri %d desenhos %d" % [total, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		var ks := por.keys()
		ks.sort_custom(func(a, b): return por[a] > por[b])
		for k in ks.slice(0, 30):
			print("  %8d  %s" % [por[k], k])
		return true
	return false
