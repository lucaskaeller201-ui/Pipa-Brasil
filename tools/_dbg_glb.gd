extends SceneTree
func _init() -> void:
	for p in ["res://assets/teste_cartoon/kaykit/Rogue.glb", "res://assets/teste_cartoon/kenney_plat/character.glb"]:
		var n := (load(p) as PackedScene).instantiate()
		var aabb := AABB()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			aabb = aabb.merge((mi as MeshInstance3D).get_aabb())
		var ap := n.find_children("*", "AnimationPlayer", true, false)
		var anims: Array = []
		if not ap.is_empty():
			anims = (ap[0] as AnimationPlayer).get_animation_list()
		print(p, " aabb ", aabb, " anims ", anims.size(), " ", anims.slice(0, 40))
	quit()
