extends "res://tests/test_case.gd"
## D-325: o tutorial avança quando você faz cada coisa e, no fim, fica salvo
## como visto; o relatório do "Enviar problema" leva a versão.

const Tutorial := preload("res://game/ui/tutorial.gd")


class Dono:
	extends Node
	var modo: FreeMode
	var definido := {}
	func _definir(k: String, v: Variant) -> void:
		definido[k] = v
	func _guardar_ativo() -> bool:
		return false


func test_passos_avancam_fazendo() -> void:
	var dono := Dono.new()
	dono.modo = FreeMode.new(0, 3, false)
	tree.root.add_child(dono)
	var t: Control = Tutorial.new(dono)
	dono.add_child(t)
	var eu: Flyer = dono.modo.you()
	assert_true(eu != null and not eu.cut, "a sua pipa no alto")
	t.call("passo", 1.0 / 60.0, true)
	assert_eq(int(t.get("indice")), 1, "pipa no alto: passa para DAR LINHA")
	t.call("passo", 1.0 / 60.0, true)
	for i in 10:
		eu.line.change_length(2.0)
	t.call("passo", 1.0 / 60.0, true)
	assert_eq(int(t.get("indice")), 2, "deu 20 m de linha: passa para PUXAR")
	eu.input.haul_speed = 1.0
	for i in 80:
		t.call("passo", 1.0 / 60.0, true)
	assert_eq(int(t.get("indice")), 3, "puxou: passa para TENTEIO")
	# os de explicar: ENTENDI; corte e aparada também avançam
	t.call("avancar")
	assert_eq(int(t.get("indice")), 4)
	t.call("evento", "corte")
	assert_eq(int(t.get("indice")), 5, "cortou no relô: passa para APARAR")
	t.call("evento", "aparada")
	assert_eq(int(t.get("indice")), 6)
	t.call("avancar")
	t.call("avancar")
	assert_true(bool(dono.definido.get("tutorial", false)), "no fim fica salvo como visto")
	dono.free()


func test_relatorio_do_problema() -> void:
	var Pag := load("res://game/ui/pagina_ajustes.gd")
	var p: Control = Pag.new(null)
	var r: String = p.call("relatorio")
	assert_true(r.contains("Versão: %s" % ProjectSettings.get_setting("application/config/version")), "leva a versão")
	assert_true(r.contains("Aparelho:"), "e o aparelho")
	p.free()
