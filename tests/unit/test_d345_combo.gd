extends "res://tests/test_case.gd"
## D-345: o combo de cortes (a pipinha no alto da tela): sobe de nível com os
## cortes seguidos e, quando você avoa, cai e zera.
const Combo := preload("res://game/ui/combo_cortes.gd")


func test_niveis() -> void:
	assert_eq(Combo.nivel_de(0), -1)
	assert_eq(Combo.titulo_de(1), "CORTOU")
	assert_eq(Combo.titulo_de(4), "CORTOU")
	assert_eq(Combo.titulo_de(5), "EMBALADO")
	assert_eq(Combo.titulo_de(10), "IMPARÁVEL")
	assert_eq(Combo.titulo_de(15), "REI DA LAJE")
	assert_eq(Combo.titulo_de(20), "PREDADOR DO CÉU")
	assert_eq(Combo.titulo_de(30), "LENDA DO CÉU")
	assert_eq(Combo.titulo_de(99), "MITO")


func test_corta_sobe_e_avoou_zera() -> void:
	var c: Control = Combo.new()
	c.size = Vector2(340, 250)
	tree.root.add_child(c)
	assert_false(c.visible, "sem corte, não aparece")
	c.call("cortou", 1)
	assert_true(c.visible)
	for i in 30:
		c.call("_process", 1.0 / 60.0)
	c.call("cortou", 5)
	assert_eq(int(c.get("nivel")), 1, "5 seguidos: Embalado")
	for i in 30:
		c.call("_process", 1.0 / 60.0)
	assert_true((c.get("_parts") as Array).size() <= Combo.MAX_PARTICULAS, "partículas com limite (celular)")
	c.call("avoou")
	assert_true(c.visible, "avoou: primeiro cai girando")
	for i in roundi((Combo.CAIR_S + 0.2) * 60.0):
		c.call("_process", 1.0 / 60.0)
	assert_false(c.visible, "depois some")
	assert_eq(int(c.get("n")), 0, "e o combo zera")
	c.free()
