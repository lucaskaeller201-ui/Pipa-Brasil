extends SceneTree
## D-338: o boneco andando e pulando (3ª pessoa).
var cena: Node
var q := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d338")
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/d338/%s.jpg" % n, 0.88)
	var a = cena.get("_andador")
	print("FOTO ", n, " no_chao=", a.no_chao if a != null else "-")
func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 30:
		cena.set("_primeira_pessoa", false)
	if q == 60:
		cena.set("_andar_arg", Vector2(0.0, -0.5))
	if q == 80:
		_foto("a_andando")
		cena.call("_pular")
	if q >= 81 and q <= 92:
		_foto("p%02d" % (q - 80))
	if q == 93:
		return true
	return false
