extends "res://tests/test_case.gd"
## D-187: otimizações da física com resultado IDÊNTICO. Aqui ficam as versões
## antigas (de referência) e o teste compara bit a bit com as novas.

const CELL := 2.0


## A busca de pares de antes da D-187 (grade com todos os segmentos).
## D-329: a linha que atravessou a outra no subpasso (prev de um lado, pos do
## outro) também entra; ver test_d329_fisica_leve.
static func _pares_antigo(chains: Array, groups: PackedInt32Array, margin: float) -> Array:
	var grid := {}
	var pairs: Array = []
	var seen := {}
	for ci in chains.size():
		var c: ParticleChain = chains[ci]
		for i in c.pos.size() - 1:
			var lo := c.pos[i].min(c.pos[i + 1]) - Vector3.ONE * margin
			var hi := c.pos[i].max(c.pos[i + 1]) + Vector3.ONE * margin
			var ext := hi - lo
			if ext.x > 60.0 or ext.y > 60.0 or ext.z > 60.0 or not ext.is_finite():
				continue
			var key_seg := ci * 100000 + i
			for x in range(floori(lo.x / CELL), floori(hi.x / CELL) + 1):
				for y in range(floori(lo.y / CELL), floori(hi.y / CELL) + 1):
					for z in range(floori(lo.z / CELL), floori(hi.z / CELL) + 1):
						var key := Vector3i(x, y, z)
						if grid.has(key):
							var cell: Array = grid[key]
							for other: int in cell:
								var oc: int = other / 100000
								if groups[oc] == groups[ci]:
									continue
								var pk := key_seg * 1000000 + other
								if seen.has(pk):
									continue
								seen[pk] = true
								pairs.append([oc, other % 100000, ci, i])
							cell.append(key_seg)
						else:
							grid[key] = [key_seg]
	return pairs


func test_busca_de_pares_identica_a_antiga() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 187
	for rodada in 30:
		var chains: Array = []
		var groups := PackedInt32Array()
		var n := rng.randi_range(2, 14)
		for k in n:
			var a := Vector3(rng.randf_range(-30, 30), rng.randf_range(0, 40), rng.randf_range(-30, 30))
			var b := a + Vector3(rng.randf_range(-40, 40), rng.randf_range(-10, 40), rng.randf_range(-40, 40))
			var c := ParticleChain.new(ParticleChain.Kind.LINE, a, b, rng.randi_range(3, 40), 0.05, 0.0005, 0.001, 1.0)
			for i in c.size():
				c.pos[i] += Vector3(rng.randf_range(-2, 2), rng.randf_range(-2, 2), rng.randf_range(-2, 2))
			if rng.randf() < 0.05:
				c.pos[1] += Vector3(200, 0, 0)   # pedaço gigante (fica fora)
			c.prev = c.pos.duplicate()   # D-329: parado no subpasso (a busca antiga não olhava o prev)
			chains.append(c)
			groups.append(rng.randi_range(0, maxi(1, n / 2)))
		var margem := rng.randf_range(0.04, 1.5)
		var velho := _pares_antigo(chains, groups, margem)
		var novo := LineContact.find_pairs(chains, groups, margem)
		# D-325/D-329: a busca nova só devolve os pares cujas caixas (com a
		# margem) se tocam de verdade; a antiga juntava também os que só caíam
		# na mesma célula de 2 m (longe demais para encostar no passo). Todo par
		# novo estava na lista antiga, na mesma ordem; os que saíram estão longe.
		var sobra: Array = []
		for pr in velho:
			if novo.has(pr):
				sobra.append(pr)
			else:
				var ca: ParticleChain = chains[int(pr[0])]
				var cb: ParticleChain = chains[int(pr[2])]
				var i := int(pr[1])
				var j := int(pr[3])
				var par := Geometry3D.get_closest_points_between_segments(ca.pos[i], ca.pos[i + 1], cb.pos[j], cb.pos[j + 1])
				var d := (par[0] as Vector3).distance_to(par[1])
				assert_true(d > margem, "rodada %d: o par que saiu estava longe (%.2f m > margem %.2f)" % [rodada, d, margem])
		assert_eq(novo, sobra, "rodada %d: os pares que ficaram são os mesmos, na mesma ordem (%d de %d)" % [rodada, novo.size(), velho.size()])
		# e nenhum par que encosta de verdade ficou de fora
		for ci in chains.size():
			for cj in range(ci + 1, chains.size()):
				if groups[ci] == groups[cj]:
					continue
				var ca2: ParticleChain = chains[ci]
				var cb2: ParticleChain = chains[cj]
				for i in ca2.size() - 1:
					for j in cb2.size() - 1:
						var la := ca2.pos[i].min(ca2.pos[i + 1])
						var ha := ca2.pos[i].max(ca2.pos[i + 1])
						var lb := cb2.pos[j].min(cb2.pos[j + 1])
						var hb := cb2.pos[j].max(cb2.pos[j + 1])
						if (ha - la).length() > 60.0 or (hb - lb).length() > 60.0:
							continue
						var pp := Geometry3D.get_closest_points_between_segments(ca2.pos[i], ca2.pos[i + 1], cb2.pos[j], cb2.pos[j + 1])
						if (pp[0] as Vector3).distance_to(pp[1]) < margem and not novo.has([ci, i, cj, j]):
							assert_true(false, "rodada %d: par perto (%d,%d)-(%d,%d) ficou de fora" % [rodada, ci, i, cj, j])
							return


## O vento de antes da D-187 (modos lidos do Array).
static func _vento_antigo(w: WindField, pos: Vector3, t: float) -> Vector3:
	var h := maxf(pos.y, WindField.ALTURA_MINIMA)
	var s := w.base_speed(t) * pow(h / WindField.ALTURA_REFERENCIA, WindField.EXPOENTE_PERFIL)
	var v := w.direction.normalized() * s
	if w.turbulence > 0.0:
		var d := Vector3.ZERO
		for m in w._modes:
			var dir_m: Vector3 = m[0]
			var k_m: Vector3 = m[3]
			d += dir_m * sin(float(m[1]) * t + float(m[2]) + k_m.dot(pos))
		v += d * (w.turbulence * s / 1.7)
	return v


func test_vento_identico_ao_antigo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var w := WindField.new(5.5, 0.2, 3)
	w.set_gust(4.0, 7.0, 2.0)
	for k in 2000:
		var t := rng.randf_range(0.0, 20.0)
		var p := Vector3(rng.randf_range(-80, 80), rng.randf_range(-1, 90), rng.randf_range(-80, 80))
		var a := w.sample(p, t)
		var b := _vento_antigo(w, p, t)
		if a != b:
			assert_eq(a, b, "vento igual em %s, t=%.3f" % [p, t])
			return
		# o mesmo instante de novo (a parte do tempo fica guardada)
		assert_eq(w.sample(p + Vector3.ONE, t), _vento_antigo(w, p + Vector3.ONE, t))
	w.speed = 8.0   # mudar o vento no meio vale na hora
	assert_eq(w.sample(Vector3(0, 20, 0), 3.0), _vento_antigo(w, Vector3(0, 20, 0), 3.0))


## D-191: alcance máximo, obstáculos e placa plana iguais aos de antes.
func test_alcance_maximo_identico() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 191
	for rodada in 40:
		var c := ParticleChain.new(ParticleChain.Kind.LINE, Vector3.ZERO, Vector3(5, 20, -30), rng.randi_range(4, 50), 0.05, 0.0005, 0.001, 1.0)
		for i in c.size():
			c.pos[i] += Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), rng.randf_range(-3, 3))
		var velho := c.pos.duplicate()
		var anchor := velho[0]
		var limit := 0.0
		for i in range(1, velho.size()):
			limit += c.rest[i - 1]
			var d := velho[i] - anchor
			var dist := d.length()
			if dist > limit:
				velho[i] = anchor + d * (limit / dist)
		c.solve_max_reach()
		assert_eq(c.pos, velho, "rodada %d" % rodada)


func test_obstaculos_identicos() -> void:
	var obs := Obstacles.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 30:
		obs.add_caixa(Vector3(rng.randf_range(-40, 40), rng.randf_range(1, 6), rng.randf_range(-40, 40)), Vector3(rng.randf_range(2, 9), rng.randf_range(2, 9), rng.randf_range(2, 9)))
	for k in 10:
		obs.add_bola(Vector3(rng.randf_range(-40, 40), rng.randf_range(2, 9), rng.randf_range(-40, 40)), rng.randf_range(0.5, 3.0))
	for rodada in 20:
		var c := ParticleChain.new(ParticleChain.Kind.LINE, Vector3(rng.randf_range(-40, 0), 1, rng.randf_range(-40, 0)), Vector3(rng.randf_range(0, 40), 12, rng.randf_range(0, 40)), 60, 0.05, 0.0005, 0.001, 1.0)
		for i in c.size():
			c.prev[i] = c.pos[i] + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
		var velho := c.pos.duplicate()
		for i in velho.size():
			if c.inv_mass[i] == 0.0 or velho[i].y > obs.altura_max:
				continue
			velho[i] = obs.resolver(velho[i], c.prev[i])
		c.solve_obstacles(obs)
		assert_eq(c.pos, velho, "rodada %d" % rodada)


func test_placa_plana_escrita_igual() -> void:
	for k in 2001:
		var s := -1.0 + k * 0.001
		var s_a := absf(s)
		var c_a := sqrt(maxf(0.0, 1.0 - s_a * s_a))
		assert_eq(FlatPlate.A_LIFT * s_a * c_a + FlatPlate.CN_90 * s_a * s_a, FlatPlate.normal_coefficient(s))
