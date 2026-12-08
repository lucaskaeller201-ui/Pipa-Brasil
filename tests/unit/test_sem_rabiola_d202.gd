extends "res://tests/test_case.gd"
## D-202: a pipa "sem rabiola" não capota (o "furacão"): o estabilizador
## invisível agora é simulado (gravidade, vento, velocidade), não um pedaço
## parado preso nela.
const Estilos := preload("res://game/views/estilos_pipa.gd")


func _capotadas(k: int, semente: int) -> int:
	var w := SimWorld.new()
	w.wind = WindField.new(5.0, 0.15, semente)
	w.substeps = 3
	w.leve = true
	var f := w.add_flyer(FreeMode.kite_for(k), Vector3.ZERO, 35.0, 50.0, 0.0, true, 3.0)
	for i in 240:
		w.step(1.0 / 60.0)
	var vira := 0
	var ant := 0.0
	for i in 240:
		f.input.haul_speed = -3.0 if i < 180 else 0.0   # mandando linha (girando)
		w.step(1.0 / 60.0)
		var nn := f.kite.rotation * Vector3.BACK
		var s := signf(nn.dot((f.kite.position - f.hand_position).normalized()))
		if ant != 0.0 and s != ant:
			vira += 1
		ant = s
	return vira


func test_sem_rabiola_nao_capota() -> void:
	var k := -1
	for j in Estilos.ESTILOS.size():
		if float(Estilos.ESTILOS[j].get("rabiola", 5)) <= 0.0:
			k = j
			break
	assert_true(k >= 0, "achou uma sem rabiola")
	var tot := 0
	for s in [1, 2, 3]:
		tot += _capotadas(k, s)
	print("      [sem rabiola D-202] capotou %d vezes em 3 rodadas (antes 6–8 por rodada)" % tot)
	assert_eq(tot, 0, "não capota mandando linha")
