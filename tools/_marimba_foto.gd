extends SceneTree
## D-320: a marimba na tela (pedra na mão, girando, mira, voando, enrolando).
var cena: Node
var q := 0
var saida := "/tmp/marimba"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	var cam: Camera3D = cena.get("_camera")
	var lt: Node3D = cena.get("_lata_marimba")
	var rv: Node3D = cena.get("_reu_vista")
	var md: Vector3 = cena.call("_mao_da_marimba")
	print("FOTO ", n, " lata ", cam.unproject_position(lt.global_position) if lt != null else "-", " vis ", lt.visible if lt != null else false,
		" mao ", cam.unproject_position(md), " reu ", cam.unproject_position(rv.global_position) if rv != null else "-", " reu_vis ", rv.visible if rv != null else false,
		" dist_lata ", lt.global_position.distance_to(cam.global_position) if lt != null else 0.0)

func _centro(no: String) -> Vector2:
	var c: Control = cena.get(no)
	return c.get_global_rect().get_center()

func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 90:
		cena.call("_alternar_marimba")
	if q == 105:
		_foto("a_na_mao")
		cena.call("_toque", 7, _centro("_botao_jogar_marimba"), true)
	if q == 112:
		_foto("b_girando")
	if q == 116:
		_foto("c_girando")
	if q == 125:
		cena.call("_toque", 7, _centro("_botao_jogar_marimba"), false)
	if q == 129:
		_foto("d_jogou")
	if q == 150:
		_foto("e_voando")
		cena.call("_toque", 8, _centro("_botao_jogar_marimba"), true)
	if q == 165:
		_foto("f_enrolando")
	if q == 170:
		_foto("g_enrolando")
		return true
	return false
