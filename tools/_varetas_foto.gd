extends SceneTree
## Fotos de perto das pipas do catálogo, de frente (como o pipeiro vê) e de
## lado, para conferir as varetas (D-308).
const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")
var q := 0
var saida := "/tmp/var"
var inicio := 0
var lado := false
var vistas: Array = []
var carga := 0.0
var tras := false
var so := -1

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)
		if a.begins_with("--inicio="): inicio = int(a.substr(9))
		if a == "--lado": lado = true
		if a == "--tras": tras = true
		if a.begins_with("--so="): so = int(a.substr(5))
		if a.begins_with("--carga="): carga = float(a.substr(8))
	var r := Node3D.new(); root.add_child(r)
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.8, 0.8, 0.85); env.ambient_light_energy = 0.6
	we.environment = env; r.add_child(we)
	var sol := DirectionalLight3D.new(); sol.rotation_degrees = Vector3(-35, 20, 0); r.add_child(sol)
	var cam := Camera3D.new(); r.add_child(cam); cam.fov = 40
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.2
	if lado:
		cam.look_at_from_position(Vector3(10, 0, 0.0), Vector3.ZERO)
	elif tras:
		cam.look_at_from_position(Vector3(0, -3, -10), Vector3.ZERO)
	else:
		cam.look_at_from_position(Vector3(0, -3, 10), Vector3.ZERO)
	if so >= 0:
		cam.size = 1.3
	for k in (1 if so >= 0 else 16):
		var i := inicio + k if so < 0 else so
		if i >= Estilos.ESTILOS.size():
			break
		var def := FreeMode.kite_for(i)
		var kb := KiteBody.new(def)
		var x := (k % 4) * 1.05 - 1.6
		var y := 1.55 - (k / 4) * 1.05
		kb.position = Vector3(x, y, 0.0) if not lado else Vector3(0.0, y, x)
		if so >= 0:
			kb.position = Vector3.ZERO
		# a face para a câmera (o pipeiro fica na frente: +z)
		kb.rotation = Quaternion.IDENTITY if not lado else Quaternion(Vector3.UP, deg_to_rad(90.0))
		var v := KiteView.new()
		r.add_child(v)
		v.construir(def, Estilos.ESTILOS[i])
		v.atualizar(kb)
		vistas.append([v, kb])
		var rot := Label3D.new(); rot.text = "%d %s" % [i, Estilos.ESTILOS[i]["nome"]]; rot.font_size = 28; rot.pixel_size = 0.0025
		rot.position = kb.position + Vector3(0, -0.47, 0.2); r.add_child(rot)
		if lado: rot.rotation_degrees = Vector3(0, 90, 0)

func _process(_d: float) -> bool:
	q += 1
	for vk in vistas:
		(vk[0] as Node).call("atualizar", vk[1])
		if carga > 0.0:
			(vk[0] as Node).call("envergar", carga, 0.0, 0.1)
	if q == 40:
		root.get_viewport().get_texture().get_image().save_png("%s/var_%02d%s%s%s.png" % [saida, inicio if so < 0 else 100 + so, "_lado" if lado else "", "_tras" if tras else "", "_c" if carga > 0.0 else ""])
		return true
	return false
