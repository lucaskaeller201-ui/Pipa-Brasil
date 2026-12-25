extends SceneTree
## D-293: fotos das roupas novas para o Lucas escolher (um estilo por foto).
const Pessoa := preload("res://game/world/pessoa.gd")
const Anime := preload("res://game/world/anime.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
var q := 0
var cam: Camera3D
var ps: Array = []
var estilo := "moletom"
var saida := "/tmp/estilos"
const CORES := {
	"moletom": [{"a": Color(0.1, 0.1, 0.13), "b": Color(0.1, 0.1, 0.13), "c": Color(0.2, 0.2, 0.24), "d": Color(0.1, 0.1, 0.13), "e": Color(1.0, 0.45, 0.1), "sapato": Color(0.95, 0.95, 0.95), "sola": Color(0.9, 0.3, 0.1)},
		{"a": Color(0.85, 0.12, 0.16), "b": Color(0.85, 0.12, 0.16), "c": Color(0.08, 0.08, 0.1), "d": Color(0.85, 0.12, 0.16), "e": Color(0.97, 0.97, 0.97), "sapato": Color(0.08, 0.08, 0.1), "sola": Color(0.97, 0.97, 0.97)},
		{"a": Color(0.55, 0.4, 0.85), "b": Color(0.55, 0.4, 0.85), "c": Color(0.95, 0.95, 0.93), "d": Color(0.55, 0.4, 0.85), "e": Color(1.0, 0.85, 0.2), "sapato": Color(0.97, 0.97, 0.97), "sola": Color(0.55, 0.4, 0.85)}],
	"jaqueta": [{"a": Color(0.08, 0.14, 0.36), "b": Color(0.95, 0.93, 0.88), "c": Color(0.3, 0.32, 0.25), "d": Color(0.95, 0.93, 0.88), "e": Color(0.08, 0.14, 0.36), "camisa": Color(0.1, 0.1, 0.12), "sapato": Color(0.95, 0.95, 0.95), "sola": Color(0.1, 0.1, 0.12)},
		{"a": Color(0.6, 0.06, 0.1), "b": Color(0.08, 0.08, 0.1), "c": Color(0.12, 0.12, 0.14), "d": Color(0.98, 0.8, 0.2), "e": Color(0.6, 0.06, 0.1), "camisa": Color(0.97, 0.97, 0.97), "sapato": Color(0.08, 0.08, 0.1), "sola": Color(0.97, 0.97, 0.97)},
		{"a": Color(0.06, 0.36, 0.22), "b": Color(0.95, 0.93, 0.88), "c": Color(0.25, 0.3, 0.45), "d": Color(1.0, 0.82, 0.1), "e": Color(0.06, 0.36, 0.22), "camisa": Color(0.97, 0.97, 0.97), "sapato": Color(0.97, 0.97, 0.97), "sola": Color(0.06, 0.36, 0.22)}],
	"colegial": [{"a": Color(0.06, 0.06, 0.08), "b": Color(0.06, 0.06, 0.08), "c": Color(0.06, 0.06, 0.08), "d": Color(0.06, 0.06, 0.08), "e": Color(0.95, 0.78, 0.3), "sapato": Color(0.1, 0.08, 0.07), "sola": Color(0.05, 0.05, 0.05)},
		{"a": Color(0.08, 0.1, 0.24), "b": Color(0.08, 0.1, 0.24), "c": Color(0.08, 0.1, 0.24), "d": Color(0.08, 0.1, 0.24), "e": Color(0.95, 0.78, 0.3), "sapato": Color(0.1, 0.08, 0.07), "sola": Color(0.05, 0.05, 0.05)},
		{"a": Color(0.92, 0.92, 0.9), "b": Color(0.92, 0.92, 0.9), "c": Color(0.15, 0.15, 0.2), "d": Color(0.92, 0.92, 0.9), "e": Color(0.95, 0.78, 0.3), "sapato": Color(0.1, 0.08, 0.07), "sola": Color(0.05, 0.05, 0.05)}],
	"ninja": [{"a": Color(0.07, 0.07, 0.09), "b": Color(0.07, 0.07, 0.09), "c": Color(0.1, 0.1, 0.13), "d": Color(0.85, 0.85, 0.82), "e": Color(0.8, 0.1, 0.12)},
		{"a": Color(0.12, 0.16, 0.3), "b": Color(0.12, 0.16, 0.3), "c": Color(0.08, 0.1, 0.18), "d": Color(0.9, 0.9, 0.88), "e": Color(1.0, 0.75, 0.1)},
		{"a": Color(0.45, 0.08, 0.12), "b": Color(0.45, 0.08, 0.12), "c": Color(0.08, 0.06, 0.07), "d": Color(0.15, 0.12, 0.12), "e": Color(0.9, 0.9, 0.88)}],
}

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--estilo="): estilo = a.substr(9)
		if a.begins_with("--saida="): saida = a.substr(8)
	DirAccess.make_dir_recursive_absolute(saida)
	var r := Node3D.new(); root.add_child(r)
	var luz: Dictionary = Ambiente.luz_da_hora("meio_dia")
	var we := WorldEnvironment.new(); we.environment = luz["env"]; r.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 155, 0); l.light_energy = float(luz["h"]["sol_forca"]); l.shadow_enabled = true; r.add_child(l)
	var chao := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); chao.mesh = pm
	var cm := StandardMaterial3D.new(); cm.albedo_color = Color(0.55, 0.32, 0.25); chao.material_override = cm; r.add_child(chao)
	var nomes := ["Male_Adult_01", "Female_Adult_02", "Male_Adult_09"]
	for i in 3:
		var p = Pessoa.new(); r.add_child(p)
		p.construir_modelo(nomes[i], false)
		Anime.vestir_estilo(p.get("_anime"), estilo, CORES[estilo][i])
		p.position = Vector3((i - 1) * 0.95, 0, abs(i - 1) * 0.35)
		p.set("posando", true)
		ps.append(p)
	cam = Camera3D.new(); r.add_child(cam); cam.fov = 34

func _process(d):
	q += 1
	for p in ps:
		p.call("atualizar", p.global_position + Vector3(0.29, 0.88, -0.02), p.global_position + Vector3(0, 1.5, -10), 0.0, d)
		p.rotation.y = 0.0
	if q == 3:
		cam.look_at_from_position(Vector3(0.9, 1.45, -4.4), Vector3(0.0, 1.0, 0.2))
	if q == 8:
		root.get_viewport().get_texture().get_image().save_png(saida + "/%s.png" % estilo)
		cam.look_at_from_position(Vector3(0.45, 1.55, -1.6), Vector3(0.0, 1.3, 0.0))
	if q == 12:
		root.get_viewport().get_texture().get_image().save_png(saida + "/%s_perto.png" % estilo)
		return true
	return false
