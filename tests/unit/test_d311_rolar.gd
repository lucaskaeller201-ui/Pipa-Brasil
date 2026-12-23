extends "res://tests/test_case.gd"
## D-311: arrastar o dedo na lista rola (Mochila, Loja...), com embalo.


func test_arrastar_rola_a_lista() -> void:
	var sc := ScrollContainer.new()
	sc.size = Vector2(400, 300)
	sc.position = Vector2(0, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var vb := VBoxContainer.new()
	for i in 30:
		var b := Button.new()
		b.text = "item %d" % i
		b.custom_minimum_size = Vector2(380, 80)
		vb.add_child(b)
	sc.add_child(vb)
	tree.root.add_child(sc)
	var r: Node = RolarArrastando.ligar(sc)
	sc.scroll_vertical = 0
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = Vector2(200, 250)
	t.pressed = true
	r.call("_input", t)
	for k in 10:
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = Vector2(200, 250 - 20 * (k + 1))
		d.relative = Vector2(0, -20)
		r.call("_input", d)
	print("      [rolar] subiu o dedo 200 pontos: rolou %d" % sc.scroll_vertical)
	assert_true(sc.scroll_vertical > 150, "arrastando para cima, a lista desce")
	var antes := sc.scroll_vertical
	var s := InputEventScreenTouch.new()
	s.index = 0
	s.position = Vector2(200, 50)
	s.pressed = false
	r.call("_input", s)
	r.call("_process", 0.05)
	assert_true(sc.scroll_vertical >= antes, "solta com embalo")
	sc.queue_free()
