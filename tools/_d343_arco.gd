extends SceneTree
## D-340: fotos da pipa envergando (parada e com carga cheia), de frente e de lado.
const Estilos := preload("res://game/views/estilos_pipa.gd")
const KiteView := preload("res://game/views/kite_view.gd")
var q := 0
var vistas: Array = []
var cam: Camera3D
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d343")
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.7, 0.95)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment = e
	root.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 0.6, 0.0)
	root.add_child(sol)
	var nomes := ["Flechinha", "Volantines", "Patang"]
	var x := -1.4
	for n in nomes:
		var idx := 0
		for i in Estilos.ESTILOS.size():
			if String(Estilos.ESTILOS[i]["nome"]).begins_with(n):
				idx = i
				break
		for carga in [0.0, 1.0]:
			var v: Node3D = KiteView.new()
			root.add_child(v)
			v.call("construir", FreeMode.kite_for(idx), Estilos.ESTILOS[idx])
			v.position = Vector3(x, 0.0 if carga == 0.0 else -0.0, 0.0)
			v.set_meta("carga", carga)
			vistas.append(v)
			x += 0.95
	cam = Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
func _process(_d: float) -> bool:
	q += 1
	for v in vistas:
		v.call("envergar", float(v.get_meta("carga")), 0.0, 1.0 / 30.0)
	if q == 30 or q == 31:
		cam.position = Vector3(0.95, 0.1, -2.6)   # de trás? a vela "para você" = +z
		cam.look_at(Vector3(0.95, 0.05, 0.0))
	if q == 40:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/d343/frente.jpg", 0.9)
		cam.position = Vector3(0.95, 1.8, 4.6)
		cam.look_at(Vector3(0.95, 0.0, 0.0))
	if q == 50:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/d343/cima.jpg", 0.9)
		print("FOTO ok")
		return true
	return false
