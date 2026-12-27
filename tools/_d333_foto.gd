extends SceneTree
## D-333: foto do brilho das pipas raras e da Hora da Lendária.
const Estilos := preload("res://game/views/estilos_pipa.gd")
var cena: Node
var q := 0
var saida := "/tmp/d333"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	var modo = cena.get("modo")
	print("FOTO ", n, " raras=", modo.raras.size(), " brilhos=", (cena.get("_brilho").call("quantos") if cena.get("_brilho") != null else -1))

func _idx(nome: String) -> int:
	for k in Estilos.ESTILOS.size():
		if String(Estilos.ESTILOS[k]["nome"]) == nome:
			return k
	return 0

func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q == 20:
		cena.call("_jogar")
	if q == 40:
		modo.you_style = _idx("Dragão Dourado")
		modo.players[0]["style"] = modo.you_style
		modo.you_on_hand = false
		for i in modo.players.size():
			modo.players[i]["espera"] = -1.0
			modo._lancar(i, 45.0, 50.0)
		var vs0: Dictionary = cena.get("_vistas")
		var eu = modo.you()
		if eu != null and vs0.has(eu):
			(vs0[eu] as Node).queue_free()
			vs0.erase(eu)
	if q == 60 and not OS.has_environment("SEM_RARAS"):
		modo._chefe_conta = 9999.0
		modo._hora_conta = 0.0
	if q == 70 and not OS.has_environment("SEM_RARAS"):
		var nomes := ["Caveira em Chamas", "Fênix de Fogo", "Leão de Ouro", "Serpente Neon"]
		var k := 0
		for i in range(1, modo.players.size()):
			var f: Flyer = modo.players[i]["flyer"]
			if f != null and not f.cut and k < nomes.size():
				modo.raras[f] = _idx(nomes[k])
				k += 1
				var vs: Dictionary = cena.get("_vistas")
				if vs.has(f):
					(vs[f] as Node).queue_free()
					vs.erase(f)
	if q == 150:
		_foto("a_hora")
	if q == 230:
		_foto("b_hora")
	if q == 300:
		_foto("c_hora")
		return true
	return false
