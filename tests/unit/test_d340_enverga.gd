extends "res://tests/test_case.gd"
## D-340: a pipa enverga bem mais na puxada (asas e vareta do meio, só
## desenho, puxado pela força da linha) e volta ao normal sem força.
const Estilos := preload("res://game/views/estilos_pipa.gd")
const KiteView := preload("res://game/views/kite_view.gd")


func test_enverga_mais_e_na_altura_tambem() -> void:
	for i in [0, 3, 7]:
		var v: Node3D = KiteView.new()
		v.call("construir", FreeMode.kite_for(i), Estilos.ESTILOS[i])
		assert_true(float(v.get("_meia_alt")) > 0.05, "a vareta do meio também dobra (%s)" % Estilos.ESTILOS[i]["nome"])
		for k in 60:
			v.call("envergar", 1.0, 0.0, 1.0 / 30.0)
		var flex := float(v.get("flexibilidade"))
		assert_true(absf(float(v.call("enverga_atual")) - flex * KiteView.ENVERGA_MAX) < 0.02, "carga cheia: enverga tudo")
		assert_true(float(v.call("enverga_atual")) >= 0.3, "dá para ver: pelo menos ~17° na ponta")
		for k in 90:
			v.call("envergar", 0.0, 0.0, 1.0 / 30.0)
		assert_true(float(v.call("enverga_atual")) < 0.01, "sem força volta reta")
		v.free()
