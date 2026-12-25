extends SceneTree
func _init() -> void:
	for nome in ["Male_Adult_01", "Male_Adult_20", "Male_Adult_16", "Male_Adult_09", "Male_Adult_11"]:
		var cena: PackedScene = load("res://assets/personagens/" + nome + ".glb")
		var m := cena.instantiate() as Node3D
		for no in m.find_children("bone_cap*", "MeshInstance3D", true, false):
			var mi := no as MeshInstance3D
			var arr := mi.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var xf := Transform3D.IDENTITY
			var ymin := INF
			var ymax := -INF
			for p in v:
				var q := xf * p
				ymin = minf(ymin, q.y)
				ymax = maxf(ymax, q.y)
			var crown_z := Vector2(INF, -INF)
			var brim_z := Vector2(INF, -INF)
			var crown_x := Vector2(INF, -INF)
			for p in v:
				var q := xf * p
				if q.y > ymin + 0.025:
					crown_z = Vector2(minf(crown_z.x, q.z), maxf(crown_z.y, q.z))
					crown_x = Vector2(minf(crown_x.x, q.x), maxf(crown_x.y, q.x))
				else:
					brim_z = Vector2(minf(brim_z.x, q.z), maxf(brim_z.y, q.z))
			print(nome, " nv=", v.size(), " y ", ymin, "..", ymax, " coroa z ", crown_z, " x ", crown_x, " baixo z ", brim_z, " surfaces ", mi.mesh.get_surface_count())
		# cabeça: osso head global
		var esq := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var hb := esq.find_bone("Bip01 Head")
		print("   head rest global ", esq.get_bone_global_rest(hb).origin)
	quit()
