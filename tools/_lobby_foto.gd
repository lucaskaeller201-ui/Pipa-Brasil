extends SceneTree
## Foto do lobby (sessão do Claude).
var cena: Node
var q := 0
var saida := "/tmp/hud2/lobby.jpg"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="): saida = a.substr(8)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _process(_d: float) -> bool:
	q += 1
	if q == 40:
		root.get_viewport().get_texture().get_image().save_jpg(saida, 0.88)
		return true
	return false
