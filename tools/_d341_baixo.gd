extends SceneTree
## D-337: a mão segurando a pipa em 1ª pessoa, parado e andando.
var cena: Node
var q := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d341")
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/d341/%s.jpg" % n, 0.88)
	var pc: Node3D = cena.get("_pipa_carregada")
	var m: Node3D = cena.get("_maos")
	var cam: Camera3D = cena.get("_camera")
	var at: Dictionary = m.get("_atual")
	var peg := cam.global_transform.affine_inverse() * (pc.global_transform * (pc.call("ponto_da_pegada") as Vector3))
	print("FOTO ", n, " carregada=", pc.visible, " fov=", cam.fov, " escala=", m.get("_escala"), " pegada(cam)=", peg, " mao_d=", (at["d"] as Transform3D).origin, " pipa(cam)=", cam.global_transform.affine_inverse() * pc.global_position, " maos.visible=", m.visible)
func _process(_d: float) -> bool:
	q += 1
	if q == 20:
		cena.call("_jogar")
	if q == 30:
		cena.set("_primeira_pessoa", true)
	if q == 70:
		_foto("a_reto")
		cena.set("_olhar_pitch", -45.0)
	if q == 90:
		_foto("b_baixo")
		cena.set("_olhar_pitch", -70.0)
	if q == 110:
		_foto("c_bem_baixo")
		return true
	return false
