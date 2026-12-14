extends SceneTree
## Depuração (D-256): carro, moto e bicicleta lado a lado, no sol.
## godot --path . --rendering-method gl_compatibility --script res://tools/debug/ver_veiculos.gd
const Veiculo := preload("res://game/vida/veiculo.gd")

func _initialize() -> void:
	process_frame.connect(_montar, CONNECT_ONE_SHOT)

var _q := 0
var _cam: Camera3D
var _vista := 0

func _montar() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var itens := [[Veiculo.CARRO, Vector3(-3.2, 0, 0), Color(0.85, 0.1, 0.1), 0], [Veiculo.CARRO, Vector3(-3.2, 0, 5.0), Color(0.1, 0.3, 0.8), 2],
		[Veiculo.MOTO, Vector3(0.4, 0, 0.5), Color(0.1, 0.35, 0.85), -1], [Veiculo.BICICLETA, Vector3(2.4, 0, 0.5), Color(0.9, 0.5, 0.05), -1]]
	for it in itens:
		var v: Node3D = Veiculo.new()
		raiz.add_child(v)
		if int(it[3]) >= 0:
			v.set("modelo_carro", int(it[3]))
		v.call("construir", it[0], it[2])
		v.position = it[1]
		v.rotation.y = PI * 0.5
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.3, 0.3, 0.32)
	chao.material_override = mc
	raiz.add_child(chao)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var ceu := Sky.new()
	ceu.sky_material = ProceduralSkyMaterial.new()
	env.sky = ceu
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.85
	we.environment = env
	raiz.add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-45, 35, 0)
	luz.shadow_enabled = true
	luz.light_energy = 1.4
	raiz.add_child(luz)
	_cam = Camera3D.new()
	raiz.add_child(_cam)
	_cam.fov = 50
	_posicionar()
	_cam.current = true
	process_frame.connect(_foto)

const VISTAS := [[Vector3(0.0, 2.2, 7.0), Vector3(-0.5, 0.7, 0.5)], [Vector3(1.4, 1.5, 3.0), Vector3(1.4, 0.65, 0.5)], [Vector3(-0.8, 1.6, 4.5), Vector3(-3.2, 0.6, 1.5)]]

func _posicionar() -> void:
	var vv: Array = VISTAS[_vista]
	_cam.position = vv[0]
	_cam.look_at(vv[1])

func _foto() -> void:
	_q += 1
	if _q < 4:
		return
	_q = 0
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("/tmp/dbg/veiculos_%d.png" % _vista)
	_vista += 1
	if _vista >= VISTAS.size():
		quit()
		return
	_posicionar()
