extends SceneTree
## D-300: foto de uma pipa com rabiola de 15 m a 60 e 100 m da câmera.
const LinesView := preload("res://game/views/lines_view.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
var q := 0
var lv: MeshInstance3D
var cam: Camera3D
var saida := "/tmp/hud/rl.jpg"
var caudas: Array = []

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)
	var r := Node3D.new(); root.add_child(r)
	var luz: Dictionary = Ambiente.luz_da_hora("dia")
	var we := WorldEnvironment.new(); we.environment = luz["env"]; r.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 150, 0); r.add_child(l)
	cam = Camera3D.new(); r.add_child(cam); cam.fov = 40
	cam.look_at_from_position(Vector3(0, 1.6, 0), Vector3(0, 40, 60))
	lv = LinesView.new(); r.add_child(lv)
	for k in 2:
		var dist := 60.0 if k == 0 else 100.0
		var x := -9.0 if k == 0 else 12.0
		var topo := Vector3(x, dist * 0.6, dist * 0.8)
		var pipa := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.78, 0.9, 0.04); pipa.mesh = pm
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.9, 0.2, 0.3); pipa.material_override = m
		r.add_child(pipa); pipa.position = topo
		pipa.look_at(Vector3(0, 1.6, 0))
		var pts := PackedVector3Array()
		for i in 31:
			var s := i / 30.0
			pts.append(topo + Vector3(0.0, -0.4 - 5.0 * s * s, 15.0 * s * 0.95))
		caudas.append(pts)

func _process(_d: float) -> bool:
	q += 1
	lv.set("camera_position", cam.global_position)
	lv.call("limpar")
	for pts in caudas:
		lv.call("desenhar_cadeia", pts, Color(0.9, 0.9, 0.9, 0.8), 0.0008, 0.5, 2)
		lv.call("desenhar_fitinhas", pts, [Color(1.0, 0.85, 0.1), Color(0.1, 0.6, 1.0)], q / 60.0)
	lv.call("_enviar")
	if q == 20:
		root.get_viewport().get_texture().get_image().save_jpg(saida, 0.9)
		return true
	return false
