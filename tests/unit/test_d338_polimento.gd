extends "res://tests/test_case.gd"
const Pessoa := preload("res://game/world/pessoa.gd")
const EstiloLiso := preload("res://game/ui/estilo_liso.gd")
## D-338: polimento (só desenho e telas; a física não muda): o boneco encolhe
## as pernas no ar, a opção escolhida nos Ajustes tem o ✓.


func _pe_y(p: Node) -> float:
	var esq: Skeleton3D = p.get("_esq")
	var ossos: Dictionary = p.get("_ossos")
	var a := esq.get_bone_global_pose(int(ossos["pe_d"])).origin.y
	var b := esq.get_bone_global_pose(int(ossos["pe_e"])).origin.y
	return (a + b) * 0.5


func test_no_ar_os_pes_sobem() -> void:
	var p = Pessoa.new()
	tree.root.add_child(p)
	p.call("construir_pessoa", 13, true, Color(0.8, 0.2, 0.2))
	p.set("sem_linha", true)
	for k in 30:
		p.call("_pernas")
	var chao := _pe_y(p)
	p.set("no_ar", true)
	for k in 400:
		p.call("_pernas")
	var ar := _pe_y(p)
	assert_true(ar > chao + 0.12, "no ar os pés sobem (%.2f -> %.2f)" % [chao, ar])
	p.set("no_ar", false)
	p.call("_pernas")
	assert_true(float(p.get("_pouso")) > 0.5, "ao pousar, os joelhos amortecem")
	p.free()


func test_escolha_marcada_com_check() -> void:
	var h := EstiloLiso.escolhas("x", [["a", "UM"], ["b", "DOIS"]], "b", func(_v: Variant) -> void: pass)
	var bs := h.get_children()
	assert_eq((bs[0] as Button).text, "UM")
	assert_true((bs[1] as Button).text.begins_with("✓"))
	EstiloLiso.marcar(h, "a")
	assert_true((bs[0] as Button).text.begins_with("✓"))
	assert_eq((bs[1] as Button).text, "DOIS")
	h.free()
