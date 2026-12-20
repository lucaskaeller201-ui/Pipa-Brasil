extends "res://tests/test_case.gd"
## D-280: o agasalho preto (casaco com zíper, calça de moletom com faixa,
## tênis) em qualquer boneco, pelas partes do corpo dos ossos; as pipeiras
## sempre de agasalho e com o tom de pele escolhido.

const Pessoa := preload("res://game/world/pessoa.gd")
const Camisas := preload("res://game/world/camisas.gd")


func test_partes_pelos_ossos() -> void:
	assert_eq(Camisas.parte_do_osso("Bip01 Spine1"), 0)
	assert_eq(Camisas.parte_do_osso("Bip01 L UpperArm"), 1)
	assert_eq(Camisas.parte_do_osso("Bip01 R Finger21"), 2)
	assert_eq(Camisas.parte_do_osso("Bip01 R Hand"), 2)
	assert_eq(Camisas.parte_do_osso("Bip01 L Calf"), 3)
	assert_eq(Camisas.parte_do_osso("Bip01 Pelvis"), 3)
	assert_eq(Camisas.parte_do_osso("Bip01 R Toe0"), 4)
	assert_eq(Camisas.parte_do_osso("Bip01 Head"), 5)


func test_agasalho_em_todos_os_bonecos() -> void:
	if not Pessoa.disponivel():
		return
	for b in Pessoa.BONECOS:
		var p := Pessoa.new()
		tree.root.add_child(p)
		p.construir_modelo(String(b[0]), true)
		if Pessoa.ANIME:
			# D-287: o Lucas quis só roupa de anime (sem agasalho)
			assert_false(p.vestir_agasalho(), "%s: sem agasalho no anime" % b[1])
			p.tom_de_pele(3)
			assert_eq(p.tom, 3, "%s com o tom escolhido" % b[1])
			p.free()
			continue
		assert_true(p.vestir_agasalho(), "%s veste" % b[1])
		assert_eq(String(p.roupa), "agasalho")
		var achou := false
		for mi in p.find_children("*", "MeshInstance3D", true, false):
			var m: Material = (mi as MeshInstance3D).get_surface_override_material(0)
			# D-286: no anime o agasalho é a roupa pintada pelo shader do corpo
			# (manga e calça compridas, tênis, faixa e zíper)
			if (mi as MeshInstance3D).name == "anime_corpo":
				var ma := (mi as MeshInstance3D).material_override as ShaderMaterial
				achou = true
				assert_true(float(ma.get_shader_parameter("manga")) > 1.9 and float(ma.get_shader_parameter("perna")) > 1.9, "%s: manga e calça compridas" % b[1])
				assert_eq(float(ma.get_shader_parameter("chinelo")), 0.0, "%s: de tênis" % b[1])
				continue
			if m is ShaderMaterial and (m as ShaderMaterial).shader == Camisas.SHADER_AGASALHO:
				achou = true
				var partes: PackedInt32Array = (m as ShaderMaterial).get_shader_parameter("partes")
				assert_true(partes.has(3) and partes.has(4) and partes.has(0), "%s: calça, tênis e casaco" % b[1])
		assert_true(achou)
		p.tom_de_pele(3)
		assert_eq(p.tom, 3, "%s com o tom escolhido" % b[1])
		if not Pessoa.veste_time(String(b[0])):
			assert_false(p.vestir(2), "%s: camisa de time não" % b[1])
		p.free()


func test_escolha_da_roupa_no_lobby() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.call("_trocar_boneco", 0)
	raiz.call("_definir_visual", "roupa", 1)
	var corpo: Node = (raiz.get("_corpos") as Array)[0]
	if Pessoa.ANIME:
		# D-287: sem agasalho no anime: a escolha não muda a roupa
		assert_eq(String(corpo.get("roupa")), "", "no anime, sempre o sobretudo")
		var lobby0: Control = raiz.get("_lobby")
		lobby0.call("mostrar", "pipeiro")
		assert_not_null(lobby0.find_child("Times", true, false), "os sobretudos para escolher")
		raiz.call("_definir_visual", "roupa", 0)
		raiz.queue_free()
		return
	assert_eq(String(corpo.get("roupa")), "agasalho", "o pipeiro de agasalho")
	raiz.call("_definir_visual", "roupa", 0)
	corpo = (raiz.get("_corpos") as Array)[0]
	assert_eq(String(corpo.get("roupa")), "", "de volta à camisa de time")
	assert_eq(int(corpo.get("time")), int(raiz.get("_meu_time")))
	# a pipeira: no anime (D-286) ela também escolhe camisa de time ou agasalho
	raiz.call("_trocar_boneco", 6)
	corpo = (raiz.get("_corpos") as Array)[0]
	var lobby: Control = raiz.get("_lobby")
	lobby.call("mostrar", "pipeiro")
	if Pessoa.ANIME:
		assert_eq(String(corpo.get("roupa")), "", "a pipeira de camisa de time")
		assert_not_null(lobby.find_child("Times", true, false), "camisas de time para a pipeira")
	else:
		assert_eq(String(corpo.get("roupa")), "agasalho", "a pipeira de agasalho")
		assert_null(lobby.find_child("Times", true, false), "sem camisas de time para a pipeira")
	assert_not_null(lobby.find_child("Tons", true, false), "tom de pele para a pipeira")
	raiz.call("_trocar_boneco", 0)
	raiz.call("_salvar_preferencias")
	lobby.call("mostrar", "jogar")
	raiz.queue_free()
