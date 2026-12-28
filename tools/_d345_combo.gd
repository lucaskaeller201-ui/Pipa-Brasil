extends SceneTree
## D-345: fotos do combo de cortes nos níveis (fundo de céu), e a queda.
const Combo := preload("res://game/ui/combo_cortes.gd")
var q := 0
var c: Control
const PLANO := [[1, 30], [5, 30], [10, 30], [15, 30], [20, 30], [30, 30], [50, 30]]
var k := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d345")
	var fundo := ColorRect.new()
	fundo.color = Color(0.32, 0.55, 0.85)
	fundo.size = Vector2(1560, 720)
	root.add_child(fundo)
	c = Combo.new()
	c.position = Vector2(560, 20)
	c.size = Vector2(440, 300)
	root.add_child(c)
func _process(_d: float) -> bool:
	q += 1
	if q == 5:
		c.call("cortou", int(PLANO[0][0]))
	var marco := 5 + 30 * k
	if q == marco + 22:
		root.get_viewport().get_texture().get_image().get_region(Rect2i(560, 0, 440, 330)).save_png("/tmp/d345/n%02d.png" % int(PLANO[k][0]))
		k += 1
		if k >= PLANO.size():
			c.call("avoou")
			return false
		c.call("cortou", int(PLANO[k][0]))
	if k >= PLANO.size() and q == marco + 10:
		root.get_viewport().get_texture().get_image().get_region(Rect2i(560, 0, 440, 330)).save_png("/tmp/d345/caindo.png")
		print("FOTOS ok")
		return true
	return false
