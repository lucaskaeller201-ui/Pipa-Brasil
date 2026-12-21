extends SceneTree
## D-294: fotos do sobretudo com a aura (fogo, faíscas, raios) e o emblema.
const Pessoa := preload("res://game/world/pessoa.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
var q := 0
var cam: Camera3D
var ps: Array = []
var hora := "por_do_sol"
var saida := "/tmp/fx"

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hora="): hora = a.substr(7)
		if a.begins_with("--saida="): saida = a.substr(8)
	DirAccess.make_dir_recursive_absolute(saida)
	var r := Node3D.new(); root.add_child(r)
	var luz: Dictionary = Ambiente.luz_da_hora(hora)
	var we := WorldEnvironment.new(); we.environment = luz["env"]; r.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-30, 155, 0); l.light_energy = float(luz["h"]["sol_forca"]); l.light_color = luz["h"]["sol_cor"]; l.shadow_enabled = true; r.add_child(l)
	var chao := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); chao.mesh = pm
	var cm := StandardMaterial3D.new(); cm.albedo_color = Color(0.45, 0.28, 0.22); chao.material_override = cm; r.add_child(chao)
	var nomes := ["Male_Adult_09", "Male_Adult_01", "Female_Adult_04"]
	var roupas := [5, 0, 1]
	for i in 3:
		var p = Pessoa.new(); r.add_child(p)
		p.set("com_aura", true)
		p.construir_modelo(nomes[i], false)
		p.call("vestir", roupas[i])
		p.position = Vector3((i - 1) * 1.05, 0, abs(i - 1) * 0.35)
		p.set("posando", true)
		ps.append(p)
	cam = Camera3D.new(); r.add_child(cam); cam.fov = 36

func _process(d):
	q += 1
	for p in ps:
		p.call("atualizar", p.global_position + Vector3(0.29, 0.88, -0.02), p.global_position + Vector3(0, 1.5, -10), 0.0, 1.0 / 30.0)
		p.rotation.y = 0.0
	if q == 3:
		cam.look_at_from_position(Vector3(0.7, 1.4, -4.3), Vector3(0.0, 1.0, 0.2))
	if q == 70:
		root.get_viewport().get_texture().get_image().save_png(saida + "/frente.png")
		for p in ps:
			p.rotation.y = PI
		cam.look_at_from_position(Vector3(0.0, 1.5, -2.6), Vector3(0.0, 1.2, 0.2))
	if q > 70:
		for p in ps:
			p.rotation.y = PI
	if q == 80:
		root.get_viewport().get_texture().get_image().save_png(saida + "/costas.png")
		cam.look_at_from_position(Vector3(-0.9, 0.5, -1.4), Vector3(-1.05, 0.25, 0.0))
	if q == 86:
		root.get_viewport().get_texture().get_image().save_png(saida + "/pes.png")
		return true
	return false
