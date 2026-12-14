extends SceneTree
## Depuração (D-255): a pipa de lado, com o cabresto da física e o curto.
const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
var _q := 0

func _initialize() -> void:
	process_frame.connect(_montar, CONNECT_ONE_SHOT)

func _montar() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	for k in 2:
		var kv := KiteView.new()
		kv.set("cabresto_curto", k == 1)
		raiz.add_child(kv)
		kv.call("construir", KiteDefinition.pipa_rio(), Estilos.ESTILOS[0])
		kv.position = Vector3(0.0, 0.0, -1.2 * k)
		kv.rotation_degrees = Vector3(0, 0, 0)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.6, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.8)
	we.environment = env
	raiz.add_child(we)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.position = Vector3(1.6, 0.0, -0.6)
	cam.look_at(Vector3(0, 0.0, -0.6))
	cam.current = true
	process_frame.connect(_foto)

func _foto() -> void:
	_q += 1
	if _q < 4:
		return
	root.get_viewport().get_texture().get_image().save_png("/tmp/dbg/cabresto.png")
	quit()
