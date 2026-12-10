extends SceneTree
## D-227: quantos triângulos e desenhos cada parte da cena custa (a cena
## parada, escondendo uma parte por vez). Uso:
##   xvfb-run godot --path . --rendering-method gl_compatibility \
##     --script res://tools/medir_triangulos.gd -- --celular --mapa=praia
var raiz: Node
var q := 0
var filhos: Array = []
var k := -1
var res := []
var base_t := 0
var base_d := 0
func _initialize() -> void:
	raiz = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(raiz)
func _info() -> Vector2i:
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func _process(_d: float) -> bool:
	q += 1
	if q == 3:
		raiz.call("_jogar")
	if q == 120:
		get_root_pause()
		var b := raiz.find_child("Bairro", true, false)
		for c in b.get_children():
			if c is Node3D and c.visible:
				filhos.append(c)
		for nome in ["Natureza", "Trafego", "Maos", "Carretilha3D"]:
			var n := raiz.find_child(nome, true, false)
			if n: filhos.append(n)
	if q >= 120 and (q - 120) % 2 == 0:
		var i := _info()
		if k == -1:
			base_t = i.x; base_d = i.y
			print("TOTAL triangulos=%d desenhos=%d" % [i.x, i.y])
		else:
			res.append([base_t - i.x, base_d - i.y, filhos[k].name])
			filhos[k].visible = true
		k += 1
		if k >= filhos.size():
			res.sort_custom(func(a, b): return a[0] > b[0])
			for r in res.slice(0, 22):
				print("TRI %8d  des %4d  %s" % r)
			return true
		filhos[k].visible = false
	return false
func get_root_pause() -> void:
	raiz.get_tree().paused = true
