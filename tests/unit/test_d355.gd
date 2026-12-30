extends "res://tests/test_case.gd"
## D-355: a pipa volta reta na mão; a avoada pega pela linha mantém a cor e
## as jardas dela entram conforme enrola; o mini mapa abre grande.

const KiteView := preload("res://game/views/kite_view.gd")
const Estilos := preload("res://game/views/estilos_pipa.gd")


func test_pipa_na_mao_desenverga_e_desmurcha() -> void:
	var v: Node3D = KiteView.new()
	tree.root.add_child(v)
	v.call("construir", KiteDefinition.pipa_rio(), Estilos.ESTILOS[0])
	for i in 60:
		v.call("envergar", 1.0, 0.5, 1.0 / 60.0)
	var antes := float(v.call("enverga_atual"))
	assert_true(antes > 0.2, "puxando, enverga (%.2f)" % antes)
	for i in 30:
		v.call("relaxar", 1.0 / 60.0, 8.0)
	var depois := float(v.call("enverga_atual"))
	print("      envergada %.2f -> %.3f em 0,5 s na mão" % [antes, depois])
	assert_true(depois < antes * 0.05, "na mão volta a ficar reta")
	v.queue_free()


func test_avoada_na_mao_mantem_a_cor_e_soma_ao_enrolar() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	var modo: FreeMode = raiz.get("modo")
	var eco: Economia = Economia.new("user://teste_d355.json")
	eco.carretel_jd = 300.0
	raiz.set("economia", eco)
	var av := modo.world.add_flyer(KiteDefinition.pipa_rio(), Vector3(0, 20, -30), 60.0)
	modo.you_on_hand = false   # voando a avoada amarrada
	# a cor: pegou pela linha a linha 5, continua a 5
	modo.linha_na_mao = {"av": av, "max": 70.0, "tipo": 5}
	assert_eq(int(raiz.call("_tipo_da_avoada_na_mao", av)), 5, "a linha é a dela")
	modo.linha_na_mao = {}
	modo.no_da_linha = {"av": av, "m": 60.0, "tipo": 5, "inteira": 70.0}
	assert_eq(int(raiz.call("_tipo_da_avoada_na_mao", av)), 5, "depois do nó também")
	# as jardas: o pedaço solto entra no nó; o resto conforme enrola
	var antes := eco.carretel_jd
	raiz.call("_comecar_credito_avoada")
	var no_no := eco.carretel_jd - antes
	print("      no nó: +%.0f jd (o pedaço solto de 10 m)" % no_no)
	assert_true(no_no >= 9.0 and no_no <= 12.0, "no nó entra só o pedaço solto")
	# enrola 30 m
	var rest: PackedFloat64Array = av.line.rest
	var fator := 30.0 / av.line.rest_total()
	for i in rest.size():
		rest[i] *= fator
	av.line.rest = rest
	raiz.call("_creditar_avoada")
	var enrolou := eco.carretel_jd - antes - no_no
	print("      enrolou 30 m: +%.0f jd" % enrolou)
	assert_true(enrolou >= 25.0 and enrolou <= 34.0, "enrolando, as jardas sobem")
	assert_true(float(raiz.call("_avoada_pendente_m", av)) > 25.0, "o que está no ar ainda não é seu")
	# cortaram: o resto foi embora (não soma mais)
	av.cut = true
	var antes_corte := eco.carretel_jd
	raiz.call("_creditar_avoada")
	assert_near(eco.carretel_jd, antes_corte, 0.001, "cortaram: o que não tinha enrolado não entra")
	DirAccess.remove_absolute("user://teste_d355.json")
	tree.root.remove_child(raiz)
	raiz.queue_free()


func test_mini_mapa_abre_grande() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	raiz.call("_jogar")
	for i in 5:
		raiz.call("_process", 1.0 / 30.0)
	if not bool(raiz.call("_pode_andar")) or raiz.get("_andador") == null:
		print("      (não dá para andar agora)")
		tree.root.remove_child(raiz)
		raiz.queue_free()
		return
	var centro: Vector2 = preload("res://game/match/livre.gd").MAPA_CENTRO
	assert_true(bool(raiz.call("toque_no_mapa", centro)), "tocou no mini mapa")
	assert_true(bool(raiz.get("mapa_grande")), "abriu grande")
	assert_true(bool(raiz.call("toque_no_mapa", Vector2(5, 5))), "tocar em qualquer lugar fecha")
	assert_true(not bool(raiz.get("mapa_grande")))
	assert_true(not bool(raiz.call("toque_no_mapa", Vector2(900, 500))), "longe do mapa: não é com ele")
	tree.root.remove_child(raiz)
	raiz.queue_free()
