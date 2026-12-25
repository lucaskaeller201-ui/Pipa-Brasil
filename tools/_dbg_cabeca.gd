extends SceneTree
func _init() -> void:
	for nome in ["Male_Adult_01", "Male_Adult_20", "Male_Adult_16", "Male_Adult_09", "Male_Adult_11"]:
		var cena: PackedScene = load("res://assets/personagens/" + nome + ".glb")
		var m := cena.instantiate() as Node3D
		var esq := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var hb := esq.find_bone("Bip01 Head")
		var pts := PackedVector3Array()
		for no in m.find_children("*", "MeshInstance3D", true, false):
			var mi := no as MeshInstance3D
			if mi.skin == null or mi.name.begins_with("bone_cap"):
				continue
			var sk := mi.skin
			var mapa := {}
			for k in sk.get_bind_count():
				mapa[k] = esq.find_bone(sk.get_bind_name(k)) if sk.get_bind_name(k) != "" else sk.get_bind_bone(k)
			for sidx in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(sidx)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var bo = arr[Mesh.ARRAY_BONES]
				var we = arr[Mesh.ARRAY_WEIGHTS]
				if bo == null:
					continue
				var nb := int(bo.size() / v.size())
				for i in v.size():
					var wh := 0.0
					for j in nb:
						if int(mapa.get(int(bo[i * nb + j]), -1)) == hb:
							wh += float(we[i * nb + j])
					if wh > 0.6:
						pts.append(v[i])
		var top := -INF
		for p in pts:
			top = maxf(top, p.y)
		for dy in [0.03, 0.06, 0.09]:
			var xr := Vector2(INF, -INF)
			var zr := Vector2(INF, -INF)
			for p in pts:
				if absf(p.y - (top - dy)) < 0.006:
					xr = Vector2(minf(xr.x, p.x), maxf(xr.y, p.x))
					zr = Vector2(minf(zr.x, p.z), maxf(zr.y, p.z))
			print(nome, " topo %.3f  -%.2f: x %.3f..%.3f z %.3f..%.3f" % [top, dy, xr.x, xr.y, zr.x, zr.y])
		m.free()
	quit()
