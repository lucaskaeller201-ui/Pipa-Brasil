class_name Marimba
extends RefCounted
## D-320: a marimba, como na vida real: uma pedrinha (o "réu") amarrada numa
## linha enrolada numa lata. Você joga a pedra (quanto mais força, mais longe),
## a linha vai saindo da lata, e onde a linha encosta na pipa, na rabiola ou
## na linha de uma avoada ela enrosca. Puxando, a linha volta para a lata e
## traz a avoada até a mão. Física de verdade: a pedra voa com a gravidade e o
## vento, a linha é uma corrente de pontos como as outras, e a avoada vem
## presa nela.
##
## Só pega avoada (pipa cortada, caída ou presa no telhado, fio ou árvore):
## na vida real, jogar marimba na linha de quem está voando é errado.
##
## Pontos: o 0 fica na mão (a lata); o último é a pedra.

enum Estado { VOANDO, PRESA }

const REU_MASSA := 0.12          ## kg: uma pedrinha
const LINHA_MAX := 45.0          ## m de linha na lata
const SEGMENTO := 1.0            ## m entre os pontos da linha
const MASSA_POR_METRO := 0.0006  ## kg/m da linha
const VEL_MIN := 9.0             ## m/s com a barrinha no fraco
const VEL_MAX := 26.0            ## m/s com a barrinha no forte (~60 m de alcance)
const PEGA := 0.35               ## m: a linha encostou nisso, enroscou
const RECOLHE := 9.0             ## m/s: puxando, a linha volta para a lata (D-320: era 4, demorava)
const CHEGOU := 1.8              ## m da mão: a avoada chegou
const SUBPASSOS := 3
const PASSADAS := 6
const PESO_PRESA := 0.25         ## kg: o ponto da marimba que segura a avoada (o peso dela)

var estado := Estado.VOANDO
var linha: ParticleChain
## Enroscou: {"av": Flyer, "cadeia": ParticleChain, "idx": int, "k": int,
## "tipo": "linha" | "rabiola"} (k = ponto da marimba que segura, contado a
## partir da pedra: recolhendo, os pontos somem do lado da lata).
var alvo := {}
var _tempo := 0.0
## D-322: a lata só solta linha enquanto a pedra voa. Depois que você puxa uma
## vez (ou a pedra parou no chão), a mão trava a lata: soltar o PUXAR não
## solta mais linha.
var travada := false


## Joga a pedra da mão na direção `dir`, com força de 0 a 1.
func _init(mao: Vector3, dir: Vector3, forca: float) -> void:
	var d := dir.normalized() if dir.length_squared() > 1e-6 else Vector3.FORWARD
	var ponta := mao + d * 0.5
	linha = ParticleChain.new(ParticleChain.Kind.LINE, mao, ponta, 1, MASSA_POR_METRO * 0.5, 1e-7, 0.0012, 1.1)
	linha.rest_length = SEGMENTO
	linha.mass_per_particle = MASSA_POR_METRO * SEGMENTO
	linha.inv_mass[0] = 0.0
	linha.inv_mass[1] = 1.0 / REU_MASSA
	linha.vel[1] = d * lerpf(VEL_MIN, VEL_MAX, clampf(forca, 0.0, 1.0))


func reu() -> Vector3:
	return linha.pos[linha.size() - 1]


func comprimento() -> float:
	return linha.rest_total()


## Um passo. `puxando`: a linha volta para a lata. `avoadas`: as avoadas que
## podem ser pegas. Devolve "" ou um evento: "enroscou", "chegou" (a avoada
## presa chegou na mão: ver `alvo`) ou "voltou" (a pedra voltou para a lata
## sem pegar nada) ou "soltou" (a avoada presa deixou de valer).
func passo(dt: float, vento: WindField, t: float, mao: Vector3, puxando: bool, avoadas: Array,
		terreno: Terreno = null, obs: Obstacles = null) -> String:
	_tempo += dt
	var ev := ""
	if estado == Estado.PRESA and not _alvo_vale():
		largar()
		ev = "soltou"
	# a lata: livre (a pedra puxa a linha para fora) ou recolhendo
	if puxando:
		travada = true
	elif not travada and _tempo > 0.5 and linha.vel[linha.size() - 1].length() < 0.6:
		travada = true   # a pedra caiu e parou
	if puxando:
		if linha.rest_total() > 0.4:
			linha.change_length(-RECOLHE * dt)
	var livre := estado == Estado.VOANDO and not travada
	var h := dt / SUBPASSOS
	for s in SUBPASSOS:
		linha.pos[0] = mao
		linha.prev[0] = mao
		linha.inv_mass[0] = 0.0
		linha.compute_forces(vento, t)
		linha.integrate(h)
		if livre:
			# a lata gira solta: sai a linha que a pedra pede (a linha não
			# segura a pedra até acabar)
			var falta := _comprimento_esticado() - linha.rest_total()
			if falta > 0.0 and linha.rest_total() < LINHA_MAX:
				linha.change_length(minf(minf(falta, LINHA_MAX - linha.rest_total()), 2.0))
		for k in PASSADAS:
			linha.solve_segments(h)
			_segurar(h)
		linha.solve_ground(terreno)
		if obs != null and s == SUBPASSOS - 1 and not obs.vazio():
			linha.solve_obstacles(obs)
		linha.update_velocities(h)
	if estado == Estado.VOANDO and _tempo > 0.15:
		if _enroscar(avoadas):
			ev = "enroscou"
	if estado == Estado.PRESA:
		# D-339: só chega puxando: o ponto preso tem que vir pela linha da
		# marimba até a mão (perto pelo ar, mas com linha da marimba ainda
		# para recolher entre a mão e ele, não chegou)
		if _ponto_do_alvo().distance_to(mao) < CHEGOU and linha_ate_o_alvo() < CHEGOU:
			return "chegou"
	elif puxando and linha.rest_total() <= 2.5 and reu().distance_to(mao) < 2.0:
		return "voltou"
	return ev


## D-339: quanto de linha da marimba ainda falta recolher entre a mão (a
## lata) e o ponto que segura a avoada.
func linha_ate_o_alvo() -> float:
	if alvo.is_empty():
		return INF
	var c := 0.0
	for i in mini(_k(), linha.rest.size()):
		c += linha.rest[i]
	return c


## O caminho da mão até a pedra pelos pontos da linha (esticada nele).
func _comprimento_esticado() -> float:
	var c := 0.0
	for i in range(1, linha.size()):
		c += linha.pos[i].distance_to(linha.pos[i - 1])
	return c


func _alvo_vale() -> bool:
	if alvo.is_empty():
		return false
	var av: Flyer = alvo["av"]
	var c: ParticleChain = alvo["cadeia"]
	# (a "perdida", caída no chão faz tempo, ainda pode ser pega com a mão e
	# com a marimba: só não vale mais para o aparo)
	if av == null or av.captured or not av.cut:
		return false
	if c != av.trailing_line and c != av.tail:
		return false
	return int(alvo["idx"]) < c.size() and _k() >= 1


func _ponto_do_alvo() -> Vector3:
	var c: ParticleChain = alvo["cadeia"]
	return c.pos[clampi(int(alvo["idx"]), 0, c.size() - 1)]


## Presa: o ponto da avoada fica enroscado no ponto k da marimba e vai junto
## com ele (como o pedaço da rabiola que a mão segura, D-221); o ponto k pesa
## o tanto da avoada, e a linha da marimba puxa esse peso.
func _segurar(_h: float) -> void:
	if estado != Estado.PRESA or not _alvo_vale():
		return
	var c: ParticleChain = alvo["cadeia"]
	var j := int(alvo["idx"])
	var k := _k()
	linha.inv_mass[k] = 1.0 / PESO_PRESA
	c.pos[j] = linha.pos[k]
	c.prev[j] = linha.prev[k]
	c.vel[j] = linha.vel[k]
	c.inv_mass[j] = 0.0


## Solta a avoada (o ponto dela volta a ter o peso de antes).
func largar() -> void:
	if not alvo.is_empty():
		var av_l: Flyer = alvo.get("av")
		if av_l != null:
			av_l.rebocada = false   # D-327
		var c: ParticleChain = alvo["cadeia"]
		var j := int(alvo["idx"])
		if c != null and j < c.size() and float(alvo.get("w", -1.0)) > 0.0:
			c.inv_mass[j] = float(alvo["w"])
	alvo = {}
	estado = Estado.VOANDO


func _k() -> int:
	return maxi(linha.size() - 1 - int(alvo["k"]), 1)


## Onde a linha (ou a pedra) encostou numa avoada: enrosca ali.
func _enroscar(avoadas: Array) -> bool:
	var n := linha.size()
	if n < 2:
		return false
	var lo := linha.pos[0]
	var hi := linha.pos[0]
	for i in n:
		lo = lo.min(linha.pos[i])
		hi = hi.max(linha.pos[i])
	var caixa := AABB(lo, hi - lo).grow(PEGA + 0.5)
	var melhor := PEGA
	var achou := {}
	for a in avoadas:
		var av: Flyer = a
		if av == null or av.captured or not av.cut:
			continue
		# a pipa (o corpo dela): pega na linha dela, junto da pipa
		var kp := av.kite.position
		if caixa.has_point(kp):
			var dk := _dist_linha(kp)
			if dk.x < melhor + 0.3:
				var c0: ParticleChain = av.trailing_line if av.trailing_line != null and av.trailing_line.size() > 1 else av.tail
				if c0 != null:
					melhor = dk.x - 0.3
					var j0 := mini(1, c0.size() - 1) if c0 == av.tail else maxi(c0.size() - 2, 0)
					achou = {"av": av, "cadeia": c0, "idx": j0, "k": n - 1 - int(dk.y), "tipo": "linha" if c0 == av.trailing_line else "rabiola"}
		for c in [av.trailing_line, av.tail]:
			if c == null:
				continue
			var ch: ParticleChain = c
			# D-320: segmento contra segmento (a linha dela cruzando a da
			# marimba entre dois pontos também enrosca; ponto contra linha
			# deixava passar o cruzamento no meio de um pedaço)
			for j in range(1, ch.size()):
				var q0 := ch.pos[j - 1]
				var q1 := ch.pos[j]
				if not caixa.has_point(q0) and not caixa.has_point(q1):
					continue
				var dq := _dist_segmento(q0, q1)
				if dq.x < melhor:
					melhor = dq.x
					var jj := j if dq.z > 0.5 else j - 1
					achou = {"av": av, "cadeia": ch, "idx": jj, "k": n - 1 - int(dq.y), "tipo": "linha" if ch == av.trailing_line else "rabiola"}
	if achou.is_empty():
		return false
	alvo = achou
	(achou["av"] as Flyer).rebocada = true   # D-327: puxada como aparada
	var ca: ParticleChain = achou["cadeia"]
	alvo["w"] = ca.inv_mass[int(achou["idx"])]
	# enroscou: o ponto da avoada vai para a linha da marimba ali
	linha.pos[_k()] = ca.pos[int(achou["idx"])]
	estado = Estado.PRESA
	return true


## Distância do segmento q0-q1 até a linha da marimba (x), o ponto da marimba
## mais perto (y) e onde no segmento (z, 0 a 1).
func _dist_segmento(q0: Vector3, q1: Vector3) -> Vector3:
	var melhor := INF
	var k := 0
	var u_q := 0.0
	var dq := q1 - q0
	var lq := maxf(dq.length_squared(), 1e-9)
	for i in range(1, linha.size()):
		var par := Geometry3D.get_closest_points_between_segments(linha.pos[i - 1], linha.pos[i], q0, q1)
		var d := (par[0] as Vector3).distance_to(par[1])
		if d < melhor:
			melhor = d
			var ab := linha.pos[i] - linha.pos[i - 1]
			var u := (par[0] - linha.pos[i - 1]).dot(ab) / maxf(ab.length_squared(), 1e-9)
			k = i if u > 0.5 else i - 1
			u_q = clampf((par[1] - q0).dot(dq) / lq, 0.0, 1.0)
	return Vector3(melhor, maxf(k, 1), u_q)


## Distância de `q` até a linha da marimba (x) e o ponto dela mais perto (y).
func _dist_linha(q: Vector3) -> Vector2:
	var melhor := INF
	var k := 0
	for i in range(1, linha.size()):
		var a := linha.pos[i - 1]
		var b := linha.pos[i]
		var ab := b - a
		var u := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var d := q.distance_to(a + ab * u)
		if d < melhor:
			melhor = d
			k = i if u > 0.5 else i - 1
	return Vector2(melhor, maxf(k, 1))
