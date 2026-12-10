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
	for i in 240:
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
	av.tag = -1
	var n := av.tail.size() - 1
	for i in 4:
		ponta = raiz.call("ponta_do_bambu")
		av.tail.pos[n] = ponta
		av.tail.prev[n] = ponta
		raiz.call("_process", DT)
		if not (modo.rabiola_na_mao as Dictionary).is_empty():
			break
	assert_false((modo.rabiola_na_mao as Dictionary).is_empty(), "pegou a rabiola com a ponta do bambu")
	assert_false(bool(raiz.get("_com_bambu")), "o bambu desce sozinho")
	for i in 90:
		raiz.call("_process", DT)
	var mao_y := base.y + 1.2
	assert_true(absf(av.tail.pos[n].y - mao_y) < 1.6, "a rabiola desceu até a mão (%.1f m)" % (av.tail.pos[n].y - base.y))
	assert_true(modo.world.is_finite_state())
	raiz.free()


func test_bone_cordao_e_pele_no_lobby() -> void:
	var raiz := _cena()
	for nome in ["Bone", "Cordao", "Pele", "Camisa"]:
		assert_eq(raiz.find_children(nome, "Button", true, false).size(), 1, "botão %s no lobby" % nome)
	var corpo: Node = (raiz.get("_corpos") as Array)[0]
	var c0 := int(raiz.get("_meu_cordao"))
	(raiz.find_children("Cordao", "Button", true, false)[0] as Button).pressed.emit()
	assert_eq(int(raiz.get("_meu_cordao")), (c0 + 1) % Pessoa.CORDOES.size())
	if int(raiz.get("_meu_cordao")) == 0:
		(raiz.find_children("Cordao", "Button", true, false)[0] as Button).pressed.emit()
	if Pessoa.disponivel():
		assert_not_null(corpo.get("_cordao_no"), "cordão no pescoço")
	(raiz.find_children("Pele", "Button", true, false)[0] as Button).pressed.emit()
	assert_eq(int(corpo.get("tom")), int(raiz.get("_minha_pele")), "pele trocada no corpo")
	(raiz.find_children("Bone", "Button", true, false)[0] as Button).pressed.emit()
	var f := FileAccess.open("user://preferencias.json", FileAccess.READ)
	var txt := f.get_as_text()
	assert_true(txt.contains('"bone"') and txt.contains('"cordao"') and txt.contains('"pele"'), "fica salvo")
	raiz.free()


func test_morros_da_praia_e_pipas_de_enfeite() -> void:
	var Bairro := load("res://game/world/bairro.gd")
	var m: ArrayMesh = Bairro.malha_morro(80.0, 150.0, 0.0, 1)
	var aabb := m.get_aabb()
	assert_true(aabb.size.y > 140.0 and aabb.size.x > 120.0, "morro do tamanho pedido")
	var Enfeite := load("res://game/world/pipas_enfeite.gd")
	var pai := Node3D.new()
	tree.root.add_child(pai)
	var mi: MultiMeshInstance3D = Enfeite.criar(pai, 20, 1, Color.WHITE)
	assert_eq(mi.multimesh.instance_count, 20)
	for p in (mi.get_meta("posicoes") as PackedVector3Array):
		assert_true(Vector2(p.x, p.z).length() >= 150.0, "de enfeite: longe (sem física, ninguém encosta)")
	pai.free()
