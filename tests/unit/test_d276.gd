extends "res://tests/test_case.gd"
## D-276: lobby com PERFIL (nome, nível, números desde o começo) e AJUSTES
## em página inteira (SOM, CONTROLES, GRÁFICOS, JOGO, CONTA).

const ARQ := "user://teste_carteira_d276.json"
const PREF := "user://preferencias.json"
const EST := "user://estatisticas.json"


func _ler(p: String) -> String:
	if not FileAccess.file_exists(p):
		return ""
	return FileAccess.get_file_as_string(p)


func _escrever(p: String, t: String) -> void:
	if t == "":
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		return
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(t)
	f.close()


func _cena() -> Node:
	var raiz: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	raiz.set("economia", Economia.new(ARQ))
	return raiz


func test_totais_e_kcoins_ganhos() -> void:
	var m := Missoes.new()
	m.notar("corte")
	m.notar("corte")
	m.notar("tempo_no_alto", 75.5)
	m.medir("linha_m", 120.0)
	m.medir("linha_m", 80.0)
	assert_near(float(m.totais["corte"]), 2.0, 0.001)
	assert_near(float(m.totais["tempo_no_alto"]), 75.5, 0.001)
	assert_near(float(m.maximos["linha_m"]), 120.0, 0.001, "guarda o maior")
	var m2 := Missoes.new()
	m2.carregar(m.para_salvar())
	assert_near(float(m2.totais["corte"]), 2.0, 0.001, "fica salvo")
	assert_near(float(m2.maximos["linha_m"]), 120.0, 0.001)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
	var e := Economia.new(ARQ)
	var antes := e.ganhos_total
	e.ganhar(40)
	assert_eq(e.ganhos_total, antes + 40, "conta o que ganhou")
	e.salvar()
	var e2 := Economia.new(ARQ)
	e2.carregar()
	assert_eq(e2.ganhos_total, antes + 40, "fica salvo")


func test_apagar_progresso_dois_toques() -> void:
	var pref := _ler(PREF)
	var est := _ler(EST)
	var raiz := _cena()
	var e: Economia = raiz.get("economia")
	e.ganhar(5000)
	e.ganhar_xp(900)
	(raiz.get("missoes") as Missoes).notar("corte", 9.0)
	(raiz.get("_estatisticas") as Dictionary)["cortes"] = 9
	var lobby: Control = raiz.get("_lobby")
	lobby.call("abrir_ajustes", "conta")
	var aj: Control = lobby.get("_pag_ajustes")
	assert_true(aj.visible)
	var b: Button = aj.find_child("Apagar", true, false)
	assert_not_null(b)
	b.pressed.emit()
	assert_true(int((raiz.get("economia") as Economia).kcoins) > 5000, "um toque não apaga")
	assert_true(b.text.to_lower().contains("de novo"), b.text)
	b.pressed.emit()
	var e2: Economia = raiz.get("economia")
	assert_eq(e2.kcoins, Economia.INICIAL + Economia.BONUS_DO_DIA, "começou do zero (com o bônus do dia)")
	assert_eq(e2.xp, 0)
	assert_true((raiz.get("missoes") as Missoes).totais.is_empty(), "números zerados")
	assert_eq(int((raiz.get("_estatisticas") as Dictionary).get("cortes", -1)), 0, "recordes zerados")
	assert_true(e2.tem_pipa(int(Economia.kit_pipas()[0])), "ganha o kit de novo")
	assert_true(e2.carretel_jd > 0.0, "carretilha carregada")
	raiz.queue_free()
	_escrever(PREF, pref)
	_escrever(EST, est)
	if FileAccess.file_exists(ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQ))
