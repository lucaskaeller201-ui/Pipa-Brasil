extends SceneTree
## D-334: fotos da oficina (Monte sua pipa), da Liga da Semana e da garoa
## com as turmas.
const PaginaMetas := preload("res://game/ui/pagina_metas.gd")
var cena: Node
var q := 0
var pg: Control
var saida := "/tmp/d334"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(saida)
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, n], 0.85)
	print("FOTO ", n)

func _process(_d: float) -> bool:
	q += 1
	var modo = cena.get("modo") if q > 5 else null
	if q == 30:
		cena.call("abrir_oficina")
		var of: Control = cena.get("_oficina")
		of.set("parte", 0)
		var at: Dictionary = of.get("atual")
		at["padrao"] = "raios"
		at["nome"] = "Raio do KL"
		of.call("_montar")
	if q == 45:
		_foto("a_oficina")
		(cena.get("_oficina") as Control).visible = false
		var cl := CanvasLayer.new()
		cl.layer = 50
		root.add_child(cl)
		var fundo := ColorRect.new()
		fundo.color = Color(0.05, 0.055, 0.08)
		fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
		cl.add_child(fundo)
		pg = PaginaMetas.new(cena, "missoes")
		pg.offset_left = 20
		pg.offset_top = 20
		pg.offset_right = -20
		pg.offset_bottom = -20
		cl.add_child(pg)
	if q == 50:
		pg.set("parte", "liga")
		pg.call("atualizar")
	if q == 65:
		_foto("b_liga")
		pg.get_parent().queue_free()
		cena.call("_jogar")
	if q == 90:
		for i in modo.players.size():
			modo.players[i]["espera"] = -1.0
			modo._lancar(i, 45.0, 50.0)
		modo.clima = "garoa"
		modo._clima_t = 200.0
		modo.screen_events.append({"type": "clima", "clima": "garoa"})
	if q == 200:
		_foto("c_garoa")
		return true
	return false
