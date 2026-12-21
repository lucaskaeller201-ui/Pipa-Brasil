extends "res://tests/test_case.gd"
## D-226: bambu para pegar avoada alta; boné, cordão e pele no lobby;
## morros da Praia de pedra e mata; pipas de enfeite ao fundo.

const DT := 1.0 / 60.0
const Pessoa := preload("res://game/world/pessoa.gd")


func _cena() -> Node:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	return raiz


func test_bambu_pega_a_rabiola_alta_e_traz_para_a_mao() -> void:
	var raiz := _cena()
	raiz.call("_jogar")
	var modo = raiz.get("modo")
	for i in 900:
		modo.update(DT)
	assert_true(bool(raiz.call("_pode_andar")), "andando com a pipa na mão")
	var bb: Button = raiz.get("_botao_bambu")
	assert_not_null(bb, "botão BAMBU")
	raiz.call("_alternar_bambu")
	raiz.set("_olhar_pitch", 70.0)
	var base: Vector3 = modo.players[0]["base"]
	var ponta: Vector3 = raiz.call("ponta_do_bambu")
	assert_true(ponta.y - base.y > 4.5, "a ponta vai a %.1f m do chão da laje" % (ponta.y - base.y))
	# uma avoada com a rabiola passando lá em cima, na ponta do bambu
	var av: Flyer = null
	for k in range(1, modo.players.size()):
		var f: Flyer = modo.players[k]["flyer"]
		if f != null and not f.cut and f.line != null and f.tail != null:
			av = f
			break
	assert_not_null(av, "um bot com a pipa no alto")
	av.line.last_contact = null
	av.line.add_wear(av.line.size() / 2, 0.5, av.line.strength * 3.0)
	for i in 10:
		modo.update(DT)
	# D-257: o estado dos bots depois de 15 s varia (física da pipa puxada
	# mudou e o CI não roda igual à máquina local): se a linha ainda não
	# arrebentou, gasta de novo até virar avoada
	for i in 120:
		if av.cut:
			break
		if av.line != null and i % 10 == 0:
			av.line.add_wear(av.line.size() / 2, 0.5, av.line.strength * 3.0)
		modo.update(DT)
	assert_true(av.cut, "a pipa do bot virou avoada")
	av.tag = -1
	var n := av.tail.size() - 1
	for i in 4:
		# D-227: encostando no meio da vara (não só na ponta) já pega
		ponta = raiz.call("ponta_do_bambu")
		var meio: Vector3 = (raiz.call("_mao_do_bambu") as Vector3).lerp(ponta, 0.7) + Vector3(0.3, 0.0, 0.0)
		av.tail.pos[n] = meio
		av.tail.prev[n] = meio
		raiz.call("_process", DT)
		if not (modo.rabiola_na_mao as Dictionary).is_empty():
			break
	if (modo.rabiola_na_mao as Dictionary).is_empty():
		# D-291: este teste falhou às vezes no CI sem repetir aqui; mostra o
		# estado para achar a causa da próxima vez
		print("DIAG bambu: livre=%s pode_andar=%s com_bambu=%s you_bot=%s dist=%.2f na_mao=%s" % [modo._avoada_livre(av),
			raiz.call("_pode_andar"), raiz.get("_com_bambu"), modo._you_bot,
			av.tail.pos[n].distance_to(raiz.call("ponta_do_bambu")), modo.you_on_hand])
	assert_false((modo.rabiola_na_mao as Dictionary).is_empty(), "pegou a rabiola com a ponta do bambu")
	assert_false(bool(raiz.get("_com_bambu")), "o bambu desce sozinho")
	for i in 90:
		raiz.call("_process", DT)
	var mao_y := base.y + 1.2
	assert_true(absf(av.tail.pos[n].y - mao_y) < 1.6, "a rabiola desceu até a mão (%.1f m)" % (av.tail.pos[n].y - base.y))
	assert_true(modo.world.is_finite_state())
	raiz.free()


## D-295: sem boné e sem cordão (pedido do Lucas); o tom de pele continua.
func test_bone_cordao_e_pele_no_lobby() -> void:
	var raiz := _cena()
	# D-279: a página PIPEIRO mostra as escolhas à vista (bolinhas)
	raiz.set("_meu_boneco", 0)
	raiz.set("_meu_bone", 2)
	raiz.set("_meu_cordao", 1)
	var lobby: Control = raiz.get("_lobby")
	lobby.call("mostrar", "pipeiro")
	for nome in ["Tons", "Times"]:
		assert_not_null(lobby.find_child(nome, true, false), "escolhas de %s no lobby" % nome)
	for nome in ["Bones", "Cordoes"]:
		assert_null(lobby.find_child(nome, true, false), "sem escolha de %s" % nome)
	var corpo: Node = (raiz.get("_corpos") as Array)[0]
	raiz.call("_vestir_meu", corpo)
	if Pessoa.disponivel():
		assert_null(corpo.get("_cordao_no"), "sem cordão no pescoço")
		for b in corpo.find_children("bone_cap*", "MeshInstance3D", true, false):
			assert_false((b as MeshInstance3D).visible, "sem boné")
		for i in range(1, (raiz.get("_corpos") as Array).size()):
			var bot: Node = (raiz.get("_corpos") as Array)[i]
			if bot.has_method("usar_cordao"):
				assert_null(bot.get("_cordao_no"), "bot %d sem cordão" % i)
	var p1 := (int(raiz.get("_minha_pele")) + 1) % Pessoa.TONS.size()
	(lobby.find_child("Tons%d" % p1, true, false) as Button).pressed.emit()
	assert_eq(int(corpo.get("tom")), int(raiz.get("_minha_pele")), "pele trocada no corpo")
	assert_eq(int(raiz.get("_minha_pele")), p1)
	var f := FileAccess.open("user://preferencias.json", FileAccess.READ)
	var txt := f.get_as_text()
	assert_true(txt.contains('"pele"'), "fica salvo")
	raiz.free()


func test_morros_da_praia() -> void:
	var Bairro := load("res://game/world/bairro.gd")
	var m: ArrayMesh = Bairro.malha_morro(80.0, 150.0, 0.0, 1)
	var aabb := m.get_aabb()
	assert_true(aabb.size.y > 140.0 and aabb.size.x > 120.0, "morro do tamanho pedido")


func test_bambu_pega_a_pipa_que_passa_pela_vara() -> void:
	var modo := FreeMode.new(3, 5, false)
	for i in 900:
		modo.update(DT)
	var av: Flyer = null
	for k in range(1, modo.players.size()):
		var f: Flyer = modo.players[k]["flyer"]
		if f != null and not f.cut:
			av = f
			break
	assert_not_null(av)
	av.line.last_contact = null
	av.line.add_wear(av.line.size() / 2, 0.5, av.line.strength * 3.0)
	for i in 10:
		modo.update(DT)
	# D-257: o estado dos bots depois de 15 s varia (física da pipa puxada
	# mudou e o CI não roda igual à máquina local): se a linha ainda não
	# arrebentou, gasta de novo até virar avoada
	for i in 120:
		if av.cut:
			break
		if av.line != null and i % 10 == 0:
			av.line.add_wear(av.line.size() / 2, 0.5, av.line.strength * 3.0)
		modo.update(DT)
	assert_true(av.cut, "a pipa do bot virou avoada")
	av.tag = -1
	var a := Vector3(0.0, 7.0, 0.0)
	var b := Vector3(0.0, 11.5, -1.5)
	av.kite.position = a.lerp(b, 0.6) + Vector3(0.5, 0.0, 0.0)   # a pipa encostando no meio da vara
	var estoque := int(modo.players[0]["stock"])
	assert_eq(modo.xepar_bambu(a, b), "xepa", "pegou a pipa com a vara")
	assert_eq(int(modo.players[0]["stock"]), estoque + 1)
