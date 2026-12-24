extends SceneTree
## Fotos do menu de pausa, dos ajustes da partida e dos Ajustes do lobby.
var cena: Node
var q := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/menus")
	cena = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(cena)
func _foto(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/menus/%s.jpg" % n, 0.85)
	print("FOTO ", n)
func _process(_d: float) -> bool:
	q += 1
	if q == 30:
		var aj: Node = cena.get("_lobby").get("_pag_ajustes") if cena.get("_lobby") != null else null
		print("lobby ajustes=", aj)
		if aj != null:
			aj.call("abrir", "jogo")
	if q == 40:
		_foto("a_lobby_ajustes")
		var aj: Node = cena.get("_lobby").get("_pag_ajustes")
		if aj != null:
			aj.call("abrir", "graficos")
	if q == 46:
		_foto("b_lobby_graficos")
		var aj: Node = cena.get("_lobby").get("_pag_ajustes")
		if aj != null:
			aj.call("fechar")
		cena.call("_jogar")
	if q == 120:
		cena.call("_pausar")
	if q == 126:
		_foto("c_pausa")
		var pa: Control = cena.get("_painel_ajustes")
		pa.visible = true
		pa.get_parent().move_child(pa, -1)
	if q == 132:
		_foto("d_ajustes_partida")
		return true
	return false
