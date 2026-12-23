extends SceneTree
## D-312: o boneco andando e correndo (de lado), quadro a quadro.
const Pessoa := preload("res://game/world/pessoa.gd")
var q := 0
var saida := "/tmp/corre"
var corpos: Array = []
var vels := [1.9, 4.0, 6.8]
var cam: Camera3D

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)
	DirAccess.make_dir_recursive_absolute(saida)
	var r := Node3D.new(); root.add_child(r)
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.6, 0.78, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.8, 0.85); env.ambient_light_energy = 0.7
	we.environment = env; r.add_child(we)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-40, 30, 0); r.add_child(sol)
	var chao := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 40); chao.mesh = pm; r.add_child(chao)
	var mc := StandardMaterial3D.new(); mc.albedo_color = Color(0.55, 0.5, 0.45); chao.material_override = mc
	for k in 3:
		var c: Node3D = Pessoa.new()
		r.add_child(c)
		c.call("construir_pessoa", k, false, Color(0.3, 0.3, 0.8))
		c.position = Vector3(0.0, 0.0, -float(k) * 1.6)
		c.rotation.y = -PI * 0.5   # olhando para +x
		c.set("sem_linha", true)
		c.set("com_poeira", true)
		corpos.append(c)
	cam = Camera3D.new(); r.add_child(cam); cam.fov = 40

func _process(d: float) -> bool:
	q += 1
	var dt := 1.0 / 30.0
	for k in 3:
		var c: Node3D = corpos[k]
		var v: float = vels[k]
		c.position.x += v * dt
		c.call("andar", Vector3(v, 0.0, 0.0), dt)
		c.call("atualizar", c.global_position + Vector3(0.3, 1.2, 0.0), c.global_position + Vector3(10.0, 1.5, 0.0), 0.0, dt)
	var meio: Node3D = corpos[2]
	cam.look_at_from_position(Vector3(meio.position.x, 1.0, 2.0), Vector3(meio.position.x, 0.9, -3.2))
	if q >= 60 and q < 84 and q % 2 == 0:
		root.get_viewport().get_texture().get_image().save_jpg("%s/r_%03d.jpg" % [saida, q], 0.85)
	return q >= 85
