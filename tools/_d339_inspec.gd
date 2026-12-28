extends SceneTree
## D-339: fotos do INSPECIONAR (pipa reta, lado direito, lado esquerdo, carretilha).
var cena: Node
var q := 0
const TEMPOS := [1.0, 6.2, 7.0]
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d339")
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 30:
		cena.set("_primeira_pessoa", true)
	if q >= 70:
		var k := (q - 70) / 12
		if k >= TEMPOS.size():
			return true
		cena.set("_inspec_t", TEMPOS[k])
		if (q - 70) % 12 == 11:
			root.get_viewport().get_texture().get_image().save_jpg("/tmp/d339/insp_%d.jpg" % k, 0.88)
			print("FOTO ", k, " botao=", (cena.get("_botao_inspec") as Button).visible)
	return false
