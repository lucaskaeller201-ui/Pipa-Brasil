class_name LineContact
extends RefCounted
## Contato entre segmentos de cadeias diferentes (linha × linha, linha × rabiola).
##
## Cada par de segmentos mais perto que `radius` vira uma restrição de contato
## (XPBD): as linhas se empurram, dobram uma na outra e deslizam. Para linhas
## finas e rápidas não "pularem" uma pela outra entre dois subpassos, há uma
## detecção de travessia: se o lado relativo dos dois segmentos inverteu desde
## a posição anterior, a correção empurra de volta para o lado de origem.
##
## A grade espacial (broad phase) evita testar todos os pares.


## Parâmetros s, t em [0, 1] dos pontos mais próximos dos segmentos p1q1 e p2q2.
static func closest_params(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> Vector2:
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var a := d1.dot(d1)
	var e := d2.dot(d2)
	var f := d2.dot(r)
	if a < 1e-12 and e < 1e-12:
		return Vector2.ZERO
	if a < 1e-12:
		return Vector2(0.0, clampf(f / e, 0.0, 1.0))
	var c := d1.dot(r)
	if e < 1e-12:
		return Vector2(clampf(-c / a, 0.0, 1.0), 0.0)
	var b := d1.dot(d2)
	var den := a * e - b * b
	var s := clampf((b * f - c * e) / den, 0.0, 1.0) if den > 1e-12 else 0.0
	var t := (b * s + f) / e
	if t < 0.0:
		t = 0.0
		s = clampf(-c / a, 0.0, 1.0)
	elif t > 1.0:
		t = 1.0
		s = clampf((b - c) / a, 0.0, 1.0)
	return Vector2(s, t)


## Resolve o contato entre o segmento i de A e o segmento j de B.
## Devolve a força de contato (N) ou 0 se não houve contato. Se wear_k > 0,
## acumula desgaste virtual proporcional à força e ao deslizamento, no ponto
## do material de cada linha onde o contato está (veja D-015).
## D-196: o cruzamento é neste par de pedaços? No meio dos dois (como
## sempre foi) ou bem na emenda em que um deles termina e a linha continua:
## aí o ponto de cruzamento das retas (sem prender ao pedaço) tem que cair
## praticamente na emenda (até 5% além), senão as linhas só passam longe.
static func _cruza_aqui(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3, s: float, t: float, a_continua: bool, b_continua: bool) -> bool:
	var s_meio := s > 1e-3 and s < 0.999
	var t_meio := t > 1e-3 and t < 0.999
	if s_meio and t_meio:
		return true
	var s_fim := s >= 0.999 and a_continua
	var t_fim := t >= 0.999 and b_continua
	if not ((s_meio or s_fim) and (t_meio or t_fim)):
		return false
	var d1 := q1 - p1
	var d2 := q2 - p2
	var r := p1 - p2
	var aa := d1.dot(d1)
	var bb := d1.dot(d2)
	var cc := d2.dot(d2)
	var den := aa * cc - bb * bb
	if den < 1e-12:
		return false
	var dd := d1.dot(r)
	var ee := d2.dot(r)
	var su := (bb * ee - cc * dd) / den
	var tu := (aa * ee - bb * dd) / den
	if s_fim and (su < 0.95 or su > 1.05):
		return false
	if t_fim and (tu < 0.95 or tu > 1.05):
		return false
	return true


## D-197: instante da travessia entre `prev` e `pos` (o volume com sinal
## dos dois pedaços passa por zero; refinado pela secante) e onde os pedaços
## se encontram nele. Devolve (s, t) da travessia, ou (−1, −1) se as retas
## trocaram de lado sem os pedaços se encontrarem (passaram ao lado).
static func _travessia(a: ParticleChain, i: int, b: ParticleChain, j: int, o0: float, o1: float) -> Vector2:
	var A0 := a.prev[i]
	var A1 := a.prev[i + 1]
	var B0 := b.prev[j]
	var B1 := b.prev[j + 1]
	var dA0 := a.pos[i] - A0
	var dA1 := a.pos[i + 1] - A1
	var dB0 := b.pos[j] - B0
	var dB1 := b.pos[j + 1] - B1
	var lo := 0.0
	var hi := 1.0
	var flo := o0
	var fhi := o1
	var tau := o0 / (o0 - o1)
	for k in 3:
		var a0 := A0 + dA0 * tau
		var a1 := A1 + dA1 * tau
		var b0 := B0 + dB0 * tau
		var b1 := B1 + dB1 * tau
		var f := (a1 - a0).cross(b1 - b0).dot(b0 - a0)
		if f * flo > 0.0:
			lo = tau
			flo = f
		else:
			hi = tau
			fhi = f
		if absf(fhi - flo) < 1e-12:
			break
		tau = lo + (hi - lo) * flo / (flo - fhi)
	var a0 := A0 + dA0 * tau
	var a1 := A1 + dA1 * tau
	var b0 := B0 + dB0 * tau
	var b1 := B1 + dB1 * tau
	var st := closest_params(a0, a1, b0, b1)
	# a emenda pertence ao pedaço seguinte (s = 1 só se a linha acaba ali não conta)
	if st.x >= 1.0 or st.y >= 1.0:
		return Vector2(-1.0, -1.0)
	# s = 0 no começo da linha (a mão) também é "passou ao lado"
	if (st.x <= 0.0 and i == 0) or (st.y <= 0.0 and j == 0):
		return Vector2(-1.0, -1.0)
	var folga := maxf(0.03, 0.1 * maxf(maxf(dA0.length(), dA1.length()), maxf(dB0.length(), dB1.length())))
	if (a0.lerp(a1, st.x) - b0.lerp(b1, st.y)).length() > folga:
		return Vector2(-1.0, -1.0)
	return st


static func solve_pair(a: ParticleChain, i: int, b: ParticleChain, j: int, radius: float, h: float, wear_k: float, atrito := 0.0) -> float:
	var p1 := a.pos[i]
	var q1 := a.pos[i + 1]
	var p2 := b.pos[j]
	var q2 := b.pos[j + 1]
	var st := closest_params(p1, q1, p2, q2)
	var s := st.x
	var t := st.y
	var ca := p1.lerp(q1, s)
	var cb := p2.lerp(q2, t)
	var d := ca - cb
	var dist := d.length()
	# D-197: longe demais para encostar e para ter atravessado neste
	# subpasso (nada andou tanto): nada a fazer. Corta a maior parte dos pares
	# logo aqui (antes da conta do cruzamento), deixando o contato mais leve.
	if dist >= radius and dist > (a.mov_max + b.mov_max) * 1.1 + 0.05:
		return 0.0
	var n := Vector3.ZERO
	var crossed := false
	var nx := (q1 - p1).cross(q2 - p2)
	var nx_len := nx.length()
	# D-196: a travessia bem na emenda entre dois pedaços (o ponto mais perto
	# no fim de um pedaço que continua) também conta — antes passava direto
	# (as linhas se atravessavam, mais nas dos bots, de pedaços longos). Só o
	# pedaço que termina na emenda corrige (o seguinte, começando nela, não),
	# para não empurrar em dobro; a ponta de verdade da linha fica como era.
	if nx_len > 1e-9 and s > 1e-3 and s < 0.999 and t > 1e-3 and t < 0.999:
		nx /= nx_len
		var pa0 := a.prev[i].lerp(a.prev[i + 1], s)
		var pb0 := b.prev[j].lerp(b.prev[j + 1], t)
		var sd0 := (pa0 - pb0).dot(nx)
		var sd1 := d.dot(nx)
		if sd0 * sd1 < 0.0 and absf(sd0) > 1e-6:
			crossed = true
			var sinal := 1.0 if sd0 > 0.0 else -1.0
			n = nx * sinal
			dist = sd1 * sinal  # negativo: atravessou
	if not crossed and nx_len > 1e-9:
		# D-197: o ponto mais perto agora está na ponta de um pedaço (a
		# travessia foi na emenda ou o pedaço já passou longe, na puxada
		# rápida e forte). Teste contínuo: o lado de um pedaço em relação ao
		# outro trocou neste subpasso? (volume com sinal, antes e agora.) Só
		# então procura o instante da troca e confere se os pedaços se
		# encontraram mesmo ali (no meio, ou na emenda que continua).
		var o1 := nx.dot(p2 - p1)
		var pp1 := a.prev[i]
		var pp2 := b.prev[j]
		var o0 := (a.prev[i + 1] - pp1).cross(b.prev[j + 1] - pp2).dot(pp2 - pp1)
		if o0 * o1 < 0.0:
			var tr := _travessia(a, i, b, j, o0, o1)
			if tr.x >= 0.0:
				s = tr.x
				t = tr.y
				ca = p1.lerp(q1, s)
				cb = p2.lerp(q2, t)
				d = ca - cb
				crossed = true
				n = (q1 - p1).cross(q2 - p2).normalized() * (-signf(o0))
				dist = d.dot(n)   # negativo: atravessou
	if not crossed:
		if dist >= radius:
			return 0.0
		if dist > 1e-9:
			n = d / dist
		elif nx_len > 1e-9:
			n = nx / nx_len
		else:
			n = Vector3.UP
	var wa := a.inv_mass[i] * (1.0 - s) * (1.0 - s) + a.inv_mass[i + 1] * s * s
	var wb := b.inv_mass[j] * (1.0 - t) * (1.0 - t) + b.inv_mass[j + 1] * t * t
	var wsum := wa + wb
	if wsum < 1e-12:
		return 0.0
	var dl := -(dist - radius) / wsum
	a.pos[i] += n * (a.inv_mass[i] * (1.0 - s) * dl)
	a.pos[i + 1] += n * (a.inv_mass[i + 1] * s * dl)
	b.pos[j] -= n * (b.inv_mass[j] * (1.0 - t) * dl)
	b.pos[j + 1] -= n * (b.inv_mass[j + 1] * t * dl)
	var force := dl / (h * h)
	if atrito > 0.0:
		_atrito(a, i, s, b, j, t, n, absf(dl) * wsum, atrito, wsum)
	if wear_k > 0.0:
		var va := a.vel[i].lerp(a.vel[i + 1], s)
		var vb := b.vel[j].lerp(b.vel[j + 1], t)
		_saw(a, i, s, b, j, t, va - vb, force, wear_k, h)
	return force


## D-304: atrito no ponto de contato (linha da avoada na sua): tira do
## deslizamento de uma linha na outra (neste subpasso) até `mu` vezes o quanto
## o contato empurrou. Apertada (rabiola pesando, linha esticada em volta), a
## avoada vem junto com a sua linha; encostada de leve, escorrega.
static func _atrito(a: ParticleChain, i: int, s: float, b: ParticleChain, j: int, t: float, n: Vector3, empurrao: float, mu: float, wsum: float) -> void:
	var da := a.pos[i].lerp(a.pos[i + 1], s) - a.prev[i].lerp(a.prev[i + 1], s)
	var db := b.pos[j].lerp(b.pos[j + 1], t) - b.prev[j].lerp(b.prev[j + 1], t)
	var dv := da - db
	var tg := dv - n * dv.dot(n)
	var tl := tg.length()
	if tl < 1e-9:
		return
	var corr := tg * minf(1.0, mu * empurrao / tl)
	var g := 1.0 / wsum
	a.pos[i] -= corr * (a.inv_mass[i] * (1.0 - s) * g)
	a.pos[i + 1] -= corr * (a.inv_mass[i + 1] * s * g)
	b.pos[j] += corr * (b.inv_mass[j] * (1.0 - t) * g)
	b.pos[j + 1] += corr * (b.inv_mass[j + 1] * t * g)


## Desgaste virtual do "relo" (D-027): a linha que CORRE no ponto de encontro
## (o material dela passa pelo ponto) gasta a outra. Quem dá linha ou puxa
## rápido contra uma linha parada leva vantagem.
static func _saw(a: ParticleChain, i: int, s: float, b: ParticleChain, j: int, t: float, vrel: Vector3, force: float, wear_k: float, h: float) -> void:
	var ta := (a.pos[i + 1] - a.pos[i]).normalized()
	var tb := (b.pos[j + 1] - b.pos[j]).normalized()
	var corre_a := absf(vrel.dot(ta))   # A desliza ao longo de si mesma
	var corre_b := absf(vrel.dot(tb))
	var base := 0.15 * (vrel.length())  # um pouco para os dois, sempre
	a.add_wear(i, s, wear_k * force * (corre_b + base) * h)
	b.add_wear(j, t, wear_k * force * (corre_a + base) * h)


## Linhas laçadas (D-027): mantém os pontos mais próximos das duas linhas
## encostados (distância = raio). Devolve a "força" de contato.
static func hold_pair(a: ParticleChain, i: int, b: ParticleChain, j: int, radius: float, h: float, wear_k: float) -> float:
	var p1 := a.pos[i]
	var q1 := a.pos[i + 1]
	var p2 := b.pos[j]
	var q2 := b.pos[j + 1]
	var st := closest_params(p1, q1, p2, q2)
	var s := st.x
	var t := st.y
	var d := p1.lerp(q1, s) - p2.lerp(q2, t)
	var dist := d.length()
	if dist <= radius or dist < 1e-9:
		return 0.0
	var n := d / dist
	var wa := a.inv_mass[i] * (1.0 - s) * (1.0 - s) + a.inv_mass[i + 1] * s * s
	var wb := b.inv_mass[j] * (1.0 - t) * (1.0 - t) + b.inv_mass[j + 1] * t * t
	var wsum := wa + wb
	if wsum < 1e-12:
		return 0.0
	var dl := -(dist - radius) / wsum
	a.pos[i] += n * (a.inv_mass[i] * (1.0 - s) * dl)
	a.pos[i + 1] += n * (a.inv_mass[i + 1] * s * dl)
	b.pos[j] -= n * (b.inv_mass[j] * (1.0 - t) * dl)
	b.pos[j + 1] -= n * (b.inv_mass[j + 1] * t * dl)
	var force := absf(dl) / (h * h)
	if wear_k > 0.0:
		var va := a.vel[i].lerp(a.vel[i + 1], s)
		var vb := b.vel[j].lerp(b.vel[j + 1], t)
		_saw(a, i, s, b, j, t, va - vb, force, wear_k, h)
	return force


## Verdadeiro se os segmentos cruzaram um pelo outro entre `prev` e `pos`
## (usado pelos testes para detectar travessias que o solver não impediu).
static func crossed_between(a: ParticleChain, i: int, b: ParticleChain, j: int) -> bool:
	var p1 := a.pos[i]
	var q1 := a.pos[i + 1]
	var p2 := b.pos[j]
	var q2 := b.pos[j + 1]
	var st := closest_params(p1, q1, p2, q2)
	var s := st.x
	var t := st.y
	if not _cruza_aqui(p1, q1, p2, q2, s, t, i + 2 < a.pos.size(), j + 2 < b.pos.size()):
		return false   # D-196: emenda entre pedaços conta (igual a solve_pair)
	var nx := (q1 - p1).cross(q2 - p2)
	if nx.length() < 1e-9:
		return false
	nx = nx.normalized()
	var sd0 := (a.prev[i].lerp(a.prev[i + 1], s) - b.prev[j].lerp(b.prev[j + 1], t)).dot(nx)
	var sd1 := (p1.lerp(q1, s) - p2.lerp(q2, t)).dot(nx)
	return sd0 * sd1 < 0.0 and absf(sd0) > 1e-4 and absf(sd1) > 1e-4


## Broad phase. Devolve pares [índice da cadeia A, seg i, índice da cadeia B,
## seg j] (A < B) de cadeias com `group` diferente cujos segmentos (caixas
## envolventes, com margem) se tocam. Ordem: por B, pelo pedaço de B, por A e
## pelo pedaço de A. Antes da D-329 era uma grade de células de 2 m (que
## também devolvia pares só por estarem na mesma célula).
static func find_pairs(chains: Array, groups: PackedInt32Array, margin: float) -> Array:
	# D-329: sem a grade. Para cada duas cadeias de grupos diferentes cujas
	# caixas se tocam: os pedaços de cada uma que entram na caixa da outra e,
	# entre eles, o teste direto de caixa com caixa. A caixa de cada pedaço
	# cobre onde ele está e onde estava no começo do subpasso (prev), com a
	# margem: o contato também pega a linha que atravessou a outra no subpasso,
	# e esses pares nunca ficam de fora. A grade ainda juntava os que só caíam
	# na mesma célula de 2 m (longe demais para dar força), e montá-la era 3/4
	# do tempo da busca. Os pares saem na mesma ordem da grade antiga (pela
	# cadeia e pedaço de cima; dentro dele, pela primeira célula de 2 m que os
	# dois dividem e pela cadeia e pedaço de baixo): o contato faz as mesmas
	# contas, na mesma ordem.
	var nch := chains.size()
	var m := Vector3.ONE * margin
	# 1) caixa de cada cadeia (pontos de agora e de antes) e quem chega perto de quem
	var perto := PackedByteArray()
	perto.resize(nch)
	var bmin := PackedVector3Array()
	var bmax := PackedVector3Array()
	bmin.resize(nch)
	bmax.resize(nch)
	for ci in nch:
		var c: ParticleChain = chains[ci]
		var ps: PackedVector3Array = c.pos
		if ps.size() < 2:
			bmin[ci] = Vector3.INF
			bmax[ci] = -Vector3.INF
			continue
		var lo := ps[0]
		var hi := ps[0]
		for v in ps:
			lo = lo.min(v)
			hi = hi.max(v)
		if c.prev.size() == ps.size():
			for v in c.prev:
				lo = lo.min(v)
				hi = hi.max(v)
		if not (lo.is_finite() and hi.is_finite()):
			perto[ci] = 1   # física estourada: os pedaços bons decidem abaixo
			bmin[ci] = -Vector3.INF
			bmax[ci] = Vector3.INF
			continue
		bmin[ci] = lo - m
		bmax[ci] = hi + m
	for ci in nch:
		for cj in range(ci + 1, nch):
			if groups[cj] == groups[ci]:
				continue
			var a0 := bmin[ci]
			var a1 := bmax[ci]
			var b0 := bmin[cj]
			var b1 := bmax[cj]
			if a0.x <= b1.x and b0.x <= a1.x and a0.y <= b1.y and b0.y <= a1.y and a0.z <= b1.z and b0.z <= a1.z:
				perto[ci] = 1
				perto[cj] = 1
	# 2) caixa de cada pedaço (só nas cadeias perto de alguém), a célula de
	# 2 m do canto de baixo da caixa antiga (para a ordem) e a caixa da cadeia
	# refeita só com os pedaços válidos
	var slo: Array = []
	var shi: Array = []
	var scel: Array = []
	slo.resize(nch)
	shi.resize(nch)
	scel.resize(nch)
	for ci in nch:
		if perto[ci] == 0:
			continue
		var c: ParticleChain = chains[ci]
		var ps: PackedVector3Array = c.pos
		var pv: PackedVector3Array = c.prev if c.prev.size() == ps.size() else ps
		var n := ps.size() - 1
		var lo_a := PackedVector3Array()
		var hi_a := PackedVector3Array()
		var cel := PackedVector3Array()
		lo_a.resize(n)
		hi_a.resize(n)
		cel.resize(n)
		var clo := Vector3.INF
		var chi := -Vector3.INF
		for i in n:
			var p0 := ps[i]
			var p1 := ps[i + 1]
			var lo := p0.min(p1) - m
			var hi := p0.max(p1) + m
			# D-151: um pedaço gigante (física estourada) fica fora neste passo
			var ext := hi - lo
			if ext.x > 60.0 or ext.y > 60.0 or ext.z > 60.0 or not ext.is_finite():
				lo_a[i] = Vector3.INF
				hi_a[i] = -Vector3.INF
				continue
			cel[i] = Vector3(floorf(lo.x / CELULA_ORDEM), floorf(lo.y / CELULA_ORDEM), floorf(lo.z / CELULA_ORDEM))
			var q0 := pv[i]
			var q1 := pv[i + 1]
			var slo_i := lo.min(q0.min(q1) - m)
			var shi_i := hi.max(q0.max(q1) + m)
			if not (slo_i.is_finite() and shi_i.is_finite()):
				slo_i = lo
				shi_i = hi
			lo_a[i] = slo_i
			hi_a[i] = shi_i
			clo = clo.min(slo_i)
			chi = chi.max(shi_i)
		slo[ci] = lo_a
		shi[ci] = hi_a
		scel[ci] = cel
		bmin[ci] = clo
		bmax[ci] = chi
	# 3) por cadeia de cima (índice maior), as de baixo que tocam a caixa dela
	var pairs: Array = []
	var cand: Array = []
	for cj in nch:
		if perto[cj] == 0:
			continue
		var b0 := bmin[cj]
		var b1 := bmax[cj]
		if not (b0.x <= b1.x):
			continue
		var lo_j: PackedVector3Array = slo[cj]
		var hi_j: PackedVector3Array = shi[cj]
		var cel_j: PackedVector3Array = scel[cj]
		var nj := lo_j.size()
		var baixo := PackedInt32Array()
		var listas_a: Array = []     # por cadeia de baixo: pedaços dela na caixa de cj
		var mascaras: Array = []     # por cadeia de baixo: pedaços de cj na caixa dela
		var gj := groups[cj]
		for ci in cj:
			if perto[ci] == 0 or groups[ci] == gj:
				continue
			var a0 := bmin[ci]
			var a1 := bmax[ci]
			if not (a0.x <= b1.x and b0.x <= a1.x and a0.y <= b1.y and b0.y <= a1.y and a0.z <= b1.z and b0.z <= a1.z):
				continue
			var lo_i: PackedVector3Array = slo[ci]
			var hi_i: PackedVector3Array = shi[ci]
			var la := PackedInt32Array()
			for i in lo_i.size():
				var l := lo_i[i]
				var h := hi_i[i]
				if l.x <= b1.x and b0.x <= h.x and l.y <= b1.y and b0.y <= h.y and l.z <= b1.z and b0.z <= h.z:
					la.append(i)
			if la.is_empty():
				continue
			var mb := PackedByteArray()
			mb.resize(nj)
			var algum := false
			for j in nj:
				var l := lo_j[j]
				var h := hi_j[j]
				if l.x <= a1.x and a0.x <= h.x and l.y <= a1.y and a0.y <= h.y and l.z <= a1.z and a0.z <= h.z:
					mb[j] = 1
					algum = true
			if not algum:
				continue
			baixo.append(ci)
			listas_a.append(la)
			mascaras.append(mb)
		if baixo.is_empty():
			continue
		for j in nj:
			var l2 := lo_j[j]
			var h2 := hi_j[j]
			var c2 := cel_j[j]
			cand.clear()
			for k in baixo.size():
				if (mascaras[k] as PackedByteArray)[j] == 0:
					continue
				var ci := baixo[k]
				var lo_i: PackedVector3Array = slo[ci]
				var hi_i: PackedVector3Array = shi[ci]
				var cel_i: PackedVector3Array = scel[ci]
				for i: int in (listas_a[k] as PackedInt32Array):
					var l := lo_i[i]
					var h := hi_i[i]
					if l.x <= h2.x and l2.x <= h.x and l.y <= h2.y and l2.y <= h.y and l.z <= h2.z and l2.z <= h.z:
						# a ordem da grade antiga: a 1ª célula que os dois dividem
						cand.append([c2.max(cel_i[i]), ci, i])
			if cand.size() > 1:
				cand.sort_custom(_antes_na_grade)
			for cc in cand:
				pairs.append([int(cc[1]), int(cc[2]), cj, j])
	return pairs


const CELULA_ORDEM := 2.0   ## m: a célula da grade antiga (só para a ordem dos pares)


static func _antes_na_grade(x: Array, y: Array) -> bool:
	var a: Vector3 = x[0]
	var b: Vector3 = y[0]
	if a.x != b.x:
		return a.x < b.x
	if a.y != b.y:
		return a.y < b.y
	if a.z != b.z:
		return a.z < b.z
	if int(x[1]) != int(y[1]):
		return int(x[1]) < int(y[1])
	return int(x[2]) < int(y[2])
