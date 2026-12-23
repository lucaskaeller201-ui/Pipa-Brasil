extends "res://tests/test_case.gd"
## D-317: com a rabiola fatiada, a pipa continua firme (o pedaço que ficou
## segura como a inteira); sem isso ela dava coice e zigue-zague.

const DT := 1.0 / 60.0


## O quanto o bico balança (desvio do ângulo do bico, em graus).
func _giro(m: FreeMode, s: float) -> float:
	var f := m.you()
	var soma := 0.0
	var soma2 := 0.0
	var n := 0
	for i in roundi(s / DT):
		m.update(DT)
		var b := f.nose_angle_deg()
		soma += b
		soma2 += b * b
		n += 1
	var med := soma / n
	return sqrt(maxf(soma2 / n - med * med, 0.0))


func _voo(compensa: bool) -> Array:
	var m := FreeMode.new(0, 5, false)
	m.vento_do_jogo()
	m.world.substeps = 3
	m.world.leve = true
	m.put_you_on_hand()
	m.launch_you(0, 0)
	var f := m.you()
	for i in roundi(20.0 / DT):
		f.input.haul_speed = -3.0 if i * DT < 12.0 else 0.0
		m.update(DT)
	var antes := _giro(m, 8.0)
	var rab := f.tail
	var antes_m := rab.rest_total()
	var pedaco := rab.split(roundi(rab.size() * 0.2))
	m.world.combat._separar(rab, pedaco)
	if compensa:
		KiteCombatSystem.rabiola_fatiada(f, antes_m)
	var depois := _giro(m, 12.0)
	return [antes, depois, rab.rest_total(), m.world.is_finite_state()]


func test_pipa_firme_com_a_rabiola_fatiada() -> void:
	var sem := _voo(false)
	var com := _voo(true)
	print("      [rabiola fatiada até %.1f m] bico balançando ±%.1f° → sem ajuda ±%.1f°, com ±%.1f°" % [com[2], com[0], sem[1], com[1]])
	assert_true(com[3])
	assert_true(float(com[1]) < float(sem[1]), "mais firme que sem a ajuda")
	assert_true(float(com[1]) < float(com[0]) * 2.0 + 10.0, "quase como antes do corte")
