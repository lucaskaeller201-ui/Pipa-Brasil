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

const CELL := 2.0  ## m: tamanho da célula da grade (maior que um segmento)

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


## Broad phase: grade espacial. Devolve pares [índice da cadeia A, seg i,
## índice da cadeia B, seg j] de cadeias com `group` diferente cujos
## segmentos (caixas envolventes, com margem) se tocam.
##
## D-187: antes da grade, a caixa de cada cadeia em CÉLULAS (a soma das
## células dos segmentos). Um segmento só entra na grade se as células dele
## tocam a caixa de alguma cadeia de outro grupo: os que ficam de fora nunca
## dividiriam célula com ninguém (não formam par). A lista de pares sai
## IDÊNTICA, na mesma ordem (o resto da grade é o mesmo); só faz menos conta.
## Chave da célula num inteiro (mais rápido que Vector3i no dicionário).
static func find_pairs(chains: Array, groups: PackedInt32Array, margin: float) -> Array:
	var nch := chains.size()
	# 1) células de cada segmento e a caixa (em células) de cada cadeia
	var celulas: Array = []          ## por cadeia: PackedInt32Array [cx0,cy0,cz0,cx1,cy1,cz1, ...] (vazio = fora)
	var caixa := PackedInt32Array()  ## por cadeia: cx0,cy0,cz0,cx1,cy1,cz1
	caixa.resize(nch * 6)
	var tem := PackedByteArray()
	tem.resize(nch)
	var m := Vector3.ONE * margin
	# D-325: antes de montar as células de cada pedaço, a caixa (em metros) de
	# cada cadeia: a cadeia cuja caixa (com a margem) não chega perto da de
	# nenhuma de outro grupo não tem par possível e fica fora da grade (antes
	# as células de todos os pedaços de todas as cadeias eram calculadas a cada
	# passo: metade do tempo do contato no celular).
	var perto := PackedByteArray()
	perto.resize(nch)
	var bmin := PackedVector3Array()
	var bmax := PackedVector3Array()
	bmin.resize(nch)
	bmax.resize(nch)
	for ci in nch:
		var c: ParticleChain = chains[ci]
		var ps := c.pos
		if ps.is_empty():
			bmin[ci] = Vector3.INF
			bmax[ci] = -Vector3.INF
			continue
		var lo := ps[0]
		var hi := ps[0]
		for v in ps:
			lo = lo.min(v)
			hi = hi.max(v)
		if not (lo.is_finite() and hi.is_finite()):
			perto[ci] = 1   # física estourada: deixa a conta de sempre decidir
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
	for ci in nch:
		var c: ParticleChain = chains[ci]
		var n := c.pos.size() - 1
		if perto[ci] == 0:
			celulas.append(PackedInt32Array())
			tem[ci] = 0
			continue
		var cel := PackedInt32Array()
		cel.resize(maxi(n, 0) * 6)
		var bx0 := 2147483647
		var by0 := 2147483647
		var bz0 := 2147483647
		var bx1 := -2147483647
		var by1 := -2147483647
		var bz1 := -2147483647
		for i in n:
			var lo := c.pos[i].min(c.pos[i + 1]) - m
			var hi := c.pos[i].max(c.pos[i + 1]) + m
			# D-151: um pedaço gigante (física estourada) cobriria milhões de
			# células e travaria o jogo: fica fora do contato neste passo
			var ext := hi - lo
			if ext.x > 60.0 or ext.y > 60.0 or ext.z > 60.0 or not ext.is_finite():
				cel[i * 6] = 1
				cel[i * 6 + 3] = 0   # x1 < x0: marca "fora"
				continue
			var cx0 := floori(lo.x / CELL)
			var cy0 := floori(lo.y / CELL)
			var cz0 := floori(lo.z / CELL)
			var cx1 := floori(hi.x / CELL)
			var cy1 := floori(hi.y / CELL)
			var cz1 := floori(hi.z / CELL)
			cel[i * 6] = cx0
			cel[i * 6 + 1] = cy0
			cel[i * 6 + 2] = cz0
			cel[i * 6 + 3] = cx1
			cel[i * 6 + 4] = cy1
			cel[i * 6 + 5] = cz1
			bx0 = mini(bx0, cx0)
			by0 = mini(by0, cy0)
			bz0 = mini(bz0, cz0)
			bx1 = maxi(bx1, cx1)
			by1 = maxi(by1, cy1)
			bz1 = maxi(bz1, cz1)
		celulas.append(cel)
		tem[ci] = 1 if bx0 <= bx1 else 0
		caixa[ci * 6] = bx0
		caixa[ci * 6 + 1] = by0
		caixa[ci * 6 + 2] = bz0
		caixa[ci * 6 + 3] = bx1
		caixa[ci * 6 + 4] = by1
		caixa[ci * 6 + 5] = bz1
	# 2) para cada cadeia, as cadeias de outro grupo cuja caixa toca a dela
	var vizinhas: Array = []
	vizinhas.resize(nch)
	for ci in nch:
		var lista := PackedInt32Array()
		if tem[ci] == 1:
			for cj in nch:
				if cj == ci or tem[cj] == 0 or groups[cj] == groups[ci]:
					continue
				if caixa[ci * 6] > caixa[cj * 6 + 3] or caixa[cj * 6] > caixa[ci * 6 + 3]:
					continue
				if caixa[ci * 6 + 1] > caixa[cj * 6 + 4] or caixa[cj * 6 + 1] > caixa[ci * 6 + 4]:
					continue
				if caixa[ci * 6 + 2] > caixa[cj * 6 + 5] or caixa[cj * 6 + 2] > caixa[ci * 6 + 5]:
					continue
				lista.append(cj)
		vizinhas[ci] = lista
	# 3) a grade, como antes, só com os segmentos que podem formar par
	var grid := {}
	var pairs: Array = []
	var seen := {}
	for ci in nch:
		var viz: PackedInt32Array = vizinhas[ci]
		if viz.is_empty():
			continue
		var cel: PackedInt32Array = celulas[ci]
		var gci := groups[ci]
		var base_ci := ci * 100000
		for i in cel.size() / 6:
			var o := i * 6
			var cx0 := cel[o]
			var cx1 := cel[o + 3]
			if cx1 < cx0:
				continue
			var cy0 := cel[o + 1]
			var cz0 := cel[o + 2]
			var cy1 := cel[o + 4]
			var cz1 := cel[o + 5]
			var toca := false
			for cj in viz:
				var q := cj * 6
				if cx0 <= caixa[q + 3] and caixa[q] <= cx1 \
						and cy0 <= caixa[q + 4] and caixa[q + 1] <= cy1 \
						and cz0 <= caixa[q + 5] and caixa[q + 2] <= cz1:
					toca = true
					break
			if not toca:
				continue
			var key_seg := base_ci + i
			var pk0 := key_seg * 1000000
			for x in range(cx0, cx1 + 1):
				var kx := (x + 1048576) << 42
				for y in range(cy0, cy1 + 1):
					var kxy := kx | ((y + 1048576) << 21)
					for z in range(cz0, cz1 + 1):
						var key := kxy | (z + 1048576)
						var cell = grid.get(key)
						if cell != null:
							for other: int in cell:
								var oc: int = other / 100000
								if groups[oc] == gci:
									continue
								var pk := pk0 + other
								if seen.has(pk):
									continue
								seen[pk] = true
								pairs.append([oc, other % 100000, ci, i])
							(cell as Array).append(key_seg)
						else:
							grid[key] = [key_seg]
	return pairs
