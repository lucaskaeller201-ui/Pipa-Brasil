extends "res://tests/test_case.gd"
## D-196: (1) a pipa não atravessa poste, fio, casa: confere o meio e os lados
## da pipa (não só as 4 pontas), no tamanho em que ela é desenhada, e o
## caminho entre uma conferência e outra; (2) as linhas não se atravessam
## numa emenda entre dois pedaços.


func _pipa_e_poste() -> Array:
	var w := SimWorld.new()
	w.wind = WindField.new(0.0)
	var f := w.add_flyer(KiteDefinition.pipa_rio(), Vector3(0.0, 0.0, 40.0), 30.0, 30.0, 0.0, true)
	var obs := Obstacles.new()
	# poste fino vertical em x = 0, z = 0, de 0 a 20 m
	obs.add_haste(Vector3(0.0, 0.0, 0.0), Vector3(0.0, 20.0, 0.0), 0.12, 0.4)
	return [f, obs]


func test_pipa_rapida_nao_pula_o_poste() -> void:
	var r := _pipa_e_poste()
	var f: Flyer = r[0]
	var obs: Obstacles = r[1]
	f.kite.rotation = Quaternion.IDENTITY
	f.kite.position = Vector3(-1.2, 10.0, 0.0)
	f.solve_obstacles(obs)   # primeira conferência: livre
	f.kite.position = Vector3(1.2, 10.0, 0.0)   # num passo, pulou para o outro lado
	f.solve_obstacles(obs)
	assert_true(f.kite.position.x < 0.0, "parou antes do poste (x = %.2f)" % f.kite.position.x)


func test_poste_no_meio_da_pipa_bate() -> void:
	var r := _pipa_e_poste()
	var f: Flyer = r[0]
	var obs: Obstacles = r[1]
	# a pipa de frente, com o meio do papel bem no poste (as pontas para fora)
	f.kite.rotation = Quaternion.IDENTITY
	var meio := Vector3.ZERO
	for c in f.kite.definition.corners:
		meio += c
	meio /= 4.0
	f.kite.position = Vector3(0.0, 10.0, 0.0) - meio
	var antes := f.kite.position
	f.solve_obstacles(obs)
	assert_true(f.kite.position.distance_to(antes) > 0.01, "o poste no meio do papel empurra a pipa")


func test_linhas_nao_se_atravessam_na_emenda() -> void:
	# a linha B dobrada numa emenda; a A passa bem pela emenda, rápido
	var a := ParticleChain.new(ParticleChain.Kind.LINE, Vector3(-2, 0.0, 0.0), Vector3(2, 0.0, 0.0), 4, 0.05, 0.0005, 0.001, 1.0)
	var b := ParticleChain.new(ParticleChain.Kind.LINE, Vector3(0.0, 0.3, -2.0), Vector3(0.0, 0.3, 2.0), 2, 0.05, 0.0005, 0.001, 1.0)
	# a emenda de B (índice 1) fica em z = 0, logo acima da A
	for k in b.size():
		b.prev[k] = b.pos[k]
	for k in a.size():
		a.prev[k] = a.pos[k]
		a.pos[k] += Vector3(0.0, 0.6, 0.0)   # A subiu 60 cm num subpasso: passou pela emenda
	var tem := false
	a.medir_mov_max()   # D-197: o solver de contato mede antes de cada passada
	b.medir_mov_max()
	for i in a.size() - 1:
		for j in b.size() - 1:
			LineContact.solve_pair(a, i, b, j, 0.02, 1.0 / 180.0, 0.0)
	# depois de resolver, A continua embaixo da emenda de B
	assert_true(a.pos[2].y < b.pos[1].y, "a linha não passou através da outra na emenda (A %.2f, B %.2f)" % [a.pos[2].y, b.pos[1].y])


## A linha passou para o outro lado do fio num subpasso do começo do passo:
## no último subpasso (quando os obstáculos são conferidos) ela já estaria
## "do outro lado" — volta para o lado em que estava no começo do passo e
## fica no fio (enrosca).
func test_linha_nao_atravessa_o_fio_e_enrosca() -> void:
	var obs := Obstacles.new()
	obs.add_fio(Vector3(-5.0, 6.0, 0.0), Vector3(5.0, 6.0, 0.0))
	var c := ParticleChain.new(ParticleChain.Kind.LINE, Vector3(0.0, 6.5, -3.0), Vector3(0.0, 6.5, 3.0), 6, 0.05, 0.0005, 0.001, 1.0)
	c.ini_passo = c.pos.duplicate()            # começo do passo: acima do fio
	for i in c.size():
		c.pos[i] += Vector3(0.0, -0.9, 0.0)     # agora 40 cm abaixo do fio
		c.prev[i] = c.pos[i] + Vector3(0.0, 0.05, 0.0)   # e já estava abaixo no último subpasso
	c.solve_obstacles(obs)
	var meio := c.pos[c.size() / 2]
	assert_true(meio.y > 6.0, "a linha voltou para cima do fio (y = %.2f)" % meio.y)
