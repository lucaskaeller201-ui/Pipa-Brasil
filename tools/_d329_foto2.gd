extends SceneTree
## D-329: foto do Dono do Bairro e de uma pipa rara no céu.
var cena: Node
var q := 0
var saida := "/tmp/d329"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	var modo = cena.get("modo")
	print("FOTO ", n, " chefe=", modo.chefe, " raras=", modo.raras.size(), " letreiros=", (cena.get("_letreiros") as Dictionary).size())

func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q == 20:
		cena.call("_jogar")
	if q == 40:
		for i in modo.players.size():
			modo.players[i]["espera"] = -1.0
			modo._lancar(i, 45.0, 50.0)
	if q == 60:
		modo._chefe_conta = 0.0
		for i in range(1, modo.players.size()):
			var f: Flyer = modo.players[i]["flyer"]
			if f != null and not f.cut:
				modo.raras[f] = 125
				var vs: Dictionary = cena.get("_vistas")
				if vs.has(f):
					(vs[f] as Node).queue_free()
					vs.erase(f)
				break
	if q == 160:
		_foto("d_dono_rara")
	if q == 200:
		_foto("e_dono_rara")
		return true
	return false
