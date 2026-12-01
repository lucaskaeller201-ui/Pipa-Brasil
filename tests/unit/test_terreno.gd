extends "res://tests/test_case.gd"
## D-152: chão em declive (o morro). Sem terreno o chão é y = 0 como sempre;
## com terreno a linha, a rabiola e a pipa param na altura da encosta.

const DT := 1.0 / 120.0


static func _rampa(x: float, z: float) -> float:
	return 0.2 * (z + 50.0)   # sobe 20% para +z (0 m em z = −50)


func test_grade_de_alturas() -> void:
	var t := Terreno.de_funcao(_rampa, Vector2(-60.0, -60.0), Vector2(60.0, 60.0), 4.0)
	for q in [Vector2(0.0, 0.0), Vector2(13.3, -21.7), Vector2(-40.0, 37.0)]:
		assert_near(t.altura(q.x, q.y), _rampa(q.x, q.y), 0.01, "altura em %s" % q)
	assert_near(t.altura(0.0, 500.0), _rampa(0.0, 60.0), 0.01, "fora da grade: a beira")
	var n := t.normal(0.0, 0.0)
	assert_true(n.y > 0.9 and n.z < -0.1, "normal aponta para cima e para o lado de baixo")


## Linha solta caindo na encosta: fica em cima do chão (nem atravessa nem
## flutua) em cada lugar.
func test_linha_cai_e_deita_na_encosta() -> void:
	var w := SimWorld.new()
	w.wind = WindField.new(0.0, 0.0, 1)
	w.terreno = Terreno.de_funcao(_rampa, Vector2(-60.0, -60.0), Vector2(60.0, 60.0), 4.0)
	var c := w.add_fixed_line(Vector3(-5.0, 16.0, -10.0), Vector3(5.0, 18.0, 10.0), 40)
	c.scale_rest(2.0)
	for k in roundi(10.0 / DT):
		w.step(DT)
	var pior := 0.0
	for p in c.pos:
		pior = minf(pior, p.y - _rampa(p.x, p.z))
	var deitados := 0
	for p in c.pos:
		if p.y - _rampa(p.x, p.z) < 0.05:
			deitados += 1
	print("      [terreno] mais fundo %.3f m; %d de %d pontos deitados na encosta" % [pior, deitados, c.pos.size()])
	assert_true(pior > -0.02, "não atravessa o chão")
	assert_true(deitados > c.pos.size() / 3, "deita no chão inclinado (não para em y = 0)")


## Pipa avoada caindo na encosta: para em cima do chão e conta como no chão.
func test_pipa_avoada_para_na_encosta() -> void:
	var w := SimWorld.create_flight(WindField.new(5.0, 0.0, 2), KiteDefinition.pipa_rio(), 25.0, 45.0, 0.0, 4, true, 3.0)
	w.terreno = Terreno.de_funcao(_rampa, Vector2(-200.0, -200.0), Vector2(200.0, 200.0), 4.0)
	for k in roundi(3.0 / DT):
		w.step(DT)
	var f: Flyer = w.flyers[0]
	f.cut_line(f.line.size() / 2)
	var t := 0.0
	while t < 40.0 and not f.kite_on_ground:
		w.step(DT)
		t += DT
	for k in roundi(2.0 / DT):
		w.step(DT)
	var p := f.kite.position
	print("      [terreno] avoada no chão em %.1f s, %.2f m acima da encosta" % [t, p.y - _rampa(p.x, p.z)])
	assert_true(f.kite_on_ground, "caiu e está no chão da encosta")
	assert_true(p.y - _rampa(p.x, p.z) > -0.1 and p.y - _rampa(p.x, p.z) < 1.5, "em cima da encosta")
	assert_true(w.is_finite_state(), "estável")
