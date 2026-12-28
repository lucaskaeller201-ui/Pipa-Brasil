extends "res://tests/test_case.gd"
## D-342: as pipas raras (Lendária, Ultimate, Ultra Lendária) têm skin
## animada; as comuns não. Só aparência.
const Estilos := preload("res://game/views/estilos_pipa.gd")
const Skins := preload("res://game/views/skins_animadas.gd")
const KiteView := preload("res://game/views/kite_view.gd")


func test_raras_animadas_comuns_nao() -> void:
	var com := 0
	for i in Estilos.ESTILOS.size():
		var e: Dictionary = Estilos.ESTILOS[i]
		var r := Economia.raridade(i)
		var ef := Skins.efeitos_de(e)
		if r >= Economia.Raridade.LENDARIA:
			assert_true(ef != 0, "%s (rara) tem animação" % e["nome"])
			com += 1
		else:
			assert_eq(ef, 0, "%s não é rara: sem animação" % e["nome"])
	assert_true(com >= 15, "todas as raras (%d)" % com)


func test_material_recebe_a_animacao() -> void:
	for i in Estilos.ESTILOS.size():
		if String(Estilos.ESTILOS[i]["nome"]) != "Dragão Dourado":
			continue
		var v: Node3D = KiteView.new()
		v.call("construir", FreeMode.kite_for(i), Estilos.ESTILOS[i])
		var m: ShaderMaterial = v.get("_mat_vela")
		assert_eq(int(m.get_shader_parameter("efeitos")), Skins.FOGO | Skins.ONDA | Skins.RAIO)
		v.free()
