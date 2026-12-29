class_name Flyer
extends RefCounted
## Um pipeiro com a sua pipa: mão, carretilha, linha, pipa e rabiola.
## O SimWorld tem uma lista de Flyers e cuida do vento, do chão e do contato
## entre as linhas de pipeiros diferentes.

const GROUND_KITE_DAMPING := 0.9  ## atrito simples da pipa encostada no chão

var id := 0
## Marca livre para o jogo (por exemplo, o índice do jogador dono da pipa).
var tag := -1
## D-302: time no Campeonato (-1 = sem time). As linhas e as rabiolas de quem
## está em voo no mesmo time não se encostam (passam uma pela outra): parceiro
## não corta parceiro.
var equipe := -1
var kite: KiteBody
var line: ParticleChain          ## linha presa à mão; depois de cortada, o pedaço que ficou na mão
var tail: ParticleChain          ## null se a pipa estiver sem rabiola
var hand_position := Vector3(0.0, 1.2, 0.0)
var pilot: Pilot                 ## null = mão fixa
var input := PilotInput.new()
## Se a linha foi cortada: a pipa está "avoada", presa só ao pedaço solto.
var cut := false
var trailing_line: ParticleChain  ## pedaço de linha que ficou preso à pipa depois do corte
var line_kind := -1   ## D-283: qual linha do catálogo (o jogo marca; a física não usa)

## Aparagem ("manda busca").
var caught_by: Flyer      ## quem enroscou esta pipa avoada (null = livre)
var caught_by_tail := false   ## enroscada pela rabiola (vem rodando, D-053)
var captured := false     ## a avoada chegou na mão de quem aparou
## D-327: a avoada está presa na marimba (ou vindo por ela): é puxada como a
## aparada (rebocada), não como a que cai solta. Antes ficava com o modo de
## cair solta (balanço da esteira, giro livre) e, puxada pela linha da
## marimba, "criava vida": revirava no vento sozinha.
var rebocada := false
var lost := false         ## a avoada caiu no chão sem ninguém aparar
var holding := 0          ## quantas avoadas estão enroscadas na linha deste pipeiro
## D-347: s em que a pipa ainda está protegida (acabou de subir): ninguém
## corta a linha nem fatia a rabiola dela, e ela também não corta ninguém
var protecao := 0.0
var catches := 0          ## pipas aparadas por este pipeiro

## Tensão da linha no cabresto (N), medida no último subpasso.
var tension := 0.0
## Direção da força da linha sobre a pipa (unitária).
var tension_direction := Vector3.ZERO
var kite_on_ground := false
var _arrasto_linha := -1.0     ## D-258: freio do ar da linha sem o giro
var _arrasto_rabiola := 1.0
var _giro_suave := 0.0         ## D-258: 0 = sem giro, 1 = girando (puxando)
const GIRO_LINHA_ARRASTO := 0.3    ## D-258: fração do freio do ar da linha girando
const GIRO_RABIOLA_ARRASTO := 0.4  ## D-258: e da rabiola
## D-199: a esteira de redemoinhos balança a avoada (os testes de mecânica
## do aparo, que dependem de um caminho exato, desligam).
var esteira := true
## D-206: rabiola saindo embolada da mão (1 = esticada). Abaixo de 1, os
## pedaços da rabiola estão encolhidos e vão crescendo até o tamanho certo em
## RABIOLA_DESENROLA s: a rabiola desembola no ar até esticar.
var rabiola_solta := 1.0
const RABIOLA_DESENROLA := 2.5
var kite_snagged := 0.0   ## D-079: 0 solta · 1 agarrada (copa de árvore)
## Quão rápido a linha está correndo na mão (m/s): dando ou puxando linha.
## É o que decide o relo (D-027).
var line_rate := 0.0
## Segundos desde que a linha foi cortada (avoada recém-cortada não decepa).
var cut_age := 0.0
## Maior tensão recente (N), caindo devagar: diz se houve pressão antes de soltar.
var tension_memo := 0.0
## D-162: força normal da linha (média de ~3 s): a largada conta a puxada em
## relação a ela (com vento fraco a puxada não passa de 8 N)
var tension_media := 0.0
## Segundos desde o último tenteio (para o relô: o tenteio serra a linha).
var tenteio_age := 99.0
var pull_age := 99.0     ## s desde a última puxada forte
var lunges := 0          ## quantas largadas (coices) deu
var _was_giving := false

var _attach_dl := 0.0


## Linha que está presa ao cabresto neste momento (a da mão ou o pedaço solto).
func kite_line() -> ParticleChain:
	return trailing_line if cut else line


## Todas as cadeias deste pipeiro que participam do contato entre linhas.
func chains() -> Array:
	var out: Array = []
	if line != null:
		out.append(line)
	if trailing_line != null:
		out.append(trailing_line)
	if tail != null and not kite.definition.tail_hidden:
		out.append(tail)
	return out


## D-202: as cadeias que a física simula (força, integração, chão,
## velocidades). Inclui o estabilizador invisível das pipas "sem rabiola":
## antes ele só era preso e esticado (solve_internal), mas não recebia
## gravidade, vento nem velocidade — um pedaço parado que torcia a pipa e a
## fazia capotar (o "furacão"). Ele continua fora do contato e dos obstáculos
## (não aparece nem enrosca).
func chains_fisica() -> Array:
	var out := chains()
	if tail != null and kite.definition.tail_hidden:
		out.append(tail)
	return out


func bridle_position() -> Vector3:
	return kite.world_point(kite.definition.tow_point)


# ---------------- subpasso ----------------

## D-247: escala do vento que a pipa AVOADA sente (1 = o vento real). No
## jogo o vento é forte (11 a 12 m/s) e o Lucas quer a avoada mais lenta que
## a pipa de quem manda linha atrás dela, para dar para aparar: 0,45.
var vento_avoada := 1.0
var _vento_avo: WindField
var _vento_de: WindField
## D-348: a avoada que você pegou pela linha (marimba ou mão) voava sentindo
## o vento de avoada (`vento_avoada`); na sua mão ela passava a sentir o vento
## inteiro de uma vez (de ~4 para ~10 m/s num passo) e revirava. 0..1: quanto
## do caminho até o vento inteiro ela já fez (1 = normal).
var vento_volta := 1.0
const VENTO_VOLTA_S := 2.0   ## s para voltar ao vento inteiro


func begin_substep(wind: WindField, t: float, h: float) -> void:
	if protecao > 0.0:
		protecao = maxf(protecao - h, 0.0)
	var esc_v := vento_avoada if cut else 1.0
	if not cut and vento_volta < 1.0:
		vento_volta = minf(1.0, vento_volta + h / VENTO_VOLTA_S)
		esc_v = snappedf(lerpf(vento_avoada, 1.0, smoothstep(0.0, 1.0, vento_volta)), 0.02)
	if esc_v != 1.0:
		if _vento_de != wind or _vento_avo == null or _vento_avo.escala != esc_v:
			_vento_avo = wind.escalado(esc_v)
			_vento_de = wind
		_vento_avo.speed = wind.speed
		_vento_avo.direction = wind.direction
		wind = _vento_avo
	var k := kite
	var d := k.definition
	if pilot != null and not cut and line != null:
		var dir := (bridle_position() - pilot.shoulder_position()).normalized()
		var total := line.rest_total()
		# D-274: linha muito comprida: pedaços novos de 2,5 m (volta a 1,25 m
		# abaixo de 200 m)
		line.segmento_para(total)
		var delta := pilot.update(h, t, input, dir, tension, total)
		line_rate = absf(delta) / h + absf(pilot.arm_velocity) * 0.5
		if delta != 0.0:
			line.change_length(delta)
		hand_position = pilot.hand_position
	# Giro de dois estados (D-028): mandando linha com a mão gira; puxando trava.
	if cut or pilot == null:
		k.spin_mode = KiteBody.SpinMode.SPIN_FREE
	elif pilot.is_desbicando(t):
		k.spin_mode = KiteBody.SpinMode.SPIN_KICK
	elif input.haul_speed > 0.1 or input.pull > 0.05 or pilot.is_pulling(t):
		k.spin_mode = KiteBody.SpinMode.SPIN_LOCK
	elif input.haul_speed < -0.1:
		k.spin_mode = KiteBody.SpinMode.SPIN_GIVE
	else:
		k.spin_mode = KiteBody.SpinMode.SPIN_FREE
	k.aparando = not cut and holding > 0   # D-349
	k.towed = cut and (caught_by != null or rebocada)
	k.towed_tail = k.towed and caught_by_tail
	k.slack_spin = not cut and (input.slack > 0.1 or input.free_spool)
	k.drifting = cut and caught_by == null and not lost and not rebocada
	# D-199: a esteira que balança a avoada só no ar livre: encostada numa
	# linha (sendo aparada, embolando) o escoamento é outro e quem manda é o
	# contato
	# no chão ou encostada num telhado/árvore também não (sem vento livre)
	k.esteira_livre = esteira and not kite_on_ground and kite_snagged <= 0.0
	if k.drifting:
		for c in chains():
			var ch := c as ParticleChain
			if ch.contato_resta > 0.0:
				ch.contato_resta -= h
				k.esteira_livre = false
	elif line != null and line.contato_resta > 0.0:
		line.contato_resta -= h   # D-206: a sua linha também (o jogo vibra no atrito)
	if rabiola_solta < 1.0 and tail != null and tail.rest.size() > 0:
		rabiola_solta = minf(1.0, rabiola_solta + h / RABIOLA_DESENROLA)
		var cheio := d.tail_length / float(tail.rest.size())
		var r := cheio * lerpf(0.15, 1.0, smoothstep(0.0, 1.0, rabiola_solta))
		for i in tail.rest.size():
			tail.rest[i] = r
		tail.rest_length = r
	k.give_speed = maxf(0.0, -input.haul_speed)
	k.pull_speed = maxf(0.0, input.haul_speed) if not cut else 0.0
	# Tenteio (D-037): o toque leva uma puxadinha; logo depois do pulo do bico
	# a pipa já sai andando para onde ele aponta.
	if not cut and tenteio_age > 0.04 and tenteio_age < 0.25:
		k.pull_speed = maxf(k.pull_speed, 1.5)   # puxadinha curta (D-042, D-054)
	k.line_dir = (k.position - hand_position).normalized() if not cut else Vector3.UP
	# Largada (D-042): puxou forte e logo em seguida mandou linha: coice.
	if not cut and input.haul_speed > 2.5:
		pull_age = 0.0
	else:
		pull_age += h
	if not cut and k.spin_mode == KiteBody.SpinMode.SPIN_GIVE and not _was_giving and pull_age < 0.5:
		k.lunge = KiteBody.LUNGE_TIME
		lunges += 1
	_was_giving = k.spin_mode == KiteBody.SpinMode.SPIN_GIVE
	k.pull_taut = tension > 1.0
	k.com_embolo = holding > 0   # D-285
	# D-257: o bico só guarda o ângulo com o céu com a pipa voando livre (no
	# chão, num telhado ou presa na copa ela tem de poder virar para subir)
	k.voando_livre = not kite_on_ground and kite_snagged <= 0.0
	# D-258: giro de 360°: puxando com a pipa voando, a linha e a rabiola
	# cortam o ar com menos freio (senão a linha comprida, arrastada de lado,
	# segura a pipa pela ponta e ela não passa da lateral)
	if k.definition.giro_livre and line != null:
		if _arrasto_linha < 0.0:
			_arrasto_linha = line.drag_coefficient
			_arrasto_rabiola = tail.drag_coefficient if tail != null else 1.0
		# encostada na linha de alguém (até 1 s depois), sem giro: o relô e
		# o embolo são com a física de sempre, e a linha girando rápido
		# atravessava a do outro (test_puxada_forte_d197)
		k.giro_permitido = not cut and line.contato_resta <= 0.0
		# D-346: o tenteio pega velocidade aos poucos só longe da linha dos
		# outros (no relô a física do bico é a de sempre: a disputa não muda)
		k.tenteio_suave = k.giro_permitido
		var girando := k.giro_permitido and k.voando_livre and k.pull_taut and k.pull_speed > 0.1 \
				and k.spin_mode == KiteBody.SpinMode.SPIN_LOCK
		_giro_suave = move_toward(_giro_suave, 1.0 if girando else 0.0, h * 3.0)
		line.drag_coefficient = _arrasto_linha * lerpf(1.0, GIRO_LINHA_ARRASTO, _giro_suave)
		if tail != null:
			tail.drag_coefficient = _arrasto_rabiola * lerpf(1.0, GIRO_RABIOLA_ARRASTO, _giro_suave)
	# Sentido do giro do desbico, para o bico ir para o lado pedido no céu.
	if k.spin_mode == KiteBody.SpinMode.SPIN_KICK:
		var n := k.rotation * Vector3(0.0, 0.0, 1.0)
		var linha := (k.position - hand_position).normalized()
		var cima := (Vector3.UP - linha * Vector3.UP.dot(linha)).normalized()
		var direita := linha.cross(cima).normalized()
		var bico := k.rotation * Vector3.UP
		var s := signf(n.cross(bico).dot(direita))
		k.kick_sign = input.kick_side * (s if s != 0.0 else 1.0)
		if input.kick_spin != 0.0:
			k.kick_sign = signf(input.kick_spin)   # volta: continua no mesmo sentido (D-039)
		k.kick_scale = input.kick_scale
		k.kick_base_shift = input.kick_base_shift
	# Memória da pressão: para a largada (puxa, e solta de uma vez no relô).
	tension_memo = maxf(tension, tension_memo - 6.0 * h)
	tension_media = lerpf(tension_media, tension, 1.0 - exp(-h / 3.0)) if tension_media > 0.0 else tension
	tenteio_age = 0.0 if k.spin_mode == KiteBody.SpinMode.SPIN_KICK else tenteio_age + h
	k.since_kick = tenteio_age
	if cut:
		cut_age += h
	k.update_flex(tension if not cut else 0.0, h)
	k.compute_aero(wind, t)
	k.integrate(h)
	for c in chains_fisica():
		c.compute_forces(wind, t)
		c.integrate(h)
	if line != null:
		line.pos[0] = hand_position


## Restrições internas: segmentos, alcance, cabresto, rabiola.
## D-086: `extra_sweeps` passadas completas a mais (linha, alcance, cabresto e
## rabiola) em cada subpasso. Com subpassos maiores (o jogo usa menos) a linha
## ficava com barriga e "V" perto do cabresto — medido em tests/unit/
## test_barriga.gd contra a referência de 1/480 s. Com 0 é a física de sempre.
var extra_sweeps := 0
## D-245: depois da 1ª passada (uma restrição por vez, como sempre), até
## `passadas_diretas` passadas resolvem a linha inteira de uma vez
## (ParticleChain.solve_direct): sem a barriga a mais do cálculo (4,4% → 1,5%
## com 6 passadas), com a mesma tensão e a mesma altura da pipa. A 1ª passada
## continua a antiga: com todas diretas, na puxada rápida e forte de quem tem
## só 1 passada, as linhas se atravessavam (test_puxada_forte_d197: 5 em 10).
## 0 = como antes.
static var passadas_diretas := 1000


func solve_internal(h: float) -> void:
	var d := kite.definition
	var soma := 0.0
	for k in extra_sweeps + 1:
		if line != null:
			line.pos[0] = hand_position
			if k >= 1 and k <= passadas_diretas:
				line.solve_direct(h)
			else:
				line.solve_segments(h)
			line.solve_max_reach()
			if not cut:
				_attach(line, line.size() - 1, d.tow_point)
				soma += absf(_attach_dl)
		if cut and trailing_line != null:
			if k >= 1 and k <= passadas_diretas:
				trailing_line.solve_direct(h)
			else:
				trailing_line.solve_segments(h)
			_attach(trailing_line, trailing_line.size() - 1, d.tow_point)
			soma += absf(_attach_dl)
		if tail != null:
			_attach(tail, 0, d.tail_attach)
			tail.solve_segments(h)
	if line != null and not cut or cut and trailing_line != null:
		tension = soma / (h * h)


func solve_ground(terreno: Terreno = null) -> void:
	for c in chains_fisica():
		c.solve_ground(terreno)
	kite_on_ground = false
	for c in kite.definition.corners:
		var wp := kite.world_point(c)
		if terreno != null:
			# D-152: encosta do morro: empurra para fora pela normal do chão
			var g := terreno.altura(wp.x, wp.z)
			if wp.y < g:
				var n := terreno.normal(wp.x, wp.z)
				_push_kite(c, n, (g - wp.y) * n.y)
				kite_on_ground = true
			continue
		if wp.y < 0.0:
			_push_kite(c, Vector3.UP, -wp.y)
			kite_on_ground = true


## D-079: linha, rabiola e pipa contra os obstáculos do cenário. A pipa é
## empurrada para fora pelos 4 pontos da armação; numa copa de árvore (atrito
## baixo) ela agarra: quase para, até ser puxada com força.
##
## D-196: a pipa atravessava casas, postes, fios e árvores. Agora: (1) além das
## 4 pontas, o meio da pipa e o meio de cada lado (um poste ou fio no meio do
## papel também bate); (2) no tamanho em que ela é desenhada (30% maior em
## volta do cabresto, D-176); (3) entre uma conferência e a outra, o caminho
## é conferido em pedaços de 10 cm: a pipa rápida não pula mais um poste ou
## fio fino — para no último ponto livre antes de entrar.
const COLISAO_ESCALA := 1.3      ## igual a KiteView.ESCALA_DESENHO (o desenho)
const ENCOSTO_V_MAX := 20.0      ## D-260: m/s, o máximo encostada (chão, casa, árvore)
const ENCOSTO_W_MAX := 25.0      ## D-260: rad/s, o giro máximo encostada
var _encostou := false            ## D-260: encostou num obstáculo neste subpasso
const COLISAO_PASSO := 0.1       ## m: pedaço do caminho conferido
var _obs_prev := Vector3.INF
var _pontos_colisao := PackedVector3Array()


func _pontos_da_pipa() -> PackedVector3Array:
	if _pontos_colisao.is_empty():
		var cs := kite.definition.corners
		var tow := kite.definition.tow_point
		var meio := Vector3.ZERO
		for c in cs:
			meio += c
		meio /= maxf(cs.size(), 1)
		var base := PackedVector3Array(cs)
		base.append(meio)
		if cs.size() == 4:
			# pontas: topo, base, esquerda, direita -> o meio de cada lado
			for par in [[0, 2], [0, 3], [1, 2], [1, 3]]:
				base.append((cs[par[0]] + cs[par[1]]) * 0.5)
		for p in base:
			_pontos_colisao.append(tow + (p - tow) * COLISAO_ESCALA)
	return _pontos_colisao


## D-197: o raio da pipa para a conferência dos obstáculos (o ponto dela
## mais longe do centro, na escala do desenho), guardado.
var _raio_col := -1.0


func _raio_colisao() -> float:
	if _raio_col < 0.0:
		for p in _pontos_da_pipa():
			_raio_col = maxf(_raio_col, (p as Vector3).length())
		_raio_col += 0.05
	return _raio_col


func solve_obstacles(obs: Obstacles) -> void:
	for c in chains():
		c.solve_obstacles(obs)
	kite_snagged = 0.0
	_encostou = false
	var atual := kite.position
	# D-197: a pipa (com o caminho) passa acima de tudo o que há embaixo
	# dela? Então nenhum ponto encosta: pula a conferência (mesmo resultado,
	# bem mais leve — a conta da varredura pesava no celular)
	var de := _obs_prev if _obs_prev.is_finite() and atual.distance_squared_to(_obs_prev) < 25.0 else atual
	var raio := _raio_colisao()
	var mn := atual.min(de) - Vector3(raio, raio, raio)
	if mn.y > obs.altura_max or mn.y > obs.topo_regiao(mn, atual.max(de) + Vector3(raio, raio, raio)):
		_obs_prev = atual
		return
	var pts := _pontos_da_pipa()
	# o caminho desde a última conferência
	if _obs_prev.is_finite():
		var mov := atual - _obs_prev
		var dist := mov.length()
		if dist > COLISAO_PASSO and dist < 5.0 and minf(_obs_prev.y, atual.y) - 1.5 < obs.altura_max:
			var n := ceili(dist / COLISAO_PASSO)
			var bateu := -1
			for k in range(1, n):
				var centro := _obs_prev + mov * (float(k) / n)
				for p in pts:
					var wp := centro + kite.rotation * p
					if wp.y <= obs.altura_max and not obs.contato(wp).is_empty():
						bateu = k
						break
				if bateu >= 0:
					break
			if bateu >= 0:
				var livre := _obs_prev + mov * (float(bateu - 1) / n)
				# D-260: volta para onde estava livre e para ali (sem quicar).
				# Antes a volta virava velocidade: 0,45 m num subpasso eram
				# 90 m/s para trás, a conta explodia e a pipa "arrebentava".
				kite.voltar_sem_quicar(livre - atual)
				_encostou = true
	for c in pts:
		var wp := kite.world_point(c)
		if wp.y > obs.altura_max:
			continue
		var ct := obs.contato(wp)
		if ct.is_empty():
			continue
		_push_kite(c, ct[0], float(ct[1]))
		kite_snagged = maxf(kite_snagged, 1.0 - float(ct[2]))
		_encostou = true
	_obs_prev = kite.position


func end_substep(h: float) -> void:
	for c in chains_fisica():
		c.update_velocities(h)
	kite.update_velocities(h)
	if kite_on_ground:
		kite.velocity = Vector3(kite.velocity.x * GROUND_KITE_DAMPING, kite.velocity.y, kite.velocity.z * GROUND_KITE_DAMPING)
		kite.angular_velocity *= GROUND_KITE_DAMPING
	if kite_snagged > 0.0:
		# encostada/agarrada: atrito do telhado ou da copa da árvore
		var fica := 1.0 - 0.6 * kite_snagged
		kite.velocity *= fica
		kite.angular_velocity *= fica
	if kite_on_ground or _encostou:
		# D-260: encostada no chão, numa casa ou numa árvore, a pipa não
		# rodopia nem dispara: o atrito do encosto segura. Antes, rolando no
		# chão ou batendo de quina numa parede, ela chegava a 190 rad/s e
		# 90 m/s num subpasso e a conta explodia (a pipa sumia).
		kite.velocity = kite.velocity.limit_length(ENCOSTO_V_MAX)
		kite.angular_velocity = kite.angular_velocity.limit_length(ENCOSTO_W_MAX)


## Prende a partícula idx da cadeia ao ponto local da pipa (comprimento zero,
## rígido). Guarda o multiplicador para medir a força.
func _attach(chain: ParticleChain, idx: int, local_point: Vector3) -> void:
	_attach_dl = 0.0
	var r := kite.world_offset(local_point)
	var bp := kite.position + r
	var dv := chain.pos[idx] - bp
	var dist := dv.length()
	if dist < 1e-9:
		return
	var n := dv / dist
	var wp := chain.inv_mass[idx]
	var wb := kite.generalized_inv_mass(r, n)
	var dl := -dist / (wp + wb)
	_attach_dl = dl
	if chain == line or chain == trailing_line:
		tension_direction = n
	chain.pos[idx] += n * (wp * dl)
	kite.apply_position_impulse(r, n * (-dl))


func _push_kite(local_point: Vector3, n: Vector3, depth: float) -> void:
	var r := kite.world_offset(local_point)
	var dl := depth / kite.generalized_inv_mass(r, n)
	kite.apply_position_impulse(r, n * dl)


## Corta a linha no segmento `segment`. O pedaço da mão continua com o pipeiro
## (ponta solta); o pedaço da pipa vira `trailing_line` e a pipa fica avoada.
func cut_line(segment: int, s := 0.5) -> void:
	if cut or line == null:
		return
	trailing_line = line.split(segment, s)
	# D-251: sem coice: os dois pedaços sem o estiramento guardado
	line.relaxar(true)
	trailing_line.relaxar(false)
	cut = true
	tension = 0.0
	if pilot != null:
		input.clear()


# ---------------- medidas ----------------

## Ângulo do cabresto acima da horizontal, visto da mão (graus).
func elevation_deg() -> float:
	var d := bridle_position() - hand_position
	return rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))


## Posição da pipa no céu vista pelo pipeiro: azimute (graus, + = direita de
## quem olha vento abaixo) e elevação (graus). Só o que dá para ver.
func sky_position_deg() -> Vector2:
	var d := bridle_position() - hand_position
	return Vector2(rad_to_deg(atan2(d.x, -d.z)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))


## Para onde o bico aponta no céu, visto do pipeiro: 0 = para cima,
## + = para a direita, ±180 = para baixo (graus).
func nose_angle_deg() -> float:
	var bico := kite.rotation * Vector3.UP
	var linha := (kite.position - hand_position).normalized()
	var cima := (Vector3.UP - linha * Vector3.UP.dot(linha)).normalized()
	var direita := linha.cross(cima).normalized()
	return rad_to_deg(atan2(bico.dot(direita), bico.dot(cima)))


func line_length() -> float:
	return line.rest_total() if line != null else 0.0



## D-317: multiplica o arrasto da rabiola (a de sempre, sem o giro).
func escalar_arrasto_rabiola(fator: float) -> void:
	if tail == null:
		return
	if _arrasto_rabiola >= 0.0 and _arrasto_linha >= 0.0:
		_arrasto_rabiola *= fator
	tail.drag_coefficient *= fator
