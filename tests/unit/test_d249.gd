extends "res://tests/test_case.gd"
## D-249: árvores cheias e graminhas 3D. D-250: lobby novo.

const ArvoreCheia := preload("res://game/world/arvore_cheia.gd")
const Ambiente := preload("res://game/world/ambiente.gd")
const Bairro := preload("res://game/world/bairro.gd")


func test_copa_cheia_e_fixa() -> void:
	var m := ArvoreCheia.malha(0)
	assert_eq(m.get_surface_count(), 2, "miolo fechado + tufos de folhas")
	var tufos := m.surface_get_arrays(1)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	print("      [D-249] copa: %d tufos (%d pontos)" % [tufos.size() / 6, tufos.size()])
	assert_true(tufos.size() / 6 >= 40, "dezenas de tufos")
	var sh: String = (load("res://game/world/shaders/arvore_cheia.gdshader") as Shader).code
	assert_false(sh.contains("INV_VIEW_MATRIX") or sh.contains("billboard"), "a copa não gira para a câmera (não muda de forma)")
	var raiz := Node3D.new()
	Bairro.criar(raiz, 6, 7, "bairro")
	# D-326: as copas viram um MultiMesh por variante
	var n_copas := 0
	for mmi in raiz.find_children("CopaCheia*", "MultiMeshInstance3D", true, false):
		n_copas += (mmi as MultiMeshInstance3D).multimesh.instance_count
	print("      [D-249] %d árvores com copa cheia no Bairro" % n_copas)
	assert_true(n_copas > 10, "as árvores do bairro usam a copa nova")
	raiz.free()


func test_graminhas_so_onde_e_gramado() -> void:
	var antes := Ambiente.grama_raio
	Ambiente.grama_raio = 12.0
	var raiz := Node3D.new()
	Ambiente.criar(raiz, "meio_dia", "bairro")
	var g := raiz.get_node_or_null("GramaViva") as MultiMeshInstance3D
	assert_not_null(g, "graminhas no Bairro")
	if g != null:
		var n: int = g.call("touceiras")
		print("      [D-249] %d touceiras perto da câmera (em %d pedaços, D-350)" % [n, g.get_child_count()])
		assert_true(n > 1000 and n < 6000, "só perto (leve)")
		assert_true(g.get_child_count() >= 9, "em pedaços (o de trás da câmera não é desenhado)")
		assert_eq(g.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "sem sombra (leve no celular)")
	raiz.free()
	var morro := Node3D.new()
	Ambiente.criar(morro, "meio_dia", "morro")
	assert_null(morro.get_node_or_null("GramaViva"), "no morro (cimento em ladeira) não")
	morro.free()
	Ambiente.grama_raio = 0.0
	var leve := Node3D.new()
	Ambiente.criar(leve, "meio_dia", "bairro")
	assert_null(leve.get_node_or_null("GramaViva"), "no Leve não")
	leve.free()
	Ambiente.grama_raio = antes


func test_lobby_novo_com_abas() -> void:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	var lobby: Control = raiz.get("_lobby")
	assert_true(lobby.visible, "abre no lobby")
	for aba in ["Jogar", "Pipeiro", "Missoes", "Conquistas"]:   # D-279: Títulos dentro de Conquistas
		assert_eq(lobby.find_children("Aba" + aba, "Button", true, false).size(), 1, "aba %s" % aba)
	lobby.call("mostrar", "missoes")
	assert_true((lobby.find_child("Missoes", false, false) as Control).visible, "a aba Missões mostra a página")
	assert_false((lobby.find_child("Jogar", false, false) as Control).visible, "e esconde a de Jogar")
	lobby.call("mostrar", "jogar")
	var mapa_antes := String(raiz.get("_mapa"))
	(lobby.find_children("Mapa", "Button", true, false)[0] as Button).pressed.emit()
	assert_true(String(raiz.get("_mapa")) != mapa_antes, "o cartão do modo troca o mapa")
	raiz.queue_free()
