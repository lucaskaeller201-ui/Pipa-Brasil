extends SceneTree
## D-297: fotos do estouro do corte e do rastro da pipa (sessão do Claude).
const Efeitos := preload("res://game/world/efeitos.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
var q := 0
var fx: Node3D
var cam: Camera3D
var pipa: MeshInstance3D

func _initialize() -> void:
	var r := Node3D.new(); root.add_child(r)
	var luz: Dictionary = Ambiente.luz_da_hora("dia")
	var we := WorldEnvironment.new(); we.environment = luz["env"]; r.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 150, 0); r.add_child(l)
	cam = Camera3D.new(); r.add_child(cam); cam.fov = 50
	cam.look_at_from_position(Vector3(0, 2, -40), Vector3(0, 34, 10))
	fx = Efeitos.new(); r.add_child(fx)
	pipa = MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.9, 1.1, 0.05); pipa.mesh = pm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.9, 0.2, 0.3); pipa.material_override = m
	r.add_child(pipa)

func _process(d: float) -> bool:
	q += 1
	var t := q / 60.0
	var p := Vector3(sin(t * 2.4) * 14.0, 34.0 + cos(t * 3.1) * 5.0, 10.0)
	pipa.position = p
	fx.set("cor_rastro", Color(1.0, 0.45, 0.08))
	fx.call("atualizar", p, cam.global_position, 1.0 / 60.0)
	if q == 60:
		fx.call("estouro", Vector3(3, 37, 12), Color(1.0, 0.45, 0.08))
	if q == 66:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/hud/fx_estouro1.jpg", 0.85)
	if q == 80:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/hud/fx_estouro2.jpg", 0.85)
	if q == 130:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/hud/fx_rastro.jpg", 0.85)
		return true
	return false
