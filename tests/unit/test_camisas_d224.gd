extends "res://tests/test_case.gd"
## D-224: camisas de time (Série A 2026 + seleção), short preto e chinelo,
## para o seu pipeiro e para os bots; escolha no lobby, fica salva.

const Anime := preload("res://game/world/anime.gd")
const Camisas := preload("res://game/world/camisas.gd")
const Pessoa := preload("res://game/world/pessoa.gd")

const SERIE_A_2026 := ["Athletico-PR", "Atlético-MG", "Bahia", "Botafogo", "Bragantino", "Chapecoense",
	"Corinthians", "Coritiba", "Cruzeiro", "Flamengo", "Fluminense", "Grêmio", "Internacional",
	"Mirassol", "Palmeiras", "Remo", "Santos", "São Paulo", "Vasco", "Vitória"]


func test_os_20_da_serie_a_e_a_selecao() -> void:
	var nomes := []
	for t in Camisas.TIMES:
		nomes.append(String(t["nome"]))
	assert_eq(nomes[0], "Brasil", "a seleção primeiro")
	for n in SERIE_A_2026:
		assert_true(nomes.has(n), "tem o %s" % n)
	assert_eq(nomes.size(), 21)


func test_todo_pipeiro_tem_o_mapa_de_roupa() -> void:
	for m in Pessoa.MODELOS:
		assert_true(Camisas.PELES.has(m), "o shader conhece a roupa do %s" % m)


func test_vestir_troca_o_material_do_corpo() -> void:
	if not Pessoa.disponivel():
		return
	for k in Pessoa.MODELOS.size():
		var p: Node3D = Pessoa.new()
		tree.root.add_child(p)
		p.call("construir_pessoa", k, true, Color.RED)
		assert_true(bool(p.call("vestir", 10)), "vestiu (%s)" % Pessoa.MODELOS[k])
		var achou := false
		for mi in p.find_children("*", "MeshInstance3D", true, false):
			var m: Material = (mi as MeshInstance3D).get_surface_override_material(0)
			# D-286: no boneco anime a camisa é um parâmetro do material do corpo
			if (mi as MeshInstance3D).name == "anime_corpo":
				m = (mi as MeshInstance3D).material_override
			if m is ShaderMaterial and ((m as ShaderMaterial).shader == Camisas.SHADER or (m as ShaderMaterial).shader == Anime.SH_CORPO):
				achou = true
				if Pessoa.ANIME:
					# D-287: no anime o número vira o sobretudo
					assert_eq((m as ShaderMaterial).get_shader_parameter("casaco"), Anime.SOBRETUDOS[10][1], "o sobretudo 10")
				else:
					assert_eq((m as ShaderMaterial).get_shader_parameter("estilo"), Camisas.LISTRAS_DEITADAS, "Flamengo: listras deitadas")
		assert_true(achou, "camisa no corpo")
		p.free()


func test_lobby_escolhe_e_salva_e_bots_vestem() -> void:
	var cena: PackedScene = load("res://scenes/main/main.tscn")
	var raiz := cena.instantiate()
	tree.root.add_child(raiz)
	# D-279: a página PIPEIRO mostra os times à vista (toque e veste)
	raiz.set("_meu_boneco", 0)
	var lobby: Control = raiz.get("_lobby")
	lobby.call("mostrar", "pipeiro")
	var antes := int(raiz.get("_meu_time"))
	var proximo := (antes + 1) % Pessoa.n_visuais()
	var bt: Button = lobby.find_child("Time%d" % proximo, true, false)
	assert_not_null(bt, "os times no lobby")
	bt.pressed.emit()
	var depois := int(raiz.get("_meu_time"))
	assert_eq(depois, proximo, "troca o time")
	var f := FileAccess.open("user://preferencias.json", FileAccess.READ)
	assert_true(f != null and f.get_as_text().contains('"time"'), "fica salvo")
	var corpos: Array = raiz.get("_corpos")
	if Pessoa.disponivel():
		assert_eq(int(corpos[0].get("time")), depois, "o seu pipeiro veste")
		var vestidos := 0
		for c in corpos:
			if int(c.get("time")) >= 0 or String(c.get("roupa")) == "agasalho":   # D-280
				vestidos += 1
		assert_eq(vestidos, corpos.size(), "os bots também vestem camisa (ou agasalho)")
	raiz.call("_definir_visual", "time", antes)
	assert_eq(int(raiz.get("_meu_time")), antes, "volta")
	raiz.free()
