extends SceneTree
## Fotos rápidas da tela da partida (sessão do Claude).
var cena: Node
var q := 0
var saida := "/tmp/hud"
var tag := "antes"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)
		if a.begins_with("--tag="): tag = a.substr(6)
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [saida, tag, n], 0.85)
	print("FOTO ", n)

func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 80:
		_foto("mao")
		cena.call("_colocar_no_alto")
	if q == 260:
		_foto("alto")
		cena.call("_definir", "camera", false)
	if q == 300:
		_foto("alto_3p")
		return true
	return false
