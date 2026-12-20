extends SceneTree
## D-286: fotos de teste dos personagens anime (fundo de céu, sol, chão).
const Pessoa := preload("res://game/world/pessoa.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
var hora := "meio_dia"
var quadros := 0
var saida := "/tmp/anime"
var modo := "todos"
var cam: Camera3D

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)
		if a.begins_with("--modo="): modo = a.substr(7)
		if a.begins_with("--hora="): hora = a.substr(7)
	DirAccess.make_dir_recursive_absolute(saida)
	var raiz := Node3D.new()
	root.add_child(raiz)
	var luz: Dictionary = Ambiente.luz_da_hora(hora)
	var we := WorldEnvironment.new()
	we.environment = luz["env"]
	raiz.add_child(we)
	var h: Dictionary = luz["h"]
	var sol := DirectionalLight3D.new()
	sol.light_color = h["sol_cor"]
	sol.light_energy = float(h["sol_forca"])
	sol.rotation_degrees = Vector3(-42, 150, 0)
	sol.shadow_enabled = true
	raiz.add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	chao.mesh = pm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.62, 0.6, 0.56)
	chao.material_override = cm
	raiz.add_child(chao)
	var nomes := ["Male_Adult_01", "Male_Adult_20", "Male_Adult_16", "Male_Adult_09", "Male_Adult_11",
		"Female_Adult_01", "Female_Adult_02", "Female_Adult_03", "Female_Adult_04", "Female_Adult_05"]
	var i := 0
	for nm in nomes:
		var p: Node3D = Pessoa.new()
		raiz.add_child(p)
		p.call("construir_modelo", nm, modo == "bone" and i % 2 == 0, Color(0.75, 0.08, 0.1))
		if modo == "time" or (modo == "vitrine" and i % 3 == 1):
			p.call("vestir", i * 2 + 1)
		if modo == "samurai":
			p.call("vestir", 12 + i % 8)
		if modo == "vitrine" and (i == 0 or i == 7):
			p.call("usar_bone", 3 if i == 0 else 4)
		elif modo == "agasalho" and i % 2 == 1:
			p.call("vestir_agasalho")
		p.set("posando", true)
		p.position = Vector3((i % 5) * 1.05 - 2.1, 0, (i / 5) * 1.6)
		if modo == "vitrine" or modo == "samurai":
			p.position = Vector3((i % 5) * 0.95 - 1.9, 0, (i / 5) * 1.3 + (i % 2) * 0.25)
		p.rotation.y = 0.0
		i += 1
	cam = Camera3D.new()
	cam.fov = 40
	raiz.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, -6.0), Vector3(0, 0.95, 0.8))

func _process(delta: float) -> bool:
	quadros += 1
	for p in root.get_child(0).get_children():
		if p.has_method("atualizar"):
			p.call("atualizar", p.global_position + Vector3(0.3, 1.1, 0.3), p.global_position + Vector3(0, 1.5, -10), 0.0, delta)
			p.rotation.y = 0.0
	if quadros == 4 and (modo == "vitrine" or modo == "samurai"):
		cam.fov = 34
		cam.look_at_from_position(Vector3(-1.2, 1.55, -4.2), Vector3(0.1, 1.15, 0.6))
	if quadros == 8:
		root.get_viewport().get_texture().get_image().save_png(saida + "/geral.png")
		cam.fov = 30
		cam.look_at_from_position(Vector3(-1.75, 1.62, -1.5), Vector3(-1.75, 1.55, 0))
	if quadros == 12:
		root.get_viewport().get_texture().get_image().save_png(saida + "/rosto.png")
		cam.look_at_from_position(Vector3(1.2, 1.55, -1.3), Vector3(1.0, 1.45, 1.6))
	if quadros == 16:
		root.get_viewport().get_texture().get_image().save_png(saida + "/rosto2.png")
		return true
	return false
