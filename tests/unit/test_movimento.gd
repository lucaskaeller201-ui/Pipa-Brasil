extends "res://tests/test_case.gd"
## D-118: andar pelo mapa de verdade (o bairro montado pelo Bairro.criar).
## Nada de atravessar parede, afundar, cair no vazio ou sair do mapa.

const Bairro := preload("res://game/world/bairro.gd")
const DT := 1.0 / 60.0

var _raiz: Node3D


func _mundo() -> MundoSolido:
	if _raiz == null:
		_raiz = Node3D.new()
		Bairro.criar(_raiz, 8, 7, "bairro")
	return Bairro.solidos


func _na_laje() -> Andador:
	return Andador.new(_mundo(), (Bairro.LAJES[0] as Vector3) + Vector3(0.0, Bairro.ALTURA_LAJE, 0.0))


## Anda com o joystick em `dir` (x, z) por `s` segundos; devolve quantos
## quadros o corpo ficou dentro de algum sólido (tem que ser 0).
func _andar(a: Andador, dir: Vector2, s: float) -> int:
	var dentro := 0
	for i in roundi(s / DT):
		a.passo(dir, DT)
		if a.mundo.dentro_de_algo(a.pos, Andador.RAIO, Andador.ALTURA):
			dentro += 1
	return dentro


func test_velocidade_progressiva_do_joystick() -> void:
	var v := [Andador.velocidade_para(0.05), Andador.velocidade_para(0.2), Andador.velocidade_para(0.5), Andador.velocidade_para(0.8), Andador.velocidade_para(1.0)]
	print("      [joystick] 5%%: %.1f · 20%%: %.1f · 50%%: %.1f · 80%%: %.1f · 100%%: %.1f m/s" % v)
	assert_eq(v[0], 0.0, "zona morta")
	assert_true(v[1] < v[2] and v[2] < v[3] and v[3] < v[4], "sobe aos poucos")
	assert_true(v[1] <= 1.3, "pouco: caminhada lenta")
	assert_true(v[4] >= 5.0, "no limite: corrida")


func test_acelera_e_freia_suave_e_para_ao_soltar() -> void:
	var a := _na_laje()
	a.passo(Vector2(0, -1), DT)
	var v1 := a.rapidez()
	_andar(a, Vector2(0, -1), 0.6)
	var cheia := a.rapidez()
	a.passo(Vector2.ZERO, DT)
	var depois := a.rapidez()
	_andar(a, Vector2.ZERO, 0.5)
	print("      [acelera] 1º quadro %.2f m/s, depois %.2f; soltou: %.2f → %.2f" % [v1, cheia, depois, a.rapidez()])
	assert_true(v1 < 0.3, "não pula para a velocidade cheia")
	assert_true(depois < cheia, "freia ao soltar")
	assert_eq(a.rapidez(), 0.0, "parou (não desliza)")


func test_mureta_segura_e_nao_atravessa_correndo() -> void:
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, -0.7)]:
		var a := _na_laje()
		var dentro := _andar(a, dir, 4.0)
		var y := a.pos.y
		assert_eq(dentro, 0, "não entra na mureta (%s)" % dir)
		assert_near(y, Bairro.ALTURA_LAJE, 0.01, "continua na laje, sem cair (%s)" % dir)
		# (para trás e à direita fica a passagem da escada: pode chegar ao patamar)
		var no_patamar: bool = a.pos.x < 5.5 and a.pos.z > 2.5
		assert_true((absf(a.pos.x) < 4.2 and absf(a.pos.z) < 4.2) or no_patamar, "segura dentro da laje (%s): %s" % [dir, a.pos])


func test_desce_e_sobe_a_escada() -> void:
	# D-243: escada de mão encostada na parede +x, na passagem da mureta
	var a := _na_laje()
	var e: Dictionary = Bairro.ESCADA
	var zc: float = (float(e["z0"]) + float(e["z1"])) * 0.5
	# vai até a passagem da mureta (canto de trás, à direita)
	var dentro := 0
	for i in 600:
		var alvo := Vector2(3.2, zc)
		var d := alvo - Vector2(a.pos.x, a.pos.z)
		if d.length() < 0.1:
			break
		a.passo(d.normalized(), DT)
		if a.mundo.dentro_de_algo(a.pos, Andador.RAIO, Andador.ALTURA):
			dentro += 1
	print("      [escada] na passagem: %s" % a.pos)
	# desce a escada de mão (+x) até o chão
	var t_desce := 0.0
	for i in roundi(8.0 / DT):
		a.passo(Vector2(1.0, (zc - a.pos.z) * 0.5), DT)
		if a.pos.y > 0.05:
			t_desce += DT
		if a.mundo.dentro_de_algo(a.pos, Andador.RAIO, Andador.ALTURA):
			dentro += 1
	print("      [escada] embaixo: %s (%.1f s descendo)" % [a.pos, t_desce])
	assert_near(a.pos.y, 0.0, 0.05, "chegou na rua")
	assert_true(a.no_chao, "pisando no chão")
	assert_true(t_desce > 3.0, "desce devagar na escada de mão (%.1f s)" % t_desce)
	# volta para o pé da escada e sobe
	for i in roundi(4.0 / DT):
		var d2 := Vector2(float(e["x_pe"]) + 0.6, zc) - Vector2(a.pos.x, a.pos.z)
		if d2.length() < 0.1:
			break
		a.passo(d2.normalized(), DT)
	for i in roundi(8.0 / DT):
		a.passo(Vector2(-1.0, (zc - a.pos.z) * 0.5), DT)
		if a.mundo.dentro_de_algo(a.pos, Andador.RAIO, Andador.ALTURA):
			dentro += 1
	print("      [escada] subiu: %s" % a.pos)
	assert_near(a.pos.y, Bairro.ALTURA_LAJE, 0.05, "voltou para o alto")
	assert_true(a.pos.x < 4.0, "entrou na laje")
	assert_eq(dentro, 0, "nunca dentro de parede")


func test_rua_casas_postes_e_limites_correndo_em_todas_as_direcoes() -> void:
	var m := _mundo()
	# começa na rua da frente (z de 26 a 34), anda correndo em 16 direções
	var dentro := 0
	var fora := 0
	var afundou := 0
	for k in 16:
		var a := Andador.new(m, Vector3(-40.0 + k * 5.0, 0.0, 30.0))
		var ang := TAU * k / 16.0
		var dir := Vector2(sin(ang), cos(ang))
		for i in roundi(25.0 / DT):
			# troca de direção de vez em quando (dedo mexendo rápido)
			if i % 90 == 0:
				dir = dir.rotated(1.3)
			a.passo(dir, DT)
			if m.dentro_de_algo(a.pos, Andador.RAIO, Andador.ALTURA):
				dentro += 1
			if not m.limites.grow(0.01).has_point(Vector2(a.pos.x, a.pos.z)):
				fora += 1
			if a.pos.y < -0.01:
				afundou += 1
	print("      [rua] 16 corridas de 25 s: dentro de algo %d, fora do mapa %d, afundou %d" % [dentro, fora, afundou])
	assert_eq(dentro, 0, "não entra em casa, poste nem árvore")
	assert_eq(fora, 0, "não sai do mapa")
	assert_eq(afundou, 0, "não afunda no chão")


func test_quina_nao_prende() -> void:
	# empurra contra a quina de trás da laje (por fora, na rua) e depois sai
	var a := Andador.new(_mundo(), Vector3(-5.0, 0.0, 5.0))
	_andar(a, Vector2(1, -1).normalized(), 2.0)
	var preso := a.pos
	_andar(a, Vector2(-1, 0), 1.0)
	print("      [quina] encostou em %s, saiu para %s" % [preso, a.pos])
	assert_true(a.pos.distance_to(preso) > 1.0, "sai da quina sem ficar preso")


func test_cai_no_vazio_volta_para_lugar_seguro() -> void:
	var a := _na_laje()
	_andar(a, Vector2.ZERO, 1.0)
	a.pos = Vector3(a.pos.x, -50.0, a.pos.z)
	a.passo(Vector2.ZERO, DT)
	assert_true(a.pos.y > -1.0, "voltou (%s)" % a.pos)
	a.pos = Vector3(NAN, 3.0, 0.0)
	a.passo(Vector2.ZERO, DT)
	assert_true(is_finite(a.pos.x), "conta quebrada também volta")


func test_mureta_baixa_da_frente_nao_vira_degrau() -> void:
	# a mureta da frente da sua laje tem 0,25 m: não dá para passar por cima
	var a := _na_laje()
	_andar(a, Vector2(0, -1), 3.0)
	assert_true(a.pos.z > -4.2, "parou na mureta baixa (%s)" % a.pos)
	assert_near(a.pos.y, Bairro.ALTURA_LAJE, 0.01)


## D-121: pulando, passa por cima da mureta e desce da laje (cai na rua sem
## entrar em nada); sem pular, a mureta segura.
func test_pula_a_mureta_e_desce_da_laje() -> void:
	var a := _na_laje()
	# corre até a mureta de trás (+z) e fica parado nela (D-243: do lado −x
	# agora fica a escada de mão da laje vizinha, que vai mais longe que a de
	# concreto: ali o pulo caía na escada)
	assert_eq(_andar(a, Vector2(0.0, 1.0), 2.0), 0)
	assert_near(a.pos.y, Bairro.ALTURA_LAJE, 0.01, "a mureta segurou")
	assert_true(a.pular(), "pula do chão")
	assert_false(a.pular(), "não pula no ar")
	var dentro := _andar(a, Vector2(0.0, 1.0), 3.0)
	print("      [pulo] depois de pular a mureta: %s" % a.pos)
	assert_eq(dentro, 0, "nunca dentro de um sólido")
	assert_true(a.pos.z > 4.3, "passou da mureta")
	assert_true(a.pos.y < 1.0 and a.no_chao, "desceu até a rua")


## D-121: as casas com escada por fora: sobe a escada, entra na laje ou no
## telhado da casa, e nunca fica dentro de nada.
func test_sobe_nas_lajes_e_telhados_das_casas_pela_escada() -> void:
	var m := _mundo()
	var escadas: Array = Bairro._escadas_casas
	print("      [escadas das casas] %d casas com escada" % escadas.size())
	assert_true(escadas.size() >= 8, "várias casas com escada")
	var subiu := 0
	var falhas: Array = []
	var dentro_do_mapa := 0
	for d in escadas:
		var e: Dictionary = d
		# D-179: o mapa de andar ficou menor: só as casas dentro dele
		if not m.limites.grow(-1.0).has_point(Vector2((e["pe"] as Vector3).x, (e["pe"] as Vector3).z)):
			continue
		dentro_do_mapa += 1
		var a := Andador.new(m, e["pe"])
		var dentro := _andar(a, e["subir"], float(e["h"]) * 1.6 / 1.9 + 3.0)
		dentro += _andar(a, (e["entrar"] as Vector2) * 0.5, 1.2)   # ~1,8 m para dentro (sem cair do outro lado)
		var h: float = e["h"]
		var entrou: bool = (a.pos.x < float(e["borda"]) - 0.2) if int(e["eixo"]) == 2 else (a.pos.z < float(e["borda"]) - 0.2)
		if dentro == 0 and a.pos.y >= h - 0.05 and entrou:
			subiu += 1
		else:
			falhas.append("%s h=%.1f eixo=%d dentro=%d" % [a.pos, h, int(e["eixo"]), dentro])
			if falhas.size() <= 4:
				print("        falha: pé %s rampa %s..%s caixas %s" % [e["pe"], e["rampa_mn"], e["rampa_mx"], str(e["caixas"])])
				for i in m.perto(a.pos.x, a.pos.z, 0.8):
					var sd: Dictionary = m.solidos[i]
					print("          perto: tipo %d %s..%s" % [int(sd["tipo"]), sd["mn"], sd["mx"]])
	print("      [escadas das casas] subiu em %d de %d (dentro do mapa) %s" % [subiu, dentro_do_mapa, str(falhas.slice(0, 3))])
	assert_true(dentro_do_mapa >= 6, "várias casas com escada dentro do mapa")
	assert_eq(subiu, dentro_do_mapa, "subiu em todas")
