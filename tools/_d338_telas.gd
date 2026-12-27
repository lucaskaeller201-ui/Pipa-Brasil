extends SceneTree
## D-338: fotos do lobby e das configurações.
var cena: Node
var q := 0
var parte := ""
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d338")
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nome="):
			parte = a.substr(7)
func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/d338/%s%s.jpg" % [parte, n], 0.88)
	print("FOTO ", n)
func _process(_d: float) -> bool:
	q += 1
	var lb = cena.get("_lobby")
	if q == 40:
		_foto("lobby")
		lb.call("mostrar", "ajustes")
	if q == 50:
		_foto("aj_jogo")
		var pa = lb.find_children("*", "", true, false).filter(func(n): return n.has_method("trocar_parte"))
		if not pa.is_empty():
			pa[0].call("trocar_parte", "graficos")
	if q == 58:
		_foto("aj_graficos")
		var pa2 = lb.find_children("*", "", true, false).filter(func(n): return n.has_method("trocar_parte"))
		if not pa2.is_empty():
			pa2[0].call("trocar_parte", "som")
	if q == 66:
		_foto("aj_som")
		return true
	return false
