extends "res://tests/test_case.gd"
## D-260: a pipa encostando em casa, árvore ou no chão não "arrebenta" mais.
## Antes, o encosto jogava a pipa ou um ponto da linha/rabiola para fora de
## uma vez (até 200 m/s num subpasso), a conta explodia e o jogo tirava a
## pipa com "A linha embolou e arrebentou!".
const Bairro := preload("res://game/world/bairro.gd")
const DT := 1.0 / 60.0


## Joga com a pipa batendo nas casas e árvores (dá linha, puxa, desbica, ao
## acaso) e conta as pipas estragadas.
func _rodada(mapa: String, semente: int, segundos: float) -> Array:
	var raiz := Node3D.new()
	tree.root.add_child(raiz)
	Bairro.criar(raiz, Bairro.LAJES_PLANO.size(), 7, mapa)
	var modo := FreeMode.new(1, semente, false)
	modo.world.obstacles = Bairro.obstaculos
	modo.world.terreno = Bairro.terreno
	modo.realinhar_lajes()
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var acao := 0
	var troca := 0.0
	var encostada := 0.0
	var perdas := 0
	for k in roundi(segundos / DT):
		var eu := modo.you()
		if eu == null:
			modo.launch_you()
			continue
		troca -= DT
		if troca <= 0.0:
			acao = rng.randi_range(0, 4)
			troca = rng.randf_range(1.0, 4.0)
		var e := eu.input
		match acao:
			0: e.haul_speed = -5.0
			1: e.haul_speed = 6.0
			2: e.haul_speed = 0.0
			3:
				e.haul_speed = -3.0
				if k % 25 == 0:
					e.kick_side = 1.0 if rng.randf() < 0.5 else -1.0
					e.kick_spin = 0.0
					e.kick_scale = 1.0
					e.kick_base_shift = 0.0
					eu.pilot.trigger(Pilot.Impulse.DESBICAR_LADO, modo.world.time)
			4: e.haul_speed = 4.0
		if eu.kite_snagged > 0.0 or eu.kite_on_ground:
			encostada += DT
		modo.update(DT)
		for m in modo.take_messages():
			if (m as String).contains("arrebentou"):
				perdas += 1
	var r := [encostada, perdas, modo.nan_consertados]
	print("      [D-260 %s s%d] %.0f s; encostada %.1f s; arrebentou %d; contas estragadas %d" % [mapa, semente, segundos, encostada, perdas, modo.nan_consertados])
	raiz.free()
	Bairro.criar(Node3D.new(), 2, 7, "bairro")
	return r


func test_batendo_nas_casas_e_arvores_nao_arrebenta() -> void:
	# as rodadas que estragavam antes (bairro 2 e 6, praia 4)
	var encostou := 0.0
	for c in [["bairro", 2], ["bairro", 6], ["praia", 4]]:
		var r := _rodada(c[0], c[1], 90.0)
		encostou += float(r[0])
		assert_eq(int(r[1]), 0, "%s: a pipa não arrebenta encostando" % c[0])
		assert_eq(int(r[2]), 0, "%s: nenhuma conta estragada" % c[0])
	assert_true(encostou > 10.0, "a pipa encostou de verdade nas casas, árvores e chão (%.1f s)" % encostou)


func test_ponto_da_linha_sai_da_casa_sem_ser_atirado() -> void:
	var obs := Obstacles.new()
	obs.add_caixa(Vector3(0.0, 2.0, 0.0), Vector3(4.0, 4.0, 4.0))
	var c := ParticleChain.new(ParticleChain.Kind.LINE, Vector3(-1.0, 3.0, 0.0), Vector3(1.0, 3.0, 0.0), 4, 0.01, 1e-4, 0.001, 1.0)
	# pontos que entraram fundo na casa (até 1,5 m) em vários subpassos
	for i in c.size():
		c.prev[i] = c.pos[i]
	c.solve_obstacles(obs)
	c.update_velocities(1.0 / 240.0)
	var pior := 0.0
	for i in c.size():
		assert_true(obs.contato(c.pos[i]).is_empty(), "o ponto %d saiu da casa" % i)
		pior = maxf(pior, c.vel[i].length())
	print("      [D-260] ponto que saiu de dentro da casa: %.1f m/s (antes passava de 200)" % pior)
	assert_true(pior < 1.0, "e não sai atirado")


func test_pipa_volta_ao_livre_sem_quicar() -> void:
	var w := SimWorld.create_flight(WindField.new(5.0, 0.0, 2), KiteDefinition.pipa_rio(), 25.0, 45.0, 0.0, 4, true, 3.0)
	var k: KiteBody = (w.flyers[0] as Flyer).kite
	k.velocity = Vector3(0.0, 0.0, -5.0)
	k.voltar_sem_quicar(Vector3(0.0, 0.0, 0.45))
	assert_true(k.velocity.z >= 0.0 and k.velocity.z < 0.01, "a volta só tira a velocidade que entrava (%.2f)" % k.velocity.z)
