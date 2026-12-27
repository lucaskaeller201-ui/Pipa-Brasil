extends SceneTree
## D-337: fotos do chat da zoeira e da feira de troca.
const Zoeira := preload("res://game/modes/zoeira.gd")
var cena: Node
var q := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/d337")
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/d337/%s.jpg" % n, 0.88)
	print("FOTO ", n)
func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q == 20:
		cena.call("_jogar")
	if q == 40:
		for i in modo.players.size():
			modo.players[i]["espera"] = -1.0
			modo._lancar(i, 45.0, 50.0)
	if q == 88:
		cena.call("_chat_mostrar", 2, Zoeira.CORTOU[0])
		cena.call("_chat_mostrar", 3, Zoeira.AVOOU[0])
		cena.call("_chat_mostrar", 0, Zoeira.CORTOU[3])
		cena.call("_chat_mostrar", 1, Zoeira.RESPONDE[1])
	if q == 90:
		_foto("d_chat")
		cena.call("_abrir_chat")
	if q == 110:
		return true
	if q == 1110:
		cena.call("_abrir_chat")
		var eco = cena.get("economia")
		var raras = Economia.pipas_da_raridade(Economia.Raridade.RARA)
		for k in 7:
			eco.pipas[int(raras[k])] = true
		cena.call("abrir_feira")
	if q == 130:
		_foto("f_feira")
		return true
	return false
