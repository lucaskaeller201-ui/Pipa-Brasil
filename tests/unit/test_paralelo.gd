extends "res://tests/test_case.gd"
## D-142: a física de cada pipa em núcleos separados dá exatamente o mesmo
## resultado que num núcleo só (só termina mais cedo).

const DT := 1.0 / 60.0


func _rodar(paralelo: bool) -> FreeMode:
	var modo := FreeMode.new(8, 11, true)
	modo.world.substeps = 3
	modo.world.leve = true
	modo.world.paralelo = paralelo
	for k in 900:
		modo.update(DT)
	return modo


func test_paralelo_igual_ao_serial() -> void:
	var a := _rodar(false)
	var b := _rodar(true)
	assert_eq(a.world.flyers.size(), b.world.flyers.size(), "mesmas pipas")
	var dif := 0.0
	for i in mini(a.world.flyers.size(), b.world.flyers.size()):
		var fa: Flyer = a.world.flyers[i]
		var fb: Flyer = b.world.flyers[i]
		dif = maxf(dif, fa.kite.position.distance_to(fb.kite.position))
		if fa.line != null and fb.line != null and fa.line.pos.size() == fb.line.pos.size():
			for j in fa.line.pos.size():
				dif = maxf(dif, fa.line.pos[j].distance_to(fb.line.pos[j]))
	print("      [paralelo] %d pipas, maior diferença %.9f m" % [a.world.flyers.size(), dif])
	assert_eq(dif, 0.0, "resultado idêntico")
