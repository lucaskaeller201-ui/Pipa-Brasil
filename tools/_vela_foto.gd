extends SceneTree
## D-303: fotos da sua pipa de perto no vento (a vela mole).
var cena: Node
var q := 0
var cm: Camera3D
var tag := "v"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="): tag = a.substr(6)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
	cm = Camera3D.new()

func _process(_d: float) -> bool:
	q += 1
	for n in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	if q == 6:
		cena.call("_definir", "hora", "manha")
	if q == 20:
		cena.call("_jogar")
	if q == 60:
		cena.call("_colocar_no_alto")
	if q >= 300:
		var eu: Flyer = cena.get("modo").you()
		var k := eu.kite.position
		var atras := (eu.hand_position - k).normalized()
		var lado := atras.cross(Vector3.UP).normalized()
		if cm.get_parent() == null:
			cena.add_child(cm)
		cm.fov = 30
		var deLado := OS.get_cmdline_user_args().has("--lado")
		cm.look_at_from_position(k + (lado * 2.4 + atras * 0.4 if deLado else atras * 2.2 + lado * 1.4) + Vector3(0, 0.3, 0), k)
		if q % 10 == 0:
			var vs = (cena.get("_vistas") as Dictionary).get(eu)
			if vs != null and vs.get("_mat_vela") != null:
				var m: ShaderMaterial = vs.get("_mat_vela")
				print("VELA bojo %.3f tremor %.4f freq %.1f vento %s vel %s" % [m.get_shader_parameter("vela_bojo"), m.get_shader_parameter("tremor"), m.get_shader_parameter("tremor_freq"), str(eu.kite.last_wind), str(eu.kite.velocity)])
		cm.current = true
	if q in [304, 306, 308, 330]:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/hud/%s_%d.jpg" % [tag, q], 0.9)
	return q >= 331
