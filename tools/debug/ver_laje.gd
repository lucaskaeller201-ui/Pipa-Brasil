extends SceneTree
## Depuração (D-251): uma casa de laje do estilo novo vista de cima.
const CasaEstilo := preload("res://game/world/casa_estilo.gd")
const Bairro := preload("res://game/world/bairro.gd")

func _initialize() -> void:
	process_frame.connect(_montar, CONNECT_ONE_SHOT)

var _q := 0

func _montar() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var ce := CasaEstilo.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 3:
		ce.casa(Vector3(-9.0 * k - 9.0, 0, -12), Vector3(7, 3 + 3 * (k % 2), 7), 1.0, rng, {"telhado": false})
	ce.casa(Vector3(0, 0, 0), Vector3(7, 3, 7), 1.0, rng, {"telhado": false})
	ce.casa(Vector3(9, 0, 0), Vector3(7, 3, 7), 1.0, rng, {"telhado": true})
	var mi := MeshInstance3D.new()
	mi.mesh = ce.malha()
	mi.material_override = CasaEstilo.material()
	raiz.add_child(mi)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Bairro._st_caixa(st, Vector3(-7, 1.5, 0), Vector3(3, 3, 3), Color(0.9, 0.3, 0.3))
	var mi2 := MeshInstance3D.new()
	mi2.mesh = st.commit()
	var m2 := StandardMaterial3D.new()
	m2.vertex_color_use_as_albedo = true
	mi2.material_override = m2
	raiz.add_child(mi2)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	chao.mesh = pm
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.1, 0.8, 0.1)
	chao.material_override = mc
	raiz.add_child(chao)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.6, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.45, 0.5)
	we.environment = env
	raiz.add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, 30, 0)
	raiz.add_child(luz)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.position = Vector3(1.5, 2.6, 7.5)
	cam.look_at(Vector3(0.5, 1.6, 3.5))
	cam.current = true
	process_frame.connect(_foto)

func _foto() -> void:
	_q += 1
	if _q < 4:
		return
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("/tmp/dbg/laje.png")
	quit()
