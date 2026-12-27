extends SceneTree
## D-335: boneco anime de perto e de longe (confere o LOD e o esqueleto).
const Pessoa := preload("res://game/world/pessoa.gd")
var q := 0
var ps: Array = []
func _initialize() -> void:
	var cam := Camera3D.new()
	cam.fov = 50
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.3, 3.2), Vector3(0, 1.0, 0))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(sol)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.6, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	root.add_child(env)
	var t0 := Time.get_ticks_msec()
	for k in 3:
		var p: Node3D = Pessoa.new()
		root.add_child(p)
		p.call("construir_pessoa", 13 + k * 3, k != 1, Color(0.8, 0.2, 0.2))
		p.position = [Vector3(-0.6, 0, 0), Vector3(0.6, 0, 0), Vector3(3.0, 0, -45.0)][k]
		ps.append(p)
	print("montar 3 bonecos: %d ms" % (Time.get_ticks_msec() - t0))
func _process(d: float) -> bool:
	q += 1
	if q == 40:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/lod_boneco.jpg", 0.92)
		print("tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		for mi in root.find_children("anime_corpo", "MeshInstance3D", true, false):
			var m: ArrayMesh = (mi as MeshInstance3D).mesh
			print("  lods ", m.surface_get_lods(0) if m.has_method("surface_get_lods") else "?")
			break
		return true
	return false
