extends "res://tests/test_case.gd"
## D-187: otimizações da física com resultado IDÊNTICO. Aqui ficam as versões
## antigas (de referência) e o teste compara bit a bit com as novas.

const CELL := 2.0


## A busca de pares de antes da D-187 (grade com todos os segmentos).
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
			chains.append(c)
			groups.append(rng.randi_range(0, maxi(1, n / 2)))
		var margem := rng.randf_range(0.04, 1.5)
		var velho := _pares_antigo(chains, groups, margem)
		var novo := LineContact.find_pairs(chains, groups, margem)
		assert_eq(novo, velho, "rodada %d: mesmos pares, na mesma ordem (%d pares)" % [rodada, velho.size()])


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
