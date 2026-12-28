extends SceneTree
## D-345: o combo na tela da partida.
var cena: Node
var q := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d345")
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 60:
		(cena.get("_combo") as Control).call("cortou", 12)
	if q == 61:
		(cena.get("_combo") as Control).call("cortou", 15)
	if q == 120:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/d345/partida.jpg", 0.85)
		print("FOTO ok")
		return true
	return false
