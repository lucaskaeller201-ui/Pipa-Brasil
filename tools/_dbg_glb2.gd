extends SceneTree
func _init() -> void:
	for p in ["res://assets/teste_cartoon/kaykit/Rogue.glb", "res://assets/teste_cartoon/kaykit/Barbarian.glb"]:
		var n := (load(p) as PackedScene).instantiate()
		var nomes: Array = []
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			nomes.append(mi.name)
		print(p, " ", nomes)
	quit()
