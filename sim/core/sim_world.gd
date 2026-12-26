class_name SimWorld
extends RefCounted
## KitePhysicsCore: um mundo de simulação com vento, um ou mais pipeiros
## (Flyer: pipa, linha, rabiola, mão e carretilha), pedaços de linha soltos e
## o combate virtual entre linhas.
##
## Tudo em passo fixo: step(dt) divide dt em `substeps` subpassos e, em cada
## um, aplica forças, integra e resolve as restrições (XPBD com passos
## pequenos). Nada aqui depende de nós ou cenas do Godot.
##
## Os campos `kite`, `line`, `tail`, `pilot`, `input`, `hand_position` e
## `tension` são atalhos para o primeiro pipeiro (flyers[0]).

const LINE_MASS_PER_METER := 0.0003   ## kg/m (linha de náilon fina)
const LINE_STIFFNESS := 600.0         ## N: rigidez axial EA
const LINE_DIAMETER := 0.0006         ## m
const LINE_DRAG_COEFFICIENT := 1.1
const TAIL_STIFFNESS := 200.0         ## N
const TARGET_SEGMENT_LENGTH := 1.25   ## m

var wind: WindField
var flyers: Array = []          ## Array[Flyer]
var loose_chains: Array = []    ## pedaços de linha soltos (Array[ParticleChain])
var combat := KiteCombatSystem.new()
var obstacles: Obstacles = null   ## D-079: casas, postes, árvores (null = campo aberto)
var terreno: Terreno = null       ## D-152: chão em declive (null = chão reto em y = 0)
var substeps := 4
var time := 0.0

# Atalhos para o primeiro pipeiro.
var kite: KiteBody:
	get:
		return flyers[0].kite
var line: ParticleChain:
	get:
		return flyers[0].line
var tail: ParticleChain:
	get:
		return flyers[0].tail
var pilot: Pilot:
	get:
		return flyers[0].pilot
var input: PilotInput:
	get:
		return flyers[0].input
var hand_position: Vector3:
	get:
		return flyers[0].hand_position
var tension: float:
	get:
		return flyers[0].tension
var tension_direction: Vector3:
	get:
		return flyers[0].tension_direction
var kite_on_ground: bool:
	get:
		return flyers[0].kite_on_ground


## Cria um mundo com um voo pronto para começar: a linha esticada com o
## comprimento dado, na elevação e no azimute (graus) indicados, a pipa virada
## para o pipeiro. Com with_pilot, a mão começa na posição de descanso do braço.
## pre_tension (N) encurta a linha no lançamento para ela já sair esticada.
static func create_flight(p_wind: WindField, definition: KiteDefinition, line_length := 30.0,
		elevation_deg := 30.0, azimuth_deg := 0.0, p_substeps := 4, with_pilot := false,
		pre_tension := 0.0) -> SimWorld:
	var w := SimWorld.new()
	w.wind = p_wind
	w.substeps = p_substeps
	w.add_flyer(definition, Vector3.ZERO, line_length, elevation_deg, azimuth_deg, with_pilot, pre_tension)
	return w


## Acrescenta um pipeiro em `ground_position` (o chão onde ele está) e devolve-o.
func add_flyer(definition: KiteDefinition, ground_position: Vector3, line_length := 30.0,
		elevation_deg := 30.0, azimuth_deg := 0.0, with_pilot := false, pre_tension := 0.0) -> Flyer:
	var f := Flyer.new()
	f.id = flyers.size()
	f.kite = KiteBody.new(definition)
	if with_pilot:
		f.pilot = Pilot.new()
		f.pilot.base = ground_position
		f.pilot.hand_position += ground_position
		f.hand_position = f.pilot.hand_position
	else:
		f.hand_position = ground_position + Vector3(0.0, 1.2, 0.0)

	var e := deg_to_rad(elevation_deg)
	var az := deg_to_rad(azimuth_deg)
	var dir := Vector3(cos(e) * sin(az), sin(e), -cos(e) * cos(az))
	var bridle := f.hand_position + dir * line_length
	var rot := Quaternion(Vector3.UP, -az) * Quaternion(Vector3.RIGHT, -e)
	f.kite.reset_pose(bridle - rot * definition.tow_point, rot)

	# D-088: linha curta (5 m da mão) com segmentos de tamanho normal — os
	# curtinhos ficavam perto do cabresto e faziam o "V" lá em cima
	var segments := clampi(ceili(line_length / TARGET_SEGMENT_LENGTH), 4, 80)
	f.line = ParticleChain.new(ParticleChain.Kind.LINE, f.hand_position, bridle, segments,
		LINE_MASS_PER_METER * line_length, 1.0 / LINE_STIFFNESS, LINE_DIAMETER, LINE_DRAG_COEFFICIENT)
	f.line.inv_mass[0] = 0.0  # presa na mão
	# D-088: linha curta (largada da mão, 5 m) nasce com segmentos curtos para
	# ter o mínimo de pontos, mas a que a carretilha solta depois tem o tamanho
	# normal. Antes saía com 0,6 m e a linha no alto tinha o dobro de pontos:
	# mais barriga, "V" perto do cabresto e física mais pesada.
	f.line.rest_length = maxf(f.line.rest_length, TARGET_SEGMENT_LENGTH)
	if pre_tension > 0.0:
		f.line.scale_rest(1.0 - pre_tension / LINE_STIFFNESS)

	if definition.tail_enabled:
		var ta := f.kite.world_point(definition.tail_attach)
		f.tail = ParticleChain.new(ParticleChain.Kind.TAIL, ta, ta + Vector3(0.0, -definition.tail_length, 0.0),
			definition.tail_segments, definition.tail_mass, 1.0 / TAIL_STIFFNESS,
			definition.tail_width, definition.tail_drag_coefficient)
		f.tail.arrasto_ao_longo = definition.tail_arrasto_ao_longo
		# D-151: rabiola comprida (a de 25 m, saindo da mão a 7 m do chão)
		# nascia reta para baixo, atravessando a laje e o chão: as colisões a
		# empurravam para fora de uma vez e a física explodia (o jogo travava).
		# Agora ela nasce pendurada até perto do chão e o resto estendido no ar,
		# para o lado do vento (para fora da laje), e cai sozinha.
		var queda := maxf(ta.y - ground_position.y - 1.0, 0.5)
		if definition.tail_length > queda:
			var fora := Vector3(dir.x, 0.0, dir.z)
			fora = fora.normalized() if fora.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
			var passo_r := definition.tail_length / float(definition.tail_segments)
			for k in f.tail.size():
				var s_r := passo_r * k
				var p_r := ta + Vector3(0.0, -minf(s_r, queda * 0.5), 0.0) + fora * maxf(s_r - queda * 0.5, 0.0)
				f.tail.pos[k] = p_r
				f.tail.prev[k] = p_r
	flyers.append(f)
	return f


## Linha presa entre dois pontos fixos (um fio entre postes, uma linha de outra
## pipa enroscada num obstáculo). Colide com as linhas e rabiolas dos
## pipeiros, pode ser desgastada e romper. Devolve a cadeia criada.
func add_fixed_line(a: Vector3, b: Vector3, segments := 24) -> ParticleChain:
	var c := ParticleChain.new(ParticleChain.Kind.LINE, a, b, segments,
		LINE_MASS_PER_METER * a.distance_to(b), 1.0 / LINE_STIFFNESS, LINE_DIAMETER, LINE_DRAG_COEFFICIENT)
	c.inv_mass[0] = 0.0
	c.inv_mass[segments] = 0.0
	loose_chains.append(c)
	return c


## Tira um pipeiro do mundo (por exemplo, uma avoada já aparada ou perdida).
## Os índices (id) dos outros são renumerados.
func remove_flyer(f: Flyer) -> void:
	combat.forget(f)
	flyers.erase(f)
	for i in flyers.size():
		(flyers[i] as Flyer).id = i


func step(dt: float) -> void:
	var h := dt / substeps
	# D-196: onde cada linha estava no começo do passo, para o fio (só se há
	# fios): a linha que atravessou o fio em qualquer subpasso volta para o lado
	# de antes e enrosca nele
	if obstacles != null and not obstacles.fios.is_empty() and substeps > 1:
		for f in flyers:
			for c in (f as Flyer).chains():
				(c as ParticleChain).ini_passo = (c as ParticleChain).pos.duplicate()
		for c in loose_chains:
			(c as ParticleChain).ini_passo = (c as ParticleChain).pos.duplicate()
	for i in substeps:
		_ultimo_subpasso = i == substeps - 1
		ParticleChain.reusar_vento = leve and i > 0
		combat.reusar_pares = leve and i > 0
		combat._leve_proximo = leve
		_substep(h)
		time += h
	ParticleChain.reusar_vento = false
	combat.reusar_pares = false


## D-086: modo leve do jogo — o vento nas linhas e a lista de pares de
## segmentos que podem se tocar são calculados no 1º subpasso de cada passo e
## reaproveitados nos outros (1/60 s: o vento quase não muda; a lista é feita
## com folga de 0,5 m e o contato em si continua exato). Os testes de física
## rodam sem isso (trajetória de referência intacta).
var leve := false


## D-082: os obstáculos (casas, postes, árvores) são resolvidos no último
## subpasso de cada passo: num passo (8 ms) quase nada entra neles, e era 1/3
## do tempo da física.
var _ultimo_subpasso := true


## D-082: medição de onde vai o tempo da física (liga só em teste).
var medir := false
var perfil := {}


func _marca(nome: String, t0: int) -> int:
	var t := Time.get_ticks_usec()
	perfil[nome] = int(perfil.get(nome, 0)) + (t - t0)
	return t


## D-142: as contas de cada pipa (forças, linha, chão, obstáculos) não mexem
## em nada das outras: com `paralelo`, cada pipa vai para um núcleo do
## processador (WorkerThreadPool). As contas são as mesmas, na mesma ordem
## dentro de cada pipa — o resultado é idêntico; só termina mais cedo. O
## contato entre linhas (que mexe em duas pipas) continua num núcleo só.
var paralelo := false
var _ph := 0.0
var _pt := 0.0
var _pobs := false


func _em_paralelo(tarefa: Callable) -> void:
	var id := WorkerThreadPool.add_group_task(tarefa, flyers.size(), -1, true, "física")
	WorkerThreadPool.wait_for_group_task_completion(id)


func _par_inicio(i: int) -> void:
	(flyers[i] as Flyer).begin_substep(wind, _pt, _ph)


func _par_restricoes(i: int) -> void:
	(flyers[i] as Flyer).solve_internal(_ph)


func _par_chao(i: int) -> void:
	var f: Flyer = flyers[i]
	f.solve_ground(terreno)
	if _pobs:
		f.solve_obstacles(obstacles)


func _par_fim(i: int) -> void:
	(flyers[i] as Flyer).end_substep(_ph)


func _substep(h: float) -> void:
	var t := time
	var m := Time.get_ticks_usec() if medir else 0
	var par := paralelo and flyers.size() >= 3
	_ph = h
	_pt = t
	_pobs = obstacles != null and _ultimo_subpasso and not obstacles.vazio()
	if par:
		# D-330: o vento guarda as contas do instante (_arg, _arg_t) para todos;
		# feitas aqui, no núcleo principal, os núcleos da física só leem (antes
		# dois núcleos podiam escrever ao mesmo tempo: o jogo travou uma vez no
		# teste do CI). O resultado é o mesmo.
		wind.sample(Vector3.ZERO, t)
		_em_paralelo(_par_inicio)
	else:
		for f in flyers:
			(f as Flyer).begin_substep(wind, t, h)
	for c in loose_chains:
		(c as ParticleChain).compute_forces(wind, t)
		(c as ParticleChain).integrate(h)
	if medir:
		m = _marca("forças e integração", m)
	if par:
		_em_paralelo(_par_restricoes)
	else:
		for f in flyers:
			(f as Flyer).solve_internal(h)
	for c in loose_chains:
		# D-245: linhas soltas e presas em dois pontos também inteiras de uma vez
		var lc := c as ParticleChain
		if lc.kind == ParticleChain.Kind.LINE and Flyer.passadas_diretas > 0:
			lc.solve_direct(h)
		else:
			lc.solve_segments(h)
	if medir:
		m = _marca("restrições (linha, pipa)", m)
	combat.solve(flyers, loose_chains, h)
	if medir:
		m = _marca("contato entre linhas", m)
	if par:
		_em_paralelo(_par_chao)
	else:
		for f in flyers:
			(f as Flyer).solve_ground(terreno)
	for c in loose_chains:
		(c as ParticleChain).solve_ground(terreno)
	if _pobs:
		if not par:
			for f in flyers:
				(f as Flyer).solve_obstacles(obstacles)
		for c in loose_chains:
			(c as ParticleChain).solve_obstacles(obstacles)
	if medir:
		m = _marca("chão e obstáculos", m)
	if par:
		_em_paralelo(_par_fim)
	else:
		for f in flyers:
			(f as Flyer).end_substep(h)
	for c in loose_chains:
		(c as ParticleChain).update_velocities(h)
	combat.check_breaks(flyers, loose_chains)
	combat.check_snags(flyers)
	if medir:
		m = _marca("fim (velocidades, enrosco)", m)


# ---------------- medidas (primeiro pipeiro) ----------------

func bridle_position() -> Vector3:
	return flyers[0].bridle_position()


## Ângulo do cabresto acima da horizontal, visto da mão (graus).
func elevation_deg() -> float:
	return flyers[0].elevation_deg()


## Desvio lateral da pipa em relação à direção do vento (m).
func lateral_offset() -> float:
	var side := wind.direction.normalized().cross(Vector3.UP).normalized()
	return (kite.position - hand_position).dot(side)


## Comprimento atual da linha dividido pelo comprimento de repouso.
func line_stretch() -> float:
	return line.current_length() / line.rest_total()


## Comprimento de linha solto (m), o que a carretilha controla.
func line_length() -> float:
	return flyers[0].line_length()


## Dispara um comando de impulso (puxão, arrancão, desbicar) no primeiro pipeiro.
func trigger(impulse: Pilot.Impulse) -> void:
	if pilot != null:
		pilot.trigger(impulse, time)


func is_finite_state() -> bool:
	for f in flyers:
		var k: KiteBody = (f as Flyer).kite
		if not (k.position.is_finite() and k.velocity.is_finite() and k.rotation.is_finite()):
			return false
	return true
