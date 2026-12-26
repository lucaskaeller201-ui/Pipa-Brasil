extends SceneTree
## D-333: foto do álbum de pipas e das carretilhas na loja.
const PaginaMetas := preload("res://game/ui/pagina_metas.gd")
var cena: Node
var q := 0
var pg: Control

func _initialize() -> void:
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)

func _process(_d: float) -> bool:
	q += 1
	if q == 30:
		var fundo := ColorRect.new()
		fundo.color = Color(0.05, 0.055, 0.08)
		fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
		var cl := CanvasLayer.new()
		cl.layer = 50
		root.add_child(cl)
		cl.add_child(fundo)
		pg = PaginaMetas.new(cena, "conquistas")
		pg.parte = "album"
		pg.offset_left = 20
		pg.offset_top = 20
		pg.offset_right = -20
		pg.offset_bottom = -20
		cl.add_child(pg)
	if q == 50:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/d333/album.jpg", 0.85)
		pg.get_parent().queue_free()
		cena.call("_abrir_loja")
		cena.get("_vitrine_loja").call("trocar_aba", "carretilha")
	if q == 70:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/d333/loja_carretilhas.jpg", 0.85)
		cena.get("_vitrine_loja").call("trocar_aba", "rabiola")
	if q == 85:
		var v = cena.get("_vitrine_loja")
		var sc := (v as Node).find_children("*", "ScrollContainer", true, false)
		if not sc.is_empty():
			(sc[0] as ScrollContainer).scroll_vertical = 100000
	if q == 95:
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/d333/loja_rabiolas.jpg", 0.85)
		return true
	return false
