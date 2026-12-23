extends SceneTree
## D-320: a marimba na tela (botão, barra de força, linha voando).
var cena: Node
var q := 0
var saida := "/tmp/marimba"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	print("FOTO ", n, " pode_andar=", cena.call("_pode_andar"), " com=", cena.get("_com_marimba"), " marimba=", cena.get("modo").get("marimba"))

func _centro(no: String) -> Vector2:
	var c: Control = cena.get(no)
	return c.get_global_rect().get_center()

func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 90:
		_foto("a_andando")
		cena.call("_alternar_marimba")
	if q == 100:
		_foto("b_com_lata")
		cena.call("_toque", 7, _centro("_botao_jogar_marimba"), true)
	if q == 118:
		_foto("c_barra")
	if q == 125:
		cena.call("_toque", 7, _centro("_botao_jogar_marimba"), false)
	if q == 150:
		_foto("d_voando")
	if q == 175:
		_foto("e_caiu")
		pass
	if q == 200:
		_foto("f_3p")
		cena.call("_toque", 8, _centro("_botao_jogar_marimba"), true)
	if q == 260:
		_foto("g_puxando")
		return true
	return false
