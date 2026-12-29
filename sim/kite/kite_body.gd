class_name KiteBody
extends RefCounted
## Corpo rígido da pipa (6 graus de liberdade) com aerodinâmica por painéis.
##
## Integração por posição (XPBD): a cada subpasso a pipa avança com as forças
## externas, as restrições (linha, rabiola, chão) corrigem posição e rotação,
## e as velocidades são recalculadas a partir do deslocamento.

const RHO := 1.2  ## densidade do ar, kg/m³
const GRAVITY := Vector3(0.0, -9.81, 0.0)

var definition: KiteDefinition

var position := Vector3.ZERO
var rotation := Quaternion.IDENTITY
var velocity := Vector3.ZERO
var angular_velocity := Vector3.ZERO  ## rad/s, no referencial do mundo
## Estado do giro (D-028): SPIN_FREE = física normal; SPIN_GIVE = mandando
## linha (gira direto); SPIN_LOCK = puxando (giro zerado).
enum SpinMode { SPIN_FREE, SPIN_GIVE, SPIN_LOCK, SPIN_KICK }
var spin_mode: SpinMode = SpinMode.SPIN_FREE
## Pipa avoada embolada na linha de alguém: rebocada com muito arrasto, sem girar.
var towed := false
## Rebocada pela RABIOLA (D-053): vem rodando em volta do próprio eixo.
var towed_tail := false
const TAIL_TOW_SPIN_DEG := 120.0   ## D-349: era 300 (o Lucas: "furacão, rodando muito rápido, que nem doida"); com 80 a aparada escapava do aparo (test_d304)
## Velocidade com que a linha está saindo (m/s) enquanto manda linha: o giro é
## proporcional a ela (D-032).
var give_speed := 0.0
## Pipa avoada solta (ninguém aparou ainda): desce devagar, dá tempo de aparar.
var drifting := false
## Avoada (D-038): quanto do vento age nela, e quanto o ar freia o andar e o
## giro dela (testes de ajuste usam static var).
static var AVOADA_AR := 0.14
static var AVOADA_FREIO := 3.5
static var AVOADA_FREIO_GIRO := 6.0
## D-199: a avoada balança de um lado para o outro (como a do vídeo que o
## Lucas mandou) — física de verdade: uma placa no vento solta redemoinhos
## alternados atrás dela (esteira de von Kármán), que empurram para um lado e
## depois para o outro, na frequência de Strouhal f = St·V/L (St ≈ 0,2). Força
## lateral com coeficiente oscilante (CL ~0,8) e um momento pequeno no plano
## da vela (CM ~0,04). A rabiola e o ar freiam: balança, não gira. Com a
## rabiola pendurada, os redemoinhos travam no balanço de pêndulo dela.
static var ESTEIRA_ST := 0.2
static var ESTEIRA_CL := 0.8
static var ESTEIRA_CM := 0.04
var _fase_esteira := 0.0
var esteira_livre := true   ## D-199: falso encostada numa linha
var _esteira_t := 0.0       ## s de esteira livre (o balanço cresce aos poucos)
## Desbico para o lado (D-034): sentido do pulo do bico (+1/-1, no eixo da normal).
var kick_sign := 1.0
var kick_scale := 1.0
## Puxada (D-034): velocidade da mão puxando e se a linha está esticada; dá
## "pressão" para a pipa ir longe para os lados (e até para trás).
var pull_speed := 0.0
var pull_taut := false
## Segundos desde o último tenteio: o vento só traz o bico de volta depois de
## uma pausa (D-036), para o tenteio mudar a direção de verdade.
var since_kick := 99.0
## D-346: rad/s² que o bico ganha no tenteio (acelerando) e perde (freando)
const TENTEIO_ACEL := 400.0
const TENTEIO_FREIO := 1.0e5   ## (freia na hora, como antes: para exato)
var tenteio_suave := false   ## D-346: longe da linha dos outros (o Flyer liga)
var _hold_ang := 0.0   ## ângulo do bico guardado no fim do tenteio (rad)
var _lock_ang := 0.0   ## D-257: ângulo do bico (em relação ao céu) quando começou a puxar
var _lock_prev := false
var giro_permitido := true   ## D-258: sem linha de outro encostada (o Flyer diz)
var aparando := false        ## D-349: com avoada enroscada na sua linha (o Flyer diz)
var voando_livre := true   ## D-257: fora do chão, de telhado e de copa (o Flyer diz)
var _segurou_ceu := false
var com_embolo := false   ## D-285: tem avoada embolada na linha (o Flyer diz)
var _giro_memo := 99.0   ## D-258: s desde a última puxada (giro de 360°)
var _h_giro := 0.0   ## D-257: o bico guardou o ângulo com o céu neste passo
var _lock_alt := 0.0   ## D-257: altura em que começou a puxar
var _lock_el := 0.0    ## D-258: seno da elevação da linha quando começou a puxar
var _comp_puxa := 0.0  ## D-257: quanto o bico mira para cima indo de lado (rad)
const GIRO_V := 6.0           ## D-258: m/s de base na direção do bico, puxando
const GIRO_V_PUXADA := 1.5    ## D-258: m/s a mais por m/s puxado (6 m/s → 15 m/s)
const GIRO_ACEL := 250.0      ## D-258: 1/s, quão rápido chega nessa velocidade
const GIRO_FORA_COS := 0.75   ## D-258: a sustentação começa com a linha a 41° do vento
const GIRO_FORA_FAIXA := 0.7  ## D-258: e é inteira a ~87°
const GIRO_ESTICA := 6.0      ## D-258: m/s² para fora, segurando a linha esticada
const GIRO_VENTO_REF := 10.0  ## D-258: m/s de vento em que o giro tem a velocidade cheia
const GIRO_FORCA_MAX := 16.0  ## D-258: N, teto do empurrão (mais que isso dava um "V" na linha perto do cabresto)
const GIRO_PRESSAO := 10.0    ## D-258: N; puxando, a pipa nunca puxa a linha menos que isso (perto da beira da janela o vento não puxa mais e a linha afrouxava)
const PLACA_AMORTECE := 1.0  ## D-285: coeficiente do arrasto de giro da placa (cambalhota, quadrático)
const PLACA_LIVRE := 2.0     ## D-285: rad/s de cambalhota sem o arrasto extra
const TETO_SEN0 := 0.87       ## D-281: seno de 60°: daqui para cima o teto da janela começa a segurar
const TETO_SEN1 := 0.97       ## D-281: seno de 76°: segura inteiro
const GIRO_SOLTA_S := 4.0     ## D-258: s em que a sustentação some depois de soltar
const PULL_HOLD_K := 6.0  ## D-257: 1/s, quão firme o bico guarda o ângulo puxando
const PULL_HOLD_MAX_DEG := 90.0  ## D-257: o mais rápido que o bico gira para guardar o ângulo (°/s)
const PULL_HOLD_ZENITE := 0.9  ## D-257: seno da elevação da linha acima do qual não guarda (64°)
const PULL_HOLD_BAIXO := 0.26  ## D-257: abaixo de 15° (rente ao chão) também não guarda
## Direção da linha (da mão para a pipa), informada pelo Flyer.
var line_dir := Vector3.UP
## Coice da largada (D-042): s restantes do empurrão para a frente.
var lunge := 0.0
const LUNGE_TIME := 0.45
const LUNGE_ACCEL := 40.0       ## m/s² no começo do coice
const LUNGE_KICK := 4.0         ## m/s de tranco na hora da largada
const MURCHA_MAX_DEG := 20.0    ## tenteio: um lado da pipa "murcha" (inclina)
var _tenteio_ativo := false ## o bico está seguindo o ângulo-alvo do tenteio
var _tenteio_base := 0.0    ## direção do bico quando o tenteio começou (rad)
var _give_dir := -1.0       ## sentido do giro mandando linha (escolhido no começo)
var _giving_prev := false
var _giro_cmd := 0.0            ## D-152: velocidade do giro comandada (giro firme)
var kick_base_shift := 0.0  ## graus que a direção anda neste toque (toque duplo)
## Linha frouxa de propósito (folga / carretilha solta, usado pelos bots): o
## vento faz a pipa girar, como mandando linha (D-058).
var slack_spin := false
var _kick_prev := false
## D-070: o Lucas escolheu que o bico FICA na direção escolhida: o toque
## simples só balança em volta dela. A volta para cima a cada toque (D-060,
## D-062) ficou desligada (true religa, para comparar no laboratório).
var tenteio_volta_cima := false
## D-076: tenteando com a direção para o lado, a pipa vai para o lado SEM
## afundar: o pipeiro mira o bico um pouco acima conforme ela cai (como quem
## tenteia de verdade), até 80°: segura a altura em que começou a ir de lado. É só onde o bico mira; quem move a pipa
## continua sendo o vento e a linha.
var segura_altura := true
var _comp_alt := 0.0
var _segurando_alt := false
var _alt_alvo := 0.0
var _ultima_volta := 0.0   ## quanto o último toque simples trouxe a direção para cima (rad)
const TENTEIO_VOLTA_DEG := 20.0
const TENTEIO_LONGE_DEG := 45.0    ## acima disso o toque desbica para cima (D-062)   ## cada toque simples traz a direção isso para cima (D-060)
const KICK_HOLD := 3.0 ## s: depois do último toque o bico fica onde parou (D-052)
var _spin_controlado := false
var _spin_alvo := 0.0
var _spin_teto := -1.0

var _prev_rotation := Quaternion.IDENTITY
# Deslocamento acumulado no subpasso. Guardado à parte porque Vector3 usa
# precisão simples: a 100 m de altura, (posição - posição anterior) perde
# precisão e a velocidade derivada dela acumula erro.
var _step_delta := Vector3.ZERO

# Últimos valores calculados, para depuração e testes.
var last_aero_force := Vector3.ZERO
var last_aero_torque := Vector3.ZERO
var last_aoa_deg := 0.0
var last_wind := Vector3.ZERO

## Diedro atual (rad) da vareta flexível. Estado da pipa, não da definição.
var dihedral := 0.0


func _init(p_definition: KiteDefinition) -> void:
	definition = p_definition
	dihedral = deg_to_rad(p_definition.dihedral_max_deg)


## 0 = vareta relaxada (linha frouxa), 1 = totalmente envergada.
func bow_factor() -> float:
	var d := definition
	if not d.flex_enabled:
		return 1.0
	var dmin := deg_to_rad(d.dihedral_min_deg)
	var dmax := deg_to_rad(d.dihedral_max_deg)
	return clampf((dihedral - dmin) / (dmax - dmin), 0.0, 1.0)


## A vareta enverga rápido quando a linha estica e relaxa mais devagar.
func update_flex(tension: float, h: float) -> void:
	var d := definition
	if not d.flex_enabled:
		return
	var dmin := deg_to_rad(d.dihedral_min_deg)
	var dmax := deg_to_rad(d.dihedral_max_deg)
	var alvo := dmin + (dmax - dmin) * minf(1.0, tension / d.flex_reference_tension)
	var tau := 0.03 if alvo > dihedral else 0.4
	dihedral += (alvo - dihedral) * minf(1.0, h / tau)


func world_point(local_point: Vector3) -> Vector3:
	return position + rotation * local_point


func world_offset(local_point: Vector3) -> Vector3:
	return rotation * local_point


func point_velocity(world_pos: Vector3) -> Vector3:
	return velocity + angular_velocity.cross(world_pos - position)


func inv_inertia_world(v: Vector3) -> Vector3:
	var l := rotation.inverse() * v
	var i := definition.inertia
	return rotation * Vector3(l.x / i.x, l.y / i.y, l.z / i.z)


func inertia_world(v: Vector3) -> Vector3:
	var l := rotation.inverse() * v
	var i := definition.inertia
	return rotation * Vector3(l.x * i.x, l.y * i.y, l.z * i.z)


## Massa inversa generalizada de um ponto do corpo (offset r) na direção n.
func generalized_inv_mass(r: Vector3, n: Vector3) -> float:
	var rn := r.cross(n)
	return 1.0 / definition.mass + rn.dot(inv_inertia_world(rn))


## D-260: corrige a posição (a pipa volta para onde estava livre) sem
## transformar a volta em velocidade: só tira o que ia para dentro do
## obstáculo, como num choque sem quique.
func voltar_sem_quicar(dx: Vector3) -> void:
	var d := dx.length()
	if d < 1e-9:
		return
	position += dx
	var n := dx / d
	var vn := velocity.dot(n)
	if vn < 0.0:
		velocity -= n * vn
	var sn := _step_delta.dot(n)
	if sn < 0.0:
		_step_delta -= n * sn


const V_MAX := 100.0   ## D-260: m/s
const W_MAX := 100.0   ## D-260: rad/s
const W_CALMA := 5.0   ## D-346: rad/s de capotar/empinar logo que sai da mão
var calma := 0.0       ## D-346: s em que ela ainda está se acomodando (saiu da mão)
## D-349: s depois de parar de puxar em que o arrasto de giro da placa (D-285)
## continua: soltando o PUXAR a trava some de uma vez e a pipa dava um tranco
## de capotar (até 800 °/s em 0,1 s, a "tábua" do vídeo do Lucas)
var _soltou := 0.0
const SOLTOU_S := 0.8
const SOLTOU_CALMA := 0.5
const REBOQUE_FREIO := 3.0     ## 1/s: o giro da avoada puxada pela linha cai
const REBOQUE_TETO := 120.0    ## °/s: no máximo


## Aplica uma correção de posição (impulso posicional P) no ponto de offset r.
func apply_position_impulse(r: Vector3, impulse: Vector3) -> void:
	var dx := impulse / definition.mass
	position += dx
	_step_delta += dx
	var dtheta := inv_inertia_world(r.cross(impulse))
	var dq := Quaternion(dtheta.x, dtheta.y, dtheta.z, 0.0) * rotation
	rotation = Quaternion(
		rotation.x + 0.5 * dq.x,
		rotation.y + 0.5 * dq.y,
		rotation.z + 0.5 * dq.z,
		rotation.w + 0.5 * dq.w
	).normalized()


## Calcula força e torque aerodinâmicos (em relação ao centro de massa).
## Placa plana por painel, com o centro de pressão avançando para o lado de
## onde vem o fluxo quando o ângulo de ataque é pequeno.
func compute_aero(wind: WindField, t: float) -> void:
	var force := Vector3.ZERO
	var torque := Vector3.ZERO
	var aoa_acc := 0.0
	var area_acc := 0.0
	var d := definition
	last_wind = wind.sample(position, t)
	var sin_dh := sin(dihedral)
	var cos_dh := cos(dihedral)
	for i in d.panel_areas.size():
		var r := rotation * d.panel_centers[i]
		var n_local := d.panel_normals[i]
		if d.flex_enabled:
			n_local = Vector3(d.panel_sides[i] * sin_dh, 0.0, cos_dh)
		var n := rotation * n_local
		var area := d.panel_areas[i]
		var va := wind.sample(position + r, t) - (velocity + angular_velocity.cross(r))
		var speed := va.length()
		if speed < 1e-6:
			continue
		var vn := va.dot(n)
		var sin_aoa := vn / speed
		var q := 0.5 * RHO * speed * speed
		# D-191: FlatPlate.normal_coefficient escrito aqui (as mesmas contas, sem a chamada)
		var s_a := absf(sin_aoa)
		var c_a := sqrt(maxf(0.0, 1.0 - s_a * s_a))
		var cn := FlatPlate.A_LIFT * s_a * c_a + FlatPlate.CN_90 * s_a * s_a
		var fn := n * (q * area * cn * (1.0 if vn >= 0.0 else -1.0))
		var vt := va - n * vn
		var vt_len := vt.length()
		var ft := Vector3.ZERO
		var shift := Vector3.ZERO
		if vt_len > 1e-6:
			ft = vt * (q * area * FlatPlate.CF / vt_len)
			shift = vt * (-0.25 * d.reference_chord * (1.0 - absf(sin_aoa)) / vt_len)
		var f := fn + ft
		force += f
		torque += (r + shift).cross(f)
		aoa_acc += rad_to_deg(asin(minf(1.0, absf(sin_aoa)))) * area
		area_acc += area
	torque += _spin_moments(wind, t)
	if d.side_force_coefficient > 0.0:
		# Contra a derrapagem: ar ao longo da envergadura empurra de volta.
		var x := rotation * Vector3(1.0, 0.0, 0.0)
		var vx := (last_wind - velocity).dot(x)
		force += x * (d.side_force_coefficient * 0.5 * RHO * d.total_area * absf(vx) * vx)
	last_aero_force = force
	last_aero_torque = torque
	last_aoa_deg = aoa_acc / area_acc if area_acc > 0.0 else 0.0


## Momentos em torno da normal (giro no plano da pipa). Modelo empírico com
## parâmetros por pipa: amortecimento das bordas, estabilidade direcional da
## vareta envergada e tendência de giro com a linha frouxa. Zero para pipas
## que não usam esses parâmetros (como a raia de laboratório).
func _spin_moments(wind: WindField, t: float) -> Vector3:
	var d := definition
	if d.spin_damping_quadratic == 0.0 and d.spin_damping_linear == 0.0 and d.bow_stability == 0.0 and d.spin_bias == 0.0:
		return Vector3.ZERO
	var n := rotation * Vector3(0.0, 0.0, 1.0)
	var area := d.total_area
	var va := last_wind - velocity
	var speed := va.length()
	var wn := angular_velocity.dot(n)
	var r := d.reference_chord * 0.5
	var tau := -(d.spin_damping_quadratic * 0.5 * RHO * area * r * r * r * absf(wn) * wn
		+ d.spin_damping_linear * 0.5 * RHO * maxf(speed, 1.0) * area * r * r * wn)
	var b := bow_factor()
	if d.bow_stability != 0.0 and speed > 0.5:
		var vt := va - n * va.dot(n)
		var vt_len := vt.length()
		if vt_len > 1e-3:
			var tail_dir := rotation * Vector3(0.0, -1.0, 0.0)
			var s_th := n.dot(tail_dir.cross(vt / vt_len))
			tau += d.bow_stability * b * 0.5 * RHO * speed * speed * area * d.reference_chord * s_th * (vt_len / speed)
	# D-058: o empurrão de giro só vale MANDANDO LINHA. Parada ou tenteando
	# com o bico para cima, a pipa não tende a rodar para lado nenhum: só roda
	# se o jogador levar o bico (toques duplos) ou mandar linha.
	if d.spin_bias != 0.0 and (not d.spin_bias_only_giving or spin_mode == SpinMode.SPIN_GIVE or slack_spin):
		var vw := last_wind.length()
		# o empurrão do vento segue o sentido do giro escolhido (D-055), não um
		# lado fixo
		tau += -_give_dir * d.spin_bias * (1.0 - b) * (1.0 - b) * 0.5 * RHO * vw * vw * area * d.reference_chord
	return n * tau


## Avança com as forças externas (aerodinâmica já calculada + gravidade).
func integrate(h: float) -> void:
	var m := definition.mass
	var ar := 0.3 if towed else (AVOADA_AR if drifting else 1.0)
	if lunge > 0.0:
		# Na largada a linha corre solta e a vela não segura o ar: o vento freia
		# pouco e a pipa dispara para a frente (D-045).
		ar *= 1.0 - 0.4 * lunge / LUNGE_TIME
	var f := last_aero_force * ar + GRAVITY * m
	if lunge >= LUNGE_TIME:
		# Largada: o tranco inicial (a pressão guardada solta de uma vez).
		velocity += lunge_dir() * LUNGE_KICK
	if lunge > 0.0:
		# Largada: a pipa dá um coice para a frente (para onde o bico aponta)
		# e vai embora levando linha — nunca de volta para a mão.
		f += lunge_dir() * (m * LUNGE_ACCEL * lunge / LUNGE_TIME)
		lunge = maxf(0.0, lunge - h)
	if definition.nose_drag_rate > 0.0 and spin_mode != SpinMode.SPIN_LOCK and lunge <= 0.0 and not towed and not drifting:
		# Sem puxar, a pipa não acelera sozinha para onde o bico aponta (D-054).
		var bico_n := rotation * Vector3.UP
		f -= bico_n * (m * definition.nose_drag_rate * velocity.dot(bico_n))
	if d_pull_assist() > 0.0 and pull_taut and pull_speed > 0.1:
		# Pressão da puxada: a pipa ganha velocidade na direção do bico.
		f += (rotation * Vector3.UP) * (d_pull_assist() * pull_speed)
	if definition.giro_livre and voando_livre and giro_permitido and not towed and not drifting and lunge <= 0.0:
		_h_giro = h
		f += _giro_livre(f, m)
	var tau_esteira := Vector3.ZERO
	if not (drifting and esteira_livre):
		_esteira_t = 0.0
	else:
		_esteira_t += h
	# o balanço cresce aos poucos (alguns ciclos até os redemoinhos travarem
	# no pêndulo da rabiola): nada no 1º segundo, inteiro aos 5 s
	var cresce := clampf((_esteira_t - 1.0) / 4.0, 0.0, 1.0)
	if cresce > 0.0 and ESTEIRA_CL > 0.0:
		var rel := last_wind - velocity
		var v := rel.length()
		if v > 0.3:
			var L := maxf(definition.reference_chord, 0.2)
			# os redemoinhos "travam" no balanço de pêndulo da pipa com a
			# rabiola pendurada (lock-in): f = √(g/ℓ)/2π, ℓ ≈ 1/4 da rabiola;
			# sem rabiola comprida, a frequência de Strouhal St·V/L
			var f_pend := sqrt(9.81 / maxf(0.25 * definition.tail_length, 0.5)) / TAU
			var f_st := ESTEIRA_ST * v / L
			var freq := minf(f_st, f_pend) if definition.tail_length >= 2.0 else f_st
			_fase_esteira = wrapf(_fase_esteira + TAU * freq * h, 0.0, TAU)
			var q := 0.5 * RHO * definition.total_area * v * v * cresce
			var dir := rel / v
			# empurra de lado: na horizontal (não sustenta a avoada) e
			# perpendicular ao vento relativo (não acelera nem freia contra ele)
			var lado := rotation * Vector3.RIGHT
			lado.y = 0.0
			var dir_h := Vector3(dir.x, 0.0, dir.z)
			if dir_h.length() > 1e-3:
				dir_h = dir_h.normalized()
				lado -= dir_h * lado.dot(dir_h)
			if lado.length() > 1e-3:
				f += lado.normalized() * (q * ESTEIRA_CL * sin(_fase_esteira))
			tau_esteira = (rotation * Vector3.BACK) * (q * L * ESTEIRA_CM * cos(_fase_esteira))
	velocity += f * (h / m)
	var iw := inertia_world(angular_velocity)
	angular_velocity += inv_inertia_world(last_aero_torque + tau_esteira - angular_velocity.cross(iw)) * h
	# (só puxando e sem linha de outro encostada: no relô o contato manda)
	var puxando_agora := spin_mode == SpinMode.SPIN_LOCK and pull_speed > 0.1
	if puxando_agora:
		# só depois do giro puxando (D-258): é ele que joga a pipa rápido e,
		# soltando, ela capotava; o resto do voo continua como sempre
		var no_giro := definition.giro_livre and giro_permitido and voando_livre and pull_taut
		_soltou = SOLTOU_S if no_giro else 0.0
	elif _soltou > 0.0:
		if _soltou >= SOLTOU_S and voando_livre and not towed and not drifting:
			calma = maxf(calma, SOLTOU_CALMA)   # acabou de soltar: acomoda (D-346)
		_soltou -= h
	if PLACA_AMORTECE > 0.0 and not drifting and puxando_agora and giro_permitido \
			and not towed and not com_embolo:
		# D-285: arrasto de giro da placa capotando (girando em torno de um eixo
		# no próprio plano, o papel bate de chapa no ar: momento ~ ρ·ω²·r³·área,
		# contra o giro). Faltava no modelo: com a linha quase frouxa, puxando
		# com o bico de lado, a pipa "treme e pula" (o bico ia e voltava a ~400°/s).
		# Só pesa em giros rápidos (quadrático); voo normal quase não muda.
		var r_p := definition.reference_chord * 0.5
		var q_p := PLACA_AMORTECE * 0.5 * RHO * definition.total_area * r_p * r_p * r_p
		for eixo_k in 2:
			var e := rotation * (Vector3.RIGHT if eixo_k == 0 else Vector3.UP)
			var w_e := angular_velocity.dot(e)
			var inr := definition.inertia.x if eixo_k == 0 else definition.inertia.y
			# só o que passa de um giro calmo (o voo e o laço normais ficam iguais)
			var exc := absf(w_e) - PLACA_LIVRE
			if exc > 0.0:
				var novo_w := PLACA_LIVRE + exc * exp(-q_p * exc / inr * h)
				angular_velocity -= e * (w_e - signf(w_e) * novo_w)
	if definition.spin_damping_taut > 0.0:
		# Implícito (decaimento exato): estável mesmo com amortecimento forte.
		var b := bow_factor()
		var n := rotation * Vector3(0.0, 0.0, 1.0)
		var wn := angular_velocity.dot(n)
		angular_velocity -= n * (wn * (1.0 - exp(-definition.spin_damping_taut * b * b * h)))
	if definition.spin_give_rate_deg > 0.0:
		# Giro controlado (D-028, D-030), no plano da pipa.
		var d := definition
		var nn := rotation * Vector3(0.0, 0.0, 1.0)
		var wnn := angular_velocity.dot(nn)
		var novo := wnn
		match spin_mode:
			SpinMode.SPIN_GIVE:
				var bico_cima := (rotation * Vector3.UP).dot(Vector3.UP)
				var taxa := minf(d.spin_give_rate_deg, d.spin_per_line_speed_deg * give_speed)
				# D-055: gira para o lado em que o bico aponta (não sempre para o
				# mesmo lado). Escolhido no começo de mandar linha; com o bico em
				# pé, segue o último tenteio.
				if not _giving_prev:
					var ang := _nose_ang(nn)
					if absf(ang) > deg_to_rad(8.0):
						_give_dir = signf(ang)
					elif kick_sign != 0.0:
						_give_dir = -kick_sign   # o lado para onde o último tenteio levou o bico
				var alvo := _give_dir * deg_to_rad(taxa) * (1.0 - d.spin_gravity_mod * bico_cima)
				# acelera aos poucos até o comando, mas nunca passa dele (nem gira
				# ao contrário): vento e rabiola não fazem furacão
				var teto := absf(alvo)
				novo = clampf(move_toward(clampf(wnn, -teto, teto), alvo, deg_to_rad(d.spin_give_accel_deg) * h), -teto, teto)
				if d.spin_give_firme:
					# D-153: o comando acelera a partir dele mesmo (a rabiola freia
					# um pouco a cada passo, mas não acumula). D-154: para o MESMO
					# lado da pipa comum: nela, quem escolhe o lado é o vento (ela
					# descarrega para o lado em que o bico está, o contrário de
					# `alvo`); o comando só limita a velocidade.
					if not _giving_prev:
						_giro_cmd = clampf(wnn, -teto, teto)
					_giro_cmd = clampf(move_toward(_giro_cmd, -alvo, deg_to_rad(d.spin_give_accel_deg) * h), -teto, teto)
					novo = _giro_cmd
				if lunge > LUNGE_TIME - 0.25:
					novo = 0.0   # no coice da largada ela vai reta antes de girar
			SpinMode.SPIN_KICK:
				# Tenteio (D-041): cada toque soma um passo fixo ao ângulo-alvo
				# do bico; o bico vai até lá suave e para exato (sem passar).
				if not _kick_prev:
					# Tenteio (D-049): o bico balança ~30° para um lado e para o
					# outro EM VOLTA da direção em que estava — nunca acumula, então
					# tocar rápido não faz a pipa rodar. Para virar a pipa toda,
					# manda linha (ela gira) e tenteia na direção nova.
					if not _tenteio_ativo:
						_tenteio_base = _nose_ang(nn)
					# Toque duplo (D-050): a direção anda 30° junto, de 30 em 30
					# dá para pôr o bico para o lado, para baixo, dar a volta.
					if kick_base_shift != 0.0:
						# 2º toque do duplo: desfaz a volta para cima do 1º toque
						# (que era o começo do duplo, não tenteio)
						_tenteio_base += _ultima_volta
					_ultima_volta = 0.0
					_tenteio_base = wrapf(_tenteio_base - kick_sign * deg_to_rad(kick_base_shift), -PI, PI)
					# D-060: toque simples (tenteio) traz a direção de volta para
					# cima aos poucos — com o bico para um lado, tenteando ele
					# volta para cima e passa para o outro lado.
					var lado := kick_sign
					if kick_base_shift == 0.0 and tenteio_volta_cima:
						# D-062: com o bico bem de lado ou para baixo (martelão,
						# afundando), cada toque é um desbico PARA CIMA: a direção
						# volta metade do caminho e o bico vai para o lado de cima —
						# dá para desistir e tirar a pipa em poucos toques.
						var longe := absf(_tenteio_base) > deg_to_rad(TENTEIO_LONGE_DEG)
						var passo := maxf(deg_to_rad(TENTEIO_VOLTA_DEG), 0.5 * absf(_tenteio_base)) if longe else deg_to_rad(TENTEIO_VOLTA_DEG)
						var volta := minf(absf(_tenteio_base), passo)
						if longe:
							lado = signf(_tenteio_base)
						_ultima_volta = signf(_tenteio_base) * volta
						_tenteio_base -= _ultima_volta
					_hold_ang = wrapf(_tenteio_base - lado * kick_scale * deg_to_rad(d.spin_kick_rate_deg), -PI, PI)
					_tenteio_ativo = true
			SpinMode.SPIN_LOCK:
				novo = 0.0   # puxando: trava seca, o bico fica onde está (D-033)
				_segurou_ceu = false
				if d.pull_hold_sky and pull_taut and voando_livre and line_dir.length_squared() > 0.5 and not drifting and not towed:
					# D-257: puxando, o bico guarda a direção EM RELAÇÃO AO CÉU (o
					# ângulo com o "para cima" em volta da linha), não a direção
					# no mundo. Antes, puxando com o bico de lado a pipa seguia
					# um círculo máximo da esfera e afundava até o chão no meio
					# do caminho (bico a 90°: chegava a 55° de lado já no chão);
					# agora vai de lado na mesma altura, até a mão de quem está
					# do seu lado.
					var ang_ceu := _nose_ang(nn)
					_segurou_ceu = true
					if not _lock_prev:
						_lock_alt = position.y
						_lock_el = line_dir.y
						_comp_puxa = 0.0
					if not _lock_prev or line_dir.y > PULL_HOLD_ZENITE or line_dir.y < PULL_HOLD_BAIXO or absf(nn.dot(line_dir)) < 0.5:
						# rente ao chão não guarda (a pipa só sobe); lá em cima
						# (linha quase em pé) o "para cima" em volta
						# da linha não existe, e com a pipa de quina para a
						# linha (logo depois de soltar, capotando) o ângulo não
						# vale: trava seca como antes e acompanha o ângulo
						# (senão o bico vira e ela mergulha)
						_lock_ang = ang_ceu
						_comp_puxa = 0.0
					# indo de lado, mira um pouco para cima o quanto ela cai (como
					# o tenteio de lado, D-062): a altura fica onde começou
					var alvo_lock := _lock_ang
					if absf(_lock_ang) > deg_to_rad(25.0) and absf(_lock_ang) < deg_to_rad(150.0):
						var quer := (_lock_alt - position.y) * deg_to_rad(3.0) - velocity.y * deg_to_rad(2.0)
						# D-258: com a linha encurtando, guardar a altura levava a
						# pipa para cima da cabeça: acima da elevação do começo
						# não mira mais para cima
						if line_dir.y > _lock_el:
							quer = 0.0
						_comp_puxa = lerpf(_comp_puxa, clampf(quer, 0.0, deg_to_rad(25.0)), 1.0 - exp(-6.0 * h))
						alvo_lock = _lock_ang - signf(_lock_ang) * _comp_puxa
					novo = clampf(wrapf(ang_ceu - alvo_lock, -PI, PI) * PULL_HOLD_K, -deg_to_rad(PULL_HOLD_MAX_DEG), deg_to_rad(PULL_HOLD_MAX_DEG))
			_:
				novo = wnn * exp(-d.spin_release_drag * bow_factor() * h)
				# solta, mas sem furacão: nunca mais rápido que o teto do giro
				var teto_livre := deg_to_rad(d.spin_give_rate_deg)
				if towed:
					# D-349: a avoada puxada pela linha (aparada, marimba) gira
					# como hélice sem nada que a freie: a rabiola arrastada e o
					# papel seguram o giro no plano dela
					novo = wnn * exp(-REBOQUE_FREIO * h)
					teto_livre = deg_to_rad(REBOQUE_TETO)
				novo = clampf(novo, -teto_livre, teto_livre)
				if d.spin_return > 0.0 and not drifting and not towed and since_kick > KICK_HOLD:
					# Retorno elástico (D-035): o vento traz o bico para cima.
					var bico := rotation * Vector3.UP
					var cima := Vector3.UP - nn * Vector3.UP.dot(nn)
					if cima.length_squared() > 1e-6:
						cima = cima.normalized()
						var ang := atan2(nn.dot(bico.cross(cima)), bico.dot(cima))
						var volta := clampf(ang * d.spin_return, -deg_to_rad(160.0), deg_to_rad(160.0))
						novo = lerpf(novo, volta, 1.0 - exp(-8.0 * h))
		_kick_prev = spin_mode == SpinMode.SPIN_KICK
		_giving_prev = spin_mode == SpinMode.SPIN_GIVE
		# D-257: só conta como "já estava segurando" se o bico guardou o
		# ângulo neste passo (linha frouxa no meio: começa de novo ao esticar)
		_lock_prev = spin_mode == SpinMode.SPIN_LOCK and _segurou_ceu
		if spin_mode == SpinMode.SPIN_GIVE or spin_mode == SpinMode.SPIN_LOCK or drifting or towed \
				or (spin_mode == SpinMode.SPIN_FREE and since_kick >= KICK_HOLD):
			_tenteio_ativo = false
		# O bico persegue o ângulo-alvo do tenteio: arco redondo e curto, para
		# exato onde os toques mandaram; toques seguidos emendam (D-041).
		var segura := _tenteio_ativo and (spin_mode == SpinMode.SPIN_KICK or spin_mode == SpinMode.SPIN_FREE)
		var alvo_bico := _hold_ang
		var de_lado := absf(_tenteio_base) > deg_to_rad(25.0) and absf(_tenteio_base) < deg_to_rad(115.0)
		if segura and segura_altura and de_lado:
			if not _segurando_alt:
				_segurando_alt = true
				_alt_alvo = position.y   # a altura em que ele começou a ir de lado
			# quanto caiu e quão rápido está caindo → quanto mirar para cima
			var quer := (_alt_alvo - position.y) * deg_to_rad(7.0) - velocity.y * deg_to_rad(14.0)
			quer = clampf(quer, 0.0, deg_to_rad(80.0))
			_comp_alt = lerpf(_comp_alt, quer, 1.0 - exp(-6.0 * h))
		else:
			_segurando_alt = false
			_comp_alt = lerpf(_comp_alt, 0.0, 1.0 - exp(-4.0 * h))
		alvo_bico = wrapf(_hold_ang - signf(_tenteio_base) * _comp_alt, -PI, PI)
		if segura:
			var erro := wrapf(_nose_ang(nn) - alvo_bico, -PI, PI)
			novo = clampf(erro * d.spin_kick_damp, -deg_to_rad(d.spin_kick_max_deg), deg_to_rad(d.spin_kick_max_deg))
			# D-346: o bico ganha velocidade aos poucos (a pipa tem peso e a
			# rabiola segura): antes ia de parado a 550 °/s num passo e voltava,
			# um tranco seco, a pipa parecendo uma tábua. Freia como antes (para
			# exato onde os toques mandaram, sem passar).
			if tenteio_suave:
				var dv := novo - wnn
				var acelerando := absf(novo) > absf(wnn) and (signf(novo) == signf(wnn) or absf(wnn) < 0.05)
				var lim_dv := (TENTEIO_ACEL if acelerando else TENTEIO_FREIO) * h
				novo = wnn + clampf(dv, -lim_dv, lim_dv)
		var girando := segura
		angular_velocity += nn * (novo - wnn)
		_spin_controlado = spin_mode != SpinMode.SPIN_FREE or segura or girando
		_spin_teto = deg_to_rad(d.spin_give_rate_deg) if spin_mode == SpinMode.SPIN_FREE and not segura and not girando else -1.0
		_spin_alvo = novo
		if spin_mode == SpinMode.SPIN_GIVE or spin_mode == SpinMode.SPIN_KICK or girando or d.tail_hidden:
			# D-125: pipa sem rabiola — o estabilizador curto não segura a face
			# no vento sozinho; sem isto ela capotava sem parar ("furacão").
			# Só para as pipas sem rabiola (tail_hidden); as outras não mudam.
			# Mandando linha a pipa gira no plano dela, sem capotar: a rabiola
			# segura a face virada para o vento (sem "furacão").
			var fora := angular_velocity - nn * angular_velocity.dot(nn)
			angular_velocity -= fora * (1.0 - exp(-(30.0 if d.tail_hidden else 12.0) * h))
		if segura:
			# Tenteio de verdade (D-042): girando, um lado da pipa murcha (ela
			# inclina para o lado da curva) e o vento a leva para a frente, para
			# onde o bico está indo: curva redonda, não ponteiro de relógio.
			var bico := rotation * Vector3.UP
			var forca_giro := clampf(absf(novo) / deg_to_rad(d.spin_kick_max_deg) * 3.0, 0.0, 1.0)
			var alvo_murcha := -signf(novo) * deg_to_rad(MURCHA_MAX_DEG) * forca_giro
			var atual := roll_angle()
			angular_velocity += bico * (clampf((alvo_murcha - atual) * 8.0, -3.0, 3.0) - angular_velocity.dot(bico))
	elif definition.spin_rate_max_deg > 0.0:
		var n2 := rotation * Vector3(0.0, 0.0, 1.0)
		var wn2 := angular_velocity.dot(n2)
		var lim := deg_to_rad(definition.spin_rate_max_deg)
		if absf(wn2) > lim:
			angular_velocity -= n2 * (wn2 - signf(wn2) * lim)
	if drifting:
		# Avoada vai embora devagar (D-038): dá tempo de correr atrás e aparar.
		velocity *= exp(-AVOADA_FREIO * h)
		angular_velocity *= exp(-AVOADA_FREIO_GIRO * h)
	if towed:
		# Rebocada: balança como um pêndulo amortecido. Pela linha vem sem girar;
		# pela rabiola o giro em volta do eixo (vareta central) continua.
		var eixo := rotation * Vector3.UP
		var we := angular_velocity.dot(eixo)
		angular_velocity = (angular_velocity - eixo * we) * exp(-20.0 * h) + eixo * (we if towed_tail else we * exp(-20.0 * h))
		velocity *= exp(-1.5 * h)
	# D-260: os mesmos limites de segurança depois das forças do subpasso
	# (com a pipa rodopiando, o torque do ar podia somar 1000 rad/s de uma vez)
	velocity = velocity.limit_length(V_MAX)
	angular_velocity = angular_velocity.limit_length(W_MAX)
	_prev_rotation = rotation
	_step_delta = velocity * h
	position += _step_delta
	var dq := Quaternion(angular_velocity.x, angular_velocity.y, angular_velocity.z, 0.0) * rotation
	rotation = Quaternion(
		rotation.x + 0.5 * h * dq.x,
		rotation.y + 0.5 * h * dq.y,
		rotation.z + 0.5 * h * dq.z,
		rotation.w + 0.5 * h * dq.w
	).normalized()


## Recalcula as velocidades a partir do deslocamento do subpasso.
func update_velocities(h: float) -> void:
	velocity = _step_delta / h
	var dq := rotation * _prev_rotation.inverse()
	var s := 2.0 / h if dq.w >= 0.0 else -2.0 / h
	angular_velocity = Vector3(dq.x, dq.y, dq.z) * s
	# D-260: limites de segurança (muito acima do voo normal), para um
	# encosto ruim não virar bola de neve até a conta explodir
	velocity = velocity.limit_length(V_MAX)
	angular_velocity = angular_velocity.limit_length(W_MAX)
	# D-346: logo que sai da mão (colocar no alto), a pipa se acomoda no vento
	# aos poucos: a primeira passada virava a pipa de uma vez (66 rad/s, um
	# tranco de tábua). Só nesse começo (`calma` s), o giro fora do plano dela
	# tem teto; o resto vem nos passos seguintes. (Com teto o voo todo, a pipa
	# brigava com a linha e tremia: só no começo.)
	if calma > 0.0:
		calma -= h
		var n_t := rotation * Vector3(0.0, 0.0, 1.0)
		var fora_t := angular_velocity - n_t * angular_velocity.dot(n_t)
		var lf_t := fora_t.length()
		if lf_t > W_CALMA:
			var eixo_t := fora_t / lf_t
			var excesso_t := lf_t - W_CALMA
			rotation = (Quaternion(eixo_t, -excesso_t * h) * rotation).normalized()
			angular_velocity -= eixo_t * excesso_t
	if _spin_controlado:
		# Giro comandado (D-028/D-032): as restrições da linha e da rabiola não
		# podem acelerar o giro no plano da pipa além do comando.
		var n := rotation * Vector3(0.0, 0.0, 1.0)
		var wn := angular_velocity.dot(n)
		var correcao := (_spin_alvo - wn) * h
		rotation = (Quaternion(n, correcao) * rotation).normalized()
		angular_velocity += n * (_spin_alvo - wn)
		_spin_controlado = false
	elif _spin_teto > 0.0:
		# Solta: a física (rabiola, cabresto) age livre, só sem passar do teto.
		var n2 := rotation * Vector3(0.0, 0.0, 1.0)
		var wn2 := angular_velocity.dot(n2)
		if absf(wn2) > _spin_teto:
			var alvo2 := signf(wn2) * _spin_teto
			rotation = (Quaternion(n2, (alvo2 - wn2) * h) * rotation).normalized()
			angular_velocity += n2 * (alvo2 - wn2)
		_spin_teto = -1.0
	if towed and towed_tail:
		# Aparada pela rabiola (D-053): puxada pela traseira, sem o cabresto para
		# segurar, ela vem rodando em volta da vareta central (parafuso) e
		# balançando. O giro é imposto como o giro comandado.
		var eixo2 := rotation * Vector3.UP
		var we2 := angular_velocity.dot(eixo2)
		var alvo3 := deg_to_rad(TAIL_TOW_SPIN_DEG)
		rotation = (Quaternion(eixo2, (alvo3 - we2) * h) * rotation).normalized()
		angular_velocity += eixo2 * (alvo3 - we2)
		var resto := angular_velocity - eixo2 * alvo3
		var lim_r := deg_to_rad(60.0)
		if resto.length() > lim_r:
			angular_velocity = eixo2 * alvo3 + resto.normalized() * lim_r
	elif towed:
		# Aparada pela linha: vem reta, sem girar no próprio plano (D-037).
		var n3 := rotation * Vector3(0.0, 0.0, 1.0)
		var wn3 := angular_velocity.dot(n3)
		rotation = (Quaternion(n3, -wn3 * h) * rotation).normalized()
		angular_velocity -= n3 * wn3
	if (towed and not towed_tail) or drifting:
		# Avoada ou rebocada: balança, mas sem giro de furacão.
		var lim := deg_to_rad(25.0 if towed else 90.0)
		if angular_velocity.length() > lim:
			angular_velocity = angular_velocity.normalized() * lim


## Começa o estado do zero (sem velocidade), na pose dada.
func reset_pose(p_position: Vector3, p_rotation: Quaternion) -> void:
	position = p_position
	rotation = p_rotation.normalized()
	velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_step_delta = Vector3.ZERO
	_prev_rotation = rotation


func d_pull_assist() -> float:
	return definition.pull_assist


## Ângulo do bico em relação ao "para cima", no plano da pipa (rad, com sinal:
## girar com velocidade positiva em torno da normal diminui este ângulo).
func _nose_ang(nn: Vector3) -> float:
	# Medido no céu (em torno da linha), não no plano da pipa: assim a pipa
	# murchar de lado não muda o ângulo do bico (D-042).
	var eixo := line_dir * (1.0 if nn.dot(line_dir) >= 0.0 else -1.0)
	if line_dir.length_squared() < 0.5:
		eixo = nn
	var bico := rotation * Vector3.UP
	bico -= eixo * bico.dot(eixo)
	var cima := Vector3.UP - eixo * Vector3.UP.dot(eixo)
	if cima.length_squared() < 1e-6 or bico.length_squared() < 1e-6:
		return 0.0
	return atan2(eixo.dot(bico.cross(cima)), bico.normalized().dot(cima.normalized()))


## D-258: giro de 360° (pedido do Lucas: "tem que ser fácil puxar os 360";
## opção 2: soltando, o vento traz de volta). Puxando com a linha esticada,
## a pipa anda firme e rápido para onde o bico aponta (a rabiola e a beira da
## janela de vento não a freiam mais até quase parar) e passa da lateral, até
## atrás do pipeiro. Fora da janela de vento (de lado para trás, onde o vento
## de verdade não a seguraria) ela é sustentada: sem o peso, sem o vento nas
## costas a jogando na mão, e com a linha esticada. Soltando, a sustentação
## continua, mas sem o empurrão: o vento a traz devagar de volta para a
## frente. Devolve a força a somar.
func _giro_livre(f: Vector3, m: float) -> Vector3:
	var extra := Vector3.ZERO
	var puxando := pull_speed > 0.1 and spin_mode == SpinMode.SPIN_LOCK
	if puxando:
		_giro_memo = 0.0
	else:
		_giro_memo += _h_giro
	# depois de soltar a sustentação some aos poucos (o vento a traz de volta)
	var sustenta := 1.0 if puxando else clampf(1.0 - _giro_memo / GIRO_SOLTA_S, 0.0, 1.0)
	if line_dir.length_squared() < 0.5 or sustenta <= 0.0 or (not pull_taut and not puxando):
		return extra
	var ld := line_dir.normalized()
	# o quanto a pipa está fora da janela: 0 a favor do vento, 1 de lado
	# para trás (pela direção da linha no chão contra o vento)
	var fora := 0.0
	var vh := Vector3(last_wind.x, 0.0, last_wind.z)
	var lh := Vector3(ld.x, 0.0, ld.z)
	if vh.length() > 0.5 and lh.length() > 0.05:
		var cosw := lh.normalized().dot(vh.normalized())
		fora = clampf((GIRO_FORA_COS - cosw) / GIRO_FORA_FAIXA, 0.0, 1.0)
	fora *= sustenta
	if fora > 0.0:
		extra += Vector3.UP * (m * 9.81 * fora)
		var para_mao := f.dot(-ld)
		if para_mao > 0.0:
			extra += ld * (para_mao * fora)
	if puxando:
		# a puxada estica a linha (a pipa "pega pressão"): sem isso, indo de
		# lado ela vinha na mão mais rápido que a linha e a linha afrouxava
		var falta := clampf(1.0 - (f + extra).dot(ld) / GIRO_PRESSAO, 0.0, 1.0)
		extra += ld * (GIRO_PRESSAO * falta)
		var bico := rotation * Vector3.UP
		var tg := bico - ld * bico.dot(ld)
		if tg.length_squared() > 0.01:
			tg = tg.normalized()
			# D-281: lá no alto (a linha quase em pé), com o bico para cima, o
			# empurrão não leva a pipa por cima da cabeça: o teto da janela de
			# vento a segura como de verdade (ela fica "em pé" e vem descendo
			# com a linha). Antes ela passava por cima da cabeça, a linha
			# afrouxava e a pipa ficava "travada" e dando volta até desbicar.
			var teto := _teto_da_janela(ld, tg, vh)
			# o vento de frente (perto da beira da janela e contra o vento)
			# não freia a pipa puxada
			var freio := f.dot(tg)
			if freio < 0.0:
				extra -= tg * (freio * (1.0 - teto))
			# vento fraco, giro mais calmo (o vento do jogo é ~10 m/s)
			var alvo := (GIRO_V + GIRO_V_PUXADA * pull_speed) * clampf(last_wind.length() / GIRO_VENTO_REF, 0.4, 1.0) * (1.0 - teto)
			var vt := velocity.dot(tg)
			if vt < alvo:
				extra += tg * minf(m * GIRO_ACEL * minf(alvo - vt, alvo), GIRO_FORCA_MAX)
	elif fora > 0.0:
		extra += ld * (m * GIRO_ESTICA * fora)
	return extra


## D-281: quanto (0 a 1) o teto da janela de vento segura a pipa puxada indo
## por cima da cabeça: 0 abaixo de TETO_SEN0 ou indo de lado/para baixo; 1 com
## a linha quase em pé e o bico apontando para o lado de onde vem o vento.
func _teto_da_janela(ld: Vector3, tg: Vector3, vento_h: Vector3) -> float:
	var alto := clampf((ld.y - TETO_SEN0) / (TETO_SEN1 - TETO_SEN0), 0.0, 1.0)
	if alto <= 0.0:
		return 0.0
	# indo para "cima" no céu: subindo, ou já no topo andando contra o vento
	var sobe := tg.y
	if vento_h.length() > 0.5:
		sobe = maxf(sobe, -tg.dot(vento_h.normalized()))
	return alto * clampf(sobe / 0.35, 0.0, 1.0)


## Inclinação de lado (rad): quanto a face da pipa virou em torno do eixo do
## bico, em relação ao plano que contém o bico e a linha.
func roll_angle() -> float:
	var nn := rotation * Vector3(0.0, 0.0, 1.0)
	var bico := rotation * Vector3.UP
	var lado := bico.cross(line_dir)
	if lado.length_squared() < 1e-6:
		return 0.0
	# medido no mesmo sentido de girar em torno do bico (+ = girou para +)
	var s := signf(nn.dot(line_dir))
	return asin(clampf(nn.dot(lado.normalized()), -1.0, 1.0)) * (s if s != 0.0 else 1.0)


## Direção do coice da largada: para onde o bico aponta, de través da linha
## (nem para a mão, nem esticando a linha).
func lunge_dir() -> Vector3:
	var bico := rotation * Vector3.UP
	var ld := line_dir if line_dir.length_squared() > 0.5 else Vector3.ZERO
	# só a parte de lado (de través da linha): com a linha esticada é para lá
	# que a pipa consegue disparar, varrendo o céu (D-046)
	var d := bico - ld * bico.dot(ld)
	return d.normalized() if d.length_squared() > 1e-6 else bico
