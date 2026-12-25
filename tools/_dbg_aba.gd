extends SceneTree
const Pessoa := preload("res://game/world/pessoa.gd")
func _init() -> void:
	var m: ArrayMesh = Pessoa.malha_bone("Male_Adult_20")
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = m.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	print("aabb ", m.get_aabb())
	var n := 0
	for i in v.size():
		if absf(v[i].x) < 0.004 and v[i].z > 0.1:
			print(v[i], " cor ", c[i].r)
			n += 1
	quit()
