extends SceneTree
## D-336: fotos dos cartões da loja com a moldura de cada raridade.
var cena: Node
var q := 0
var sc: ScrollContainer
func _initialize() -> void:
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/d336/%s.jpg" % n, 0.88)
	print("FOTO ", n)
func _process(_d: float) -> bool:
	q += 1
	if q == 30:
		DirAccess.make_dir_recursive_absolute("/tmp/d336")
		cena.call("_abrir_loja")
	if q == 40:
		var v = cena.get("_vitrine_loja")
		var l := (v as Node).find_children("*", "ScrollContainer", true, false)
		sc = l[0]
	if q == 50:
		_foto("a_topo")
		_ir(3)
	if q == 62:
		_foto("b_lendaria")
		_ir(4)
	if q == 74:
		_foto("c_ultimate")
		_ir(5)
	if q == 86:
		_foto("d_ultra")
		return true
	return false

func _ir(r: int) -> void:
	for c in sc.find_children("Item*", "PanelContainer", true, false):
		if int(c.get_meta("r", -1)) == r and (c as Control).is_visible_in_tree():
			sc.scroll_vertical = int((c as Control).global_position.y - sc.global_position.y + sc.scroll_vertical - 20)
			return
