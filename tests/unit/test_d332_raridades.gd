extends "res://tests/test_case.gd"
const Estilos := preload("res://game/views/estilos_pipa.gd")
## D-332: raridade das pipas (Comum, Rara, Épica, Lendária, Ultimate, Ultra
## Lendária): preço, loja e a pipa rara da partida.


func test_toda_raridade_tem_pipas_e_nomes_certos() -> void:
	var conta := [0, 0, 0, 0, 0, 0]
	for i in Estilos.ESTILOS.size():
		conta[Economia.raridade(i)] += 1
	print("      [raridades] ", conta)
	for r in 6:
		assert_true(int(conta[r]) > 0, "tem pipa %s" % Economia.RARIDADES[r])
	# os nomes das listas existem (renomear um estilo quebraria a lista)
	var nomes := {}
	for e in Estilos.ESTILOS:
		nomes[String(e["nome"])] = true
	for lista in [Economia.LENDARIAS, Economia.ULTIMATES, Economia.ULTRA_LENDARIAS]:
		for n in lista:
			assert_true(nomes.has(n), "estilo '%s' existe" % n)
	assert_true(nomes.has(Economia.PRIMEIRA_DESENHADA) and nomes.has(Economia.ULTIMA_DESENHADA))
	assert_eq(Economia.raridade(Economia.pipa_exclusiva()), Economia.Raridade.ULTRA_LENDARIA, "a Taça do campeão é Ultra Lendária")


func test_ultra_lendaria_nao_se_compra() -> void:
	var e := Economia.new()
	e.kcoins = 999999
	for i in Economia.pipas_da_raridade(Economia.Raridade.ULTRA_LENDARIA):
		assert_false(Economia.na_loja(i))
		assert_true(e.comprar("pipa", i) != "", "a %s não se compra" % Estilos.ESTILOS[i]["nome"])
		assert_false(e.tem_pipa(i))
	var ult: int = Economia.pipas_da_raridade(Economia.Raridade.ULTIMATE)[0]
	assert_eq(e.comprar("pipa", ult), "", "a Ultimate se compra")
	assert_eq(e.kcoins, 999999 - 2000)


func test_pipa_rara_da_partida_sorteia_a_raridade() -> void:
	var m := FreeMode.new(2, 3, true)
	m.eventos_ligados = true
	var conta := {3: 0, 4: 0, 5: 0}
	for k in 2000:
		var est := m._estilo_raro()
		var r := Economia.raridade(est)
		assert_true(r >= Economia.Raridade.LENDARIA)
		conta[r] = int(conta[r]) + 1
	print("      [sorteio da pipa rara] lendária %d, ultimate %d, ultra %d (de 2000)" % [conta[3], conta[4], conta[5]])
	assert_true(conta[3] > 1250 and conta[3] < 1550, "~70% lendária")
	assert_true(conta[4] > 380 and conta[4] < 620, "~25% ultimate")
	assert_true(conta[5] > 50 and conta[5] < 160, "~5% ultra lendária")
