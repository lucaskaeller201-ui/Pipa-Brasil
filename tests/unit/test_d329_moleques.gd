extends "res://tests/test_case.gd"
## D-329: no Bairro (e no Morro) moleques da rua correm atrás das avoadas que
## caem na rua e pegam com a mão; andam com o Andador (sem pular de lugar) e
## não chegam perto da sua casa.

const Bairro := preload("res://game/world/bairro.gd")
const DT := 1.0 / 60.0


func _avoada_caindo(m: FreeMode, onde: Vector3) -> Flyer:
	var av := m.world.add_flyer(KiteDefinition.pipa_rio(), onde, 6.0)
	av.cut_line(av.line.size() - 3)
	av.tag = -1
	return av


func test_moleques_correm_e_pegam_na_rua() -> void:
	for mapa in ["morro", "bairro"]:   # o Bairro por último (estado estático igual ao dos outros testes)
		var raiz := Node3D.new()
		Bairro.criar(raiz, 6, 7, mapa)
		var m := FreeMode.new(3, 5, true)
		m.bots_no_chao = true
		for i in 30:
			m.update(DT)
		assert_eq(m.moleques.size(), FreeMode.MOLEQUES, "%s: os moleques estão na rua" % mapa)
		var casa := Bairro.base_pipeiro(0)
		var pegou := 0
		var maior_pulo := 0.0
		var perto_casa := INF
		for rodada in 3:
			# uma avoada caindo na rua, perto de um moleque
			var an: Andador = m.moleques[rodada % m.moleques.size()]["an"]
			var alvo := an.pos + Vector3(6.0 - 4.0 * rodada, 0.0, -5.0)
			alvo.y = Bairro.chao_y(alvo.x, alvo.z) + 0.3
			var av := _avoada_caindo(m, alvo + Vector3(0.0, 4.0, 0.0))
			var antes: Array = []
			for mo in m.moleques:
				antes.append((mo["an"] as Andador).pos)
			for passo in roundi(25.0 / DT):
				m.update(DT)
				for k in m.moleques.size():
					var p: Vector3 = (m.moleques[k]["an"] as Andador).pos
					maior_pulo = maxf(maior_pulo, Vector2(p.x - (antes[k] as Vector3).x, p.z - (antes[k] as Vector3).z).length())
					antes[k] = p
					perto_casa = minf(perto_casa, Vector2(p.x - casa.x, p.z - casa.z).length())
				if not m.world.flyers.has(av):
					pegou += 1
					break
		var dos_moleques := 0
		for mo in m.moleques:
			dos_moleques += int(mo["pegou"])
		raiz.free()
		assert_true(dos_moleques >= 2, "%s: os moleques pegaram (%d)" % [mapa, dos_moleques])
		print("      [%s] moleques pegaram %d de 3 avoadas na rua (%d sumiram); maior passo %.2f m; mais perto da sua casa %.1f m" % [mapa, dos_moleques, pegou, maior_pulo, perto_casa])
		assert_true(maior_pulo < 0.3, "%s: andam, não pulam de lugar" % mapa)
		assert_true(perto_casa > FreeMode.PASSEIO_RAIO_CASA - 2.0, "%s: não entram na sua casa" % mapa)
	Bairro.solidos = null


func test_sem_moleques_na_praia_e_nos_testes() -> void:
	var m := FreeMode.new(3, 5, true)
	for i in 30:
		m.update(DT)
	assert_true(m.moleques.is_empty(), "sem o mapa (testes da física) não há moleques")
