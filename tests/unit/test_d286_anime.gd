extends "res://tests/test_case.gd"
## D-286: os personagens anime. A malha nova usa o mesmo esqueleto (o braço
## da linha, o andar e a cabeça continuam nos mesmos ossos), troca roupa,
## pele e boné só por parâmetro, e fica leve para o celular.

const Pessoa := preload("res://game/world/pessoa.gd")
const Anime := preload("res://game/world/anime.gd")


func _pessoa(nome: String, bone := false) -> Node3D:
	var p: Node3D = Pessoa.new()
	tree.root.add_child(p)
	p.call("construir_modelo", nome, bone, Color.RED)
	return p


func test_malha_nova_no_mesmo_esqueleto() -> void:
	if not Pessoa.disponivel() or not Pessoa.ANIME:
		return
	for b in Pessoa.BONECOS:
		var p := _pessoa(String(b[0]))
		var esq := p.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var nomes := []
		var tris := 0
		for mi in p.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.name.begins_with("bone_cap"):
				continue
			nomes.append(String(m.name))
			assert_not_null(m.skin, "%s: %s tem pele de ossos" % [b[1], m.name])
			assert_eq(m.get_node(m.skeleton), esq, "%s: no esqueleto do boneco" % b[1])
			assert_not_null((m.material_override as ShaderMaterial).next_pass, "%s: %s com contorno" % [b[1], m.name])
			tris += m.mesh.get_faces().size() / 3
		nomes.sort()
		assert_eq(nomes, ["anime_cabeca", "anime_cabelo", "anime_corpo"], "%s: só as malhas do anime" % b[1])
		# leve: o Rocketbox tinha ~20 mil triângulos por pipeiro (D-287: com o
		# sobretudo e o forro, ainda menos que ele)
		assert_true(tris < 22000, "%s: %d triângulos" % [b[1], tris])
		p.free()


func test_altura_e_mao_seguem_os_ossos() -> void:
	if not Pessoa.disponivel() or not Pessoa.ANIME:
		return
	var p := _pessoa("Male_Adult_01")
	var corpo := p.find_child("anime_corpo", true, false) as MeshInstance3D
	var esq := corpo.get_parent() as Skeleton3D
	# a altura do boneco no espaço do modelo (o esqueleto está em cm)
	var bip := esq.get_parent() as Node3D
	var aabb := corpo.mesh.get_aabb()
	var cab := p.find_child("anime_cabelo", true, false) as MeshInstance3D
	var topo := (bip.transform * (cab.mesh.get_aabb().end)).y
	assert_true(topo > 1.75 and topo < 2.05, "altura com o cabelo: %.2f m" % topo)
	assert_true((bip.transform * aabb.position).y < 0.02, "o pé no chão")
	# a mão da linha vai até o alvo (IK nos ossos de sempre) e a malha da mão
	# está presa ao osso da mão (os vértices da mão pesam nele)
	var alvo := p.global_position + Vector3(0.3, 1.25, -0.45)
	for i in 30:
		p.call("atualizar", alvo, p.global_position + Vector3(0, 8, -20), 0.0, 1.0 / 30.0)
	var mao := Anime._osso(esq, "r hand")
	var pos := esq.global_transform * esq.get_bone_global_pose(mao).origin
	assert_true(pos.distance_to(alvo) < 0.12, "a mão chega no alvo (%.2f m)" % pos.distance_to(alvo))
	var arr := corpo.mesh.surface_get_arrays(0)
	var ob: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var bind_mao := -1
	for k in corpo.skin.get_bind_count():
		if esq.find_bone(corpo.skin.get_bind_name(k)) == mao:
			bind_mao = k
	var na_mao := 0
	for i in uv2.size():
		if int(round(uv2[i].x)) == Anime.MAO and ob[i * 4] == bind_mao:
			na_mao += 1
	assert_true(na_mao > 50, "vértices da mão presos ao osso da mão (%d)" % na_mao)
	p.free()


func test_roupa_pele_e_bone_por_parametro() -> void:
	if not Pessoa.disponivel() or not Pessoa.ANIME:
		return
	var p := _pessoa("Female_Adult_03", true)
	var e: Dictionary = p.get("_anime")
	var m := e["mat_corpo"] as ShaderMaterial
	# D-287: o número da roupa escolhe o sobretudo (casaco, enfeite, forro)
	assert_true(bool(p.call("vestir", 3)), "a pipeira veste o sobretudo")
	assert_eq(m.get_shader_parameter("casaco"), Anime.SOBRETUDOS[3][1], "cor do casaco")
	assert_eq(m.get_shader_parameter("detalhe"), Anime.SOBRETUDOS[3][2], "cor do enfeite")
	assert_eq(float(m.get_shader_parameter("chinelo")), 0.0, "de bota")
	assert_false(bool(p.call("vestir_agasalho")), "sem agasalho")
	p.call("tom_de_pele", 3)
	assert_eq(m.get_shader_parameter("pele"), Pessoa.TONS[3][1], "pele do corpo")
	assert_eq((e["mat_rosto"] as ShaderMaterial).get_shader_parameter("pele"), Pessoa.TONS[3][1], "pele do rosto")
	# de boné: o cabelo apertado (sem as mechas de cima); sem boné: inteiro
	var cabelo := e["cabelo"] as MeshInstance3D
	var d: Dictionary = e["dados"]
	assert_eq(cabelo.mesh, d["cabelo_bone"], "cabelo para o boné")
	p.call("usar_bone", 0)
	assert_eq(cabelo.mesh, d["cabelo"], "cabelo solto")
	p.call("usar_bone", 3)
	assert_eq(cabelo.mesh, d["cabelo_bone"])
	# o boné cobre a cabeça (o topo do boné acima do topo do cabelo apertado)
	var cap := p.find_children("bone_cap*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	assert_true(cap.visible, "boné aparece")
	var esq := cabelo.get_parent() as Skeleton3D
	var bip := esq.get_parent() as Node3D
	var topo_cabelo := (bip.transform * (d["cabelo_bone"] as Mesh).get_aabb().end).y
	assert_true(cap.mesh.get_aabb().end.y > topo_cabelo, "o boné por cima do cabelo (%.3f > %.3f)" % [cap.mesh.get_aabb().end.y, topo_cabelo])
	p.free()


func test_primeira_pessoa_esconde_a_cabeca() -> void:
	if not Pessoa.disponivel() or not Pessoa.ANIME:
		return
	var p := _pessoa("Male_Adult_09", true)
	p.call("esconder_cabeca", true)
	var cab := p.find_child("anime_cabeca", true, false) as MeshInstance3D
	var cabelo := p.find_child("anime_cabelo", true, false) as MeshInstance3D
	assert_true((cab.material_override as ShaderMaterial).shader != Anime.SH_ROSTO, "rosto só na sombra")
	assert_true((cabelo.material_override as ShaderMaterial).shader != Anime.SH_CABELO, "cabelo só na sombra")
	p.call("esconder_cabeca", false)
	assert_eq((cab.material_override as ShaderMaterial).shader, Anime.SH_ROSTO, "o rosto volta")
	p.free()


func test_shaders_compilam() -> void:
	for sh in [Anime.SH_CORPO, Anime.SH_ROSTO, Anime.SH_CABELO, Anime.SH_CONTORNO,
			load("res://game/views/shaders/anime_braco_vm.gdshader")]:
		var u := (sh as Shader).get_shader_uniform_list()
		assert_true(u.size() > 0, "%s compila" % (sh as Shader).resource_path)


## D-287: o sobretudo está na malha do corpo: casaco por fora, forro por
## dentro, mangas, e a saia de cada lado acompanha a coxa do seu lado.
func test_sobretudo_na_malha_do_corpo() -> void:
	if not Pessoa.disponivel() or not Pessoa.ANIME:
		return
	var p := _pessoa("Male_Adult_01")
	var corpo := p.find_child("anime_corpo", true, false) as MeshInstance3D
	var esq := corpo.get_parent() as Skeleton3D
	var arr := corpo.mesh.surface_get_arrays(0)
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ob: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var pw: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var conta := {Anime.CASACO: 0, Anime.FORRO: 0, Anime.MANGA_CASACO: 0}
	var coxa_d := esq.find_bone("Bip01 R Thigh")
	var bind_coxa := -1
	for k in corpo.skin.get_bind_count():
		if esq.find_bone(corpo.skin.get_bind_name(k)) == coxa_d:
			bind_coxa = k
	var barra_d := 0
	var y_min := INF
	for i in uv2.size():
		var parte := int(round(uv2[i].x))
		if conta.has(parte):
			conta[parte] += 1
		if parte == Anime.CASACO:
			y_min = minf(y_min, v[i].y)
			# a barra da saia do lado direito (+z) pesa na coxa direita
			if uv2[i].y > 0.95 and v[i].z > 5.0:
				for q in 4:
					if ob[i * 4 + q] == bind_coxa and pw[i * 4 + q] > 0.5:
						barra_d += 1
	for k in conta:
		assert_true(int(conta[k]) > 100, "parte %d do sobretudo (%d vértices)" % [k, conta[k]])
	var joelho := esq.get_bone_global_rest(esq.find_bone("Bip01 R Calf")).origin.y
	var pe := esq.get_bone_global_rest(esq.find_bone("Bip01 R Foot")).origin.y
	assert_true(y_min < joelho - 10.0 and y_min > pe, "a barra no meio da canela (%.0f)" % y_min)
	assert_true(barra_d > 10, "a barra do lado direito segue a coxa direita (%d)" % barra_d)
	p.free()


## D-293: a jaqueta de time com a calça cargo (outra malha do corpo, trocada
## ao vestir). O samurai saiu da lista de roupas (D-294).
func test_jaqueta_de_time() -> void:
	if not Pessoa.disponivel() or not Pessoa.ANIME:
		return
	assert_eq(Pessoa.n_visuais(), Anime.SOBRETUDOS.size() + Anime.JAQUETAS.size(), "sobretudos e jaquetas para escolher")
	var p := _pessoa("Male_Adult_01")
	var corpo := p.find_child("anime_corpo", true, false) as MeshInstance3D
	var antes := corpo.mesh
	assert_true(bool(p.call("vestir", Anime.SOBRETUDOS.size() + 2)), "veste a jaqueta")
	assert_true(corpo.mesh != antes, "a malha do corpo trocou")
	var m := corpo.material_override as ShaderMaterial
	assert_eq(m.get_shader_parameter("cor_a"), Anime.JAQUETAS[2][1], "cor da jaqueta")
	assert_eq(float(m.get_shader_parameter("brilho_enfeite")), 0.0, "a jaqueta não brilha")
	var uv2: PackedVector2Array = corpo.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var conta := {Anime.ROUPA_TRONCO: 0, Anime.ROUPA_MANGA: 0, Anime.ROUPA_CALCA: 0, Anime.CASACO: 0}
	for x in uv2:
		var k := int(round(x.x))
		if conta.has(k):
			conta[k] += 1
	for k in [Anime.ROUPA_TRONCO, Anime.ROUPA_MANGA, Anime.ROUPA_CALCA]:
		assert_true(int(conta[k]) > 50, "parte %d da jaqueta (%d)" % [k, conta[k]])
	assert_eq(int(conta[Anime.CASACO]), 0, "sem o sobretudo")
	var tris := corpo.mesh.get_faces().size() / 3
	assert_true(tris < 22000, "leve (%d triângulos)" % tris)
	# D-289: corpo marcado (traços de músculo) e cara séria nos pipeiros
	assert_eq(float(m.get_shader_parameter("musculos")), 1.0, "músculos desenhados")
	var e: Dictionary = p.get("_anime")
	assert_eq(float((e["mat_rosto"] as ShaderMaterial).get_shader_parameter("serio")), 1.0, "cara séria")
	# de volta ao sobretudo
	p.call("vestir", 0)
	assert_eq(corpo.mesh, antes, "volta a malha do sobretudo")
	assert_true(float(m.get_shader_parameter("brilho_enfeite")) > 0.0, "o enfeite do sobretudo brilha")
	p.free()


## D-294: a aura do sobretudo (fogo, faíscas) só no pipeiro que pede, troca
## com a roupa e some na primeira pessoa. Partículas leves (CPU, poucas).
func test_aura_do_sobretudo() -> void:
	if not Pessoa.disponivel() or not Pessoa.ANIME:
		return
	for i in Anime.SOBRETUDOS.size():
		assert_true(Anime.efeito_de(i) != "", "sobretudo %d tem efeito" % i)
	assert_eq(Anime.efeito_de(Anime.SOBRETUDOS.size()), "", "jaqueta sem efeito")
	var bot := _pessoa("Male_Adult_01")
	bot.call("vestir", 0)
	assert_true(bot.find_child("Aura", true, false) == null, "bot sem aura")
	bot.free()
	var p := _pessoa("Male_Adult_01")
	p.set("com_aura", true)
	p.call("vestir", 0)
	var aura := p.find_child("Aura", true, false) as Node3D
	assert_true(aura != null, "o seu pipeiro tem aura")
	assert_eq(Anime.efeito_de(0), "fogo", "o primeiro é de fogo")
	assert_true(aura.find_child("Chamas", true, false) != null, "chamas no fogo")
	var total := 0
	for c in aura.get_children():
		total += (c as CPUParticles3D).amount
	assert_true(total <= 100, "poucas partículas (%d)" % total)
	p.call("aura_visivel", false)
	assert_false(aura.visible, "some na primeira pessoa")
	p.call("vestir", Anime.SOBRETUDOS.size())
	assert_true(p.get("_aura") == null, "a jaqueta tira a aura")
	p.free()
