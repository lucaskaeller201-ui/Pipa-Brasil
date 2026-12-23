extends "res://tests/test_case.gd"
## D-316: a pipa equipada aparece na mão (com a carretilha), também olhando
## para baixo (D-306). Na 0.124 ela ficava invisível.


func test_pipa_equipada_aparece_na_mao() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	assert_true(modo.you_on_hand)
	raiz.set("_primeira_pessoa", true)
	for pitch in [0.0, -40.0]:
		raiz.set("_olhar_pitch", pitch)
		for k in 5:
			raiz.call("_process", 1.0 / 30.0)
		var maos: Node3D = raiz.get("_maos")
		var pc: Node3D = raiz.get("_pipa_carregada")
		print("      [pipa na mão] olhando %.0f°: mãos %s, pipa %s" % [pitch, maos != null and maos.visible, pc != null and pc.visible])
		assert_true(maos != null and maos.visible, "as mãos aparecem")
		assert_true(pc != null and pc.visible, "a pipa equipada está na mão")
	raiz.queue_free()
