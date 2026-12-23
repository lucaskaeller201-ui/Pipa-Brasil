extends SceneTree
## D-309: a carretilha de perto com voltas de linha branca por cima da preta.
const Carretilha3D := preload("res://game/views/carretilha_3d.gd")
var q := 0
var cs: Array = []

func _initialize() -> void:
	var r := Node3D.new(); root.add_child(r)
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.55, 0.72, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.8, 0.85); env.ambient_light_energy = 0.7
	we.environment = env; r.add_child(we)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-35, 40, 0); r.add_child(sol)
	var cam := Camera3D.new(); r.add_child(cam); cam.fov = 35
	cam.look_at_from_position(Vector3(0.0, 0.32, 0.75), Vector3(0.0, 0.0, 0.0))
	var b1 := Bobina.new(Color(0.08, 0.08, 0.09), [], 800.0, 914.0)
	b1.amarrar(Color(0.95, 0.95, 0.95), [], 50.0)
	b1.recolher(Bobina.METROS_POR_VOLTA * 1.0)
	var b2 := Bobina.new(Color(0.08, 0.08, 0.09), [], 800.0, 914.0)
	b2.amarrar(Color(0.95, 0.95, 0.95), [], 80.0)
	b2.recolher(Bobina.METROS_POR_VOLTA * 40.0)
	var b3 := Bobina.new(Color(0.08, 0.08, 0.09), [], 300.0, 914.0)
	for k in 3:
		var c: Node3D = Carretilha3D.new(0, Color(0.1, 0.1, 0.1))
		r.add_child(c)
		c.position = Vector3(-0.32 + k * 0.32, 0.0, 0.0)
		c.rotation = Vector3(0.0, -0.35, 0.0)
		cs.append([c, [b1, b2, b3][k]])

func _process(_d: float) -> bool:
	q += 1
	for e in cs:
		(e[0] as Node).call("mostrar_bobina", (e[1] as Bobina).desenho())
	if q == 10:
		root.get_viewport().get_texture().get_image().save_png("/tmp/bobina.png")
		return true
	return false
