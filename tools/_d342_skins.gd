extends SceneTree
## D-342: fotos das skins animadas (pipas raras), em dois momentos.
const Estilos := preload("res://game/views/estilos_pipa.gd")
const KiteView := preload("res://game/views/kite_view.gd")
var q := 0
var cam: Camera3D
const NOMES := ["Caveira em Chamas", "Águia Coroada", "Fênix de Fogo", "Olho Cósmico", "Dragão Dourado", "Coroa Cromada"]
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d342")
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.35, 0.6, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment = e
	root.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.6, 0.3, 0.0)
	root.add_child(sol)
	var x := -2.5
	for n in NOMES:
		var idx := -1
		for i in Estilos.ESTILOS.size():
			if String(Estilos.ESTILOS[i]["nome"]) == n:
				idx = i
		if idx < 0:
			print("FALTA ", n)
			continue
		var v: Node3D = KiteView.new()
		root.add_child(v)
		v.call("construir", FreeMode.kite_for(idx), Estilos.ESTILOS[idx])
		v.position = Vector3(x, 0.0, 0.0)
		v.rotation.y = PI
		x += 1.0
	cam = Camera3D.new()
	cam.fov = 38
	root.add_child(cam)
	cam.position = Vector3(0.0, 0.0, 3.4)
func _process(_d: float) -> bool:
	q += 1
	if q in [30, 38, 46]:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/d342/skins_%d.jpg" % q, 0.9)
		print("FOTO ", q)
	return q >= 46
