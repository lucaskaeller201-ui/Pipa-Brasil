class_name Andador
extends RefCounted
## D-118: o pipeiro andando pelo mapa. Corpo = cilindro (raio 0,3 m, 1,75 m).
## Entrada analógica (joystick): de 0 a 1 a velocidade sobe aos poucos —
## caminhada lenta, caminhada rápida, corrida. Aceleração e freada suaves,
## gravidade, sobe degrau baixo (meio-fio, rampa da escada), não sobe mureta,
## não atravessa nada (passos de no máximo 8 cm contra paredes de 15 cm ou
## mais) e volta a um lugar seguro se cair fora do mapa.

const RAIO := 0.3
const ALTURA := 1.75
const DEGRAU := 0.24          ## sobe sozinho até isso (a mureta baixa tem 0,25)
const GRAVIDADE := 18.0
const ANDAR_LENTO := 1.0      ## m/s com o dedo pouco empurrado
const ANDAR := 1.9            ## caminhada rápida
const CORRER := 6.8           ## dedo no limite (D-312: era 5,2; o Lucas quer correr mais)
const ACELERA := 9.0          ## m/s²
const FREIA := 14.0           ## m/s² (soltou: para logo, sem deslizar)
const PASSO_MAX := 0.08       ## m por sub-passo (não atravessa parede)
const PULO := 6.9             ## m/s para cima: sobe ~1,3 m (D-133: sobe na mureta e passa por cima)
const ESCADA_MAO_VERTICAL := 1.5   ## D-243: m/s para cima ou para baixo na escada de mão (78°, D-246)

var mundo: MundoSolido
var pos := Vector3.ZERO
var vel := Vector3.ZERO       ## horizontal em x/z; vertical em y
var no_chao := true
var rumo := 0.0               ## para onde o corpo olha (rad, como rotation.y)
var andado := 0.0             ## metros andados (para o passo das pernas)
var _seguro := Vector3.ZERO
var _t_seguro := 0.0


func _init(m: MundoSolido, inicio: Vector3) -> void:
	mundo = m
	pos = inicio
	_seguro = inicio


## Velocidade alvo para o quanto o dedo empurra (0..1), progressiva.
static func velocidade_para(forca: float) -> float:
	var f := clampf(forca, 0.0, 1.0)
	if f < 0.08:
		return 0.0
	if f < 0.55:
		return lerpf(ANDAR_LENTO, ANDAR, (f - 0.08) / 0.47)
	return lerpf(ANDAR, CORRER, smoothstep(0.55, 0.85, f))   # D-312: corre a partir de 85% do dedo (era 100%)


## direcao: no plano xz (x, z), comprimento = força do dedo (0..1).
## D-166: quadro longo (FPS baixo) é dividido em passos de até 1/60 s: o
## boneco anda igual com qualquer FPS (com passos grandes a colisão com
## degraus e bordas segurava mais e ele parecia mais lento às vezes).
func passo(direcao: Vector2, dt: float) -> void:
	if dt <= 0.0:
		return
	var n := int(ceil(dt / (1.0 / 60.0) - 1e-6))
	if n <= 1:
		_passo_um(direcao, dt)
		return
	n = mini(n, 6)
	for k in n:
		_passo_um(direcao, dt / n)


func _passo_um(direcao: Vector2, dt: float) -> void:
	var forca := clampf(direcao.length(), 0.0, 1.0)
	var alvo := Vector2.ZERO
	if forca > 0.001:
		alvo = direcao.normalized() * velocidade_para(forca)
	var atual := Vector2(vel.x, vel.z)
	var dv := alvo - atual
	var lim := (ACELERA if alvo.length() > atual.length() else FREIA) * dt
	if dv.length() > lim:
		dv = dv.normalized() * lim
	atual += dv
	if alvo == Vector2.ZERO and atual.length() < 0.05:
		atual = Vector2.ZERO
	if atual.length() > 0.2:
		rumo = lerp_angle(rumo, atan2(-atual.x, -atual.y), 1.0 - exp(-10.0 * dt))
	# D-243: na escada de mão (chão muito inclinado) sobe e desce devagar,
	# degrau por degrau; correndo ela subia ~10 m/s. Na rua, na laje e no
	# telhado (inclinação até 1,2) nada muda.
	# D-246: a escada agora fica quase em pé (78°): a inclinação é medida
	# bem perto (5 cm) e, nela, o sub-passo é curto para cada um subir menos
	# que o degrau que o andador sobe sozinho.
	var passo_max := PASSO_MAX
	if no_chao and atual.length() > 0.05:
		var dv2 := atual.normalized()
		var y_f := mundo.chao(pos.x + dv2.x * 0.05, pos.z + dv2.y * 0.05, pos.y + 0.5)
		var y_t := mundo.chao(pos.x - dv2.x * 0.05, pos.z - dv2.y * 0.05, pos.y + 0.5)
		var incl := absf(y_f - y_t) / 0.1
		if incl > 1.2:
			passo_max = minf(PASSO_MAX, DEGRAU * 0.5 / incl)
			if atual.length() * incl > ESCADA_MAO_VERTICAL:
				atual = atual.normalized() * (ESCADA_MAO_VERTICAL / incl)
	# horizontal em sub-passos curtos, empurrando para fora das paredes
	var mover := atual * dt
	var n := mini(maxi(1, ceili(mover.length() / passo_max)), 40)
	var antes := Vector2(pos.x, pos.z)
	var c := antes
	for k in n:
		c = mundo.empurrar(c + mover / n, RAIO, pos.y, DEGRAU, ALTURA)
		# chão: se o novo ponto tem um chão alto demais (mais que o degrau),
		# é parede (borda de rampa vista de lado, por exemplo): fica onde estava
		var ch := mundo.chao(c.x, c.y, pos.y + DEGRAU)
		pos.x = c.x
		pos.z = c.y
		if no_chao and ch > pos.y - DEGRAU and ch <= pos.y + DEGRAU:
			pos.y = ch   # segue o chão (sobe degrau, desce rampa sem pular)
	var real := Vector2(pos.x, pos.z) - antes
	andado += real.length()
	# a velocidade que sobrou depois de bater (não acumula contra a parede)
	atual = real / dt if real.length() < mover.length() - 1e-4 else atual
	vel.x = atual.x
	vel.z = atual.y
	# vertical: gravidade, pouso
	var chao_y := mundo.chao(pos.x, pos.z, pos.y + DEGRAU)
	if pos.y > chao_y + 0.02 or vel.y > 0.0:
		no_chao = false
		vel.y -= GRAVIDADE * dt
		pos.y += vel.y * dt
		if pos.y <= chao_y:
			pos.y = chao_y
			vel.y = 0.0
			no_chao = true
	else:
		pos.y = chao_y
		vel.y = 0.0
		no_chao = true
	# fora do mapa ou caindo no vazio: volta para o último lugar seguro
	if pos.y < mundo.fundo or not (is_finite(pos.x) and is_finite(pos.y) and is_finite(pos.z)):
		pos = _seguro
		vel = Vector3.ZERO
		no_chao = true
		return
	_t_seguro += dt
	if no_chao and _t_seguro > 0.5 and not mundo.dentro_de_algo(pos, RAIO, ALTURA):
		_seguro = pos
		_t_seguro = 0.0


## D-121: pulo (só do chão). Durante o pulo os pés ficam mais altos, então
## a mureta passa a ser "degrau": dá para pular a mureta e descer da laje.
## D-246: inclinação do chão onde está (escada de mão: mais que 1,2).
func na_escada() -> bool:
	if not no_chao:
		return false
	for d: Vector2 in [Vector2(0.05, 0.0), Vector2(0.0, 0.05)]:
		var a := mundo.chao(pos.x + d.x, pos.z + d.y, pos.y + 0.5)
		var b := mundo.chao(pos.x - d.x, pos.z - d.y, pos.y + 0.5)
		if absf(a - b) / 0.1 > 1.2:
			return true
	return false


## D-246: em 1ª pessoa as mãos (e a carretilha e a pipa nelas) ficam até
## ~0,8 m à frente do corpo: encostado numa parede, elas entravam nela ("a
## casa sem parede"). Se há parede na frente, na altura das mãos, o corpo
## para antes (recua o que falta, se atrás estiver livre e no mesmo chão).
## Na escada de mão não (ali o corpo sobe de frente para a parede), e a
## mureta da laje (mais baixa que as mãos) não conta.
const ALCANCE_MAOS := 0.8
func afastar_da_frente(frente: Vector2, alcance := ALCANCE_MAOS) -> void:
	if frente.length() < 0.01 or na_escada():
		return
	frente = frente.normalized()
	var livre := alcance
	for alt: float in [1.15, 1.5]:
		var k := 0.1
		while k <= alcance:
			var q := Vector3(pos.x + frente.x * k, pos.y + alt, pos.z + frente.y * k)
			if mundo.parede_em(q):
				livre = minf(livre, k)
				break
			k += 0.05
	if livre >= alcance:
		return
	var alvo := Vector2(pos.x, pos.z) - frente * (alcance - livre)
	var c := mundo.empurrar(alvo, RAIO, pos.y, DEGRAU, ALTURA)
	var ch := mundo.chao(c.x, c.y, pos.y + DEGRAU)
	if absf(ch - pos.y) > DEGRAU or mundo.dentro_de_algo(Vector3(c.x, pos.y, c.y), RAIO, ALTURA):
		return
	pos.x = c.x
	pos.z = c.y
	pos.y = ch


func pular() -> bool:
	if not no_chao:
		return false
	vel.y = PULO
	no_chao = false
	return true


## Velocidade no chão (m/s), para as animações.
func rapidez() -> float:
	return Vector2(vel.x, vel.z).length()


func teleportar(p: Vector3) -> void:
	pos = p
	_seguro = p
	vel = Vector3.ZERO
	no_chao = true
