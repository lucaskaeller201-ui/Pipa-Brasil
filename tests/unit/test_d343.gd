extends "res://tests/test_case.gd"
## D-343: a atravessada da flechinha em arco; o calor não liga/desliga a
## sombra (refazia todo o desenho no iPhone).
const Estilos := preload("res://game/views/estilos_pipa.gd")
const KiteView := preload("res://game/views/kite_view.gd")


func _idx(nome: String) -> int:
	for i in Estilos.ESTILOS.size():
		if String(Estilos.ESTILOS[i]["nome"]) == nome:
			return i
	return -1


func test_flechinha_tem_arco_e_a_pipa_nao() -> void:
	var f := _idx("Flechinha")
	assert_true(KiteView.tem_arco(FreeMode.kite_for(f), Estilos.ESTILOS[f]), "flechinha: arco")
	var p := _idx("Pipa")
	assert_false(KiteView.tem_arco(FreeMode.kite_for(p), Estilos.ESTILOS[p]), "pipa: atravessadas retas")
	var c := KiteView.contorno(FreeMode.kite_for(f), Estilos.ESTILOS[f])
	var lado: Vector3 = c[1]
	var topo: Vector3 = c[0]
	assert_true(KiteView.ponto_do_arco(lado, topo, 0.0).distance_to(Vector3(-lado.x, lado.y, 0.0)) < 1e-4, "presa na ponta de um lado")
	assert_true(KiteView.ponto_do_arco(lado, topo, 1.0).distance_to(lado) < 1e-4, "e na do outro")
	var meio := KiteView.ponto_do_arco(lado, topo, 0.5)
	assert_true(meio.y > lado.y + 0.4 * (topo.y - lado.y) and meio.y < topo.y, "o meio sobe para perto da ponta de cima")
