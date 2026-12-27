extends SceneTree
## D-338: o boneco de perto: andando, no ar e pousando.
const Pessoa := preload("res://game/world/pessoa.gd")
var q := 0
var p: Node3D
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d338")
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	cam.look_at_from_position(Vector3(3.2, 1.2, 0.0), Vector3(0, 0.9, 0))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 60, 0)
	root.add_child(sol)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.6, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	root.add_child(env)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	chao.mesh = pm
	root.add_child(chao)
	p = Pessoa.new()
	root.add_child(p)
	p.call("construir_pessoa", 13, true, Color(0.8, 0.2, 0.2))
	p.set("sem_linha", true)
func _process(_d: float) -> bool:
	q += 1
	var dt := 1.0 / 30.0
	var vel := Vector3(0, 0, -1.4)
	if q < 200:
		p.position += vel * dt
		p.position.z = 0.0
	p.set("no_ar", q >= 60 and q < 72)
	if q >= 60 and q < 72:
		var tq := (q - 60) / 12.0
		p.position.y = 0.45 * sin(tq * PI)
	else:
		p.position.y = 0.0
	p.call("andar", vel, dt)
	p.call("atualizar", p.global_transform * Vector3(0.25, 0.95, -0.2), p.global_position + Vector3(0, 10, -20), 0.0, dt)
	for k in [[40, "b_passo1"], [44, "b_passo2"], [64, "c_no_ar"], [67, "c_no_ar2"], [73, "d_pouso"], [75, "d_pouso2"]]:
		if q == k[0]:
			root.get_viewport().get_texture().get_image().save_jpg("/tmp/d338/%s.jpg" % k[1], 0.9)
	return q >= 76
