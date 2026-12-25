extends SceneTree
## Mede a cor de pele de cada personagem (mediana dos texels do rosto e das mãos).
## godot --headless --path . --script res://tools/_medir_peles.gd

const NOMES := ["Male_Adult_01", "Male_Adult_20", "Male_Adult_16", "Male_Adult_09", "Male_Adult_11",
	"Female_Adult_01", "Female_Adult_02", "Female_Adult_03", "Female_Adult_04", "Female_Adult_05"]


func _initialize() -> void:
	for nome in NOMES:
		var cena := load("res://assets/personagens/" + nome + ".glb") as PackedScene
		var m := cena.instantiate()
		var esq: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		var alvos := {}
		for b in esq.get_bone_count():
			var bn := esq.get_bone_name(b).to_lower()
			if bn.ends_with("r hand") or bn.ends_with("l hand"):
				alvos[b] = true
		var cores: Array[Color] = []
		for no in m.find_children("*", "MeshInstance3D", true, false):
			var mi := no as MeshInstance3D
			if mi.mesh == null or mi.skin == null:
				continue
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
				if mat == null or mat.albedo_texture == null or s != 0:
					continue
				var img := mat.albedo_texture.get_image()
				if img == null:
					continue
				if img.is_compressed():
					img.decompress()
				var arr := mi.mesh.surface_get_arrays(s)
				var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
				var ossos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
				var n := uvs.size()
				var por := ossos.size() / maxi(n, 1)
				for v in n:
					var ok := false
					for k in por:
						var bi := ossos[v * por + k]
						var sb := mi.skin.get_bind_bone(bi)
						if sb < 0:
							sb = esq.find_bone(String(mi.skin.get_bind_name(bi)))
						if alvos.has(sb) and pesos[v * por + k] > 0.9:
							ok = true
					if ok:
						var uv := uvs[v]
						var px := clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1)
						var py := clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1)
						cores.append(img.get_pixel(px, py))
				print("   ", nome, " textura ", mat.albedo_texture.resource_path, " ", img.get_size())
		cores.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
		if cores.is_empty():
			print(nome, ": nada")
		else:
			var med := cores[cores.size() / 2]
			print("%s: Color(%.3f, %.3f, %.3f)  (%d texels)" % [nome, med.r, med.g, med.b, cores.size()])
		m.free()
	quit()
