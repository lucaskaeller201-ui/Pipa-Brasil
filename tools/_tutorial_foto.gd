extends SceneTree
## D-325: fotos do tutorial da primeira vez.
var cena: Node
var q := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/tut")
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/tut/%s.jpg" % n, 0.85)
	var t: Node = cena.get("_tutorial")
	print("FOTO ", n, " passo=", t.get("indice") if t != null and is_instance_valid(t) else "-")
func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_definir", "tutorial", false)
		cena.call("_jogar")
	if q == 60:
		_foto("a_passo1")
		cena.call("_colocar_no_alto")
	if q == 400:
		_foto("b_depois")
		var t: Node = cena.get("_tutorial")
		t.call("avancar")
		t.call("avancar")
		t.call("avancar")
	if q == 410:
		_foto("c_relo")
		return true
	return false
