extends "res://tests/test_case.gd"
## D-329: física mais leve com o mesmo resultado nos obstáculos: a grade das
## formas em células de 4 m (eram 8) e o fio entrando na grade dos pontos só
## com o raio dele. Compara com a cópia do Obstacles de antes.

const Bairro := preload("res://game/world/bairro.gd")
const Antes := preload("res://tests/helpers/obstacles_antes_d329.gd")


func _copia_antiga(o: Obstacles) -> RefCounted:
	var r = Antes.new()
	for c in o.caixas:
		var mn: Vector3 = c[0]
		var mx: Vector3 = c[1]
		r.add_caixa((mn + mx) * 0.5, mx - mn, float(c[2]))
	for b in o.bolas:
		r.add_bola(b[0], float(b[1]), float(b[2]))
	for h in o.hastes:
		r.add_haste(h[0], h[1], float(h[2]), float(h[3]))
	for t in o.telhados:
		var mn: Vector3 = t[0]
		var mx: Vector3 = t[1]
		var ax := bool(t[2])
		var base := Vector3((mn.x + mx.x) * 0.5, mn.y, (mn.z + mx.z) * 0.5)
		r.add_telhado(base, float(t[4]) * 2.0, float(t[3]), (mx.x - mn.x) if ax else (mx.z - mn.z), ax, float(t[5]))
	for f in o.fios:
		r.add_fio(f[0], f[1])
	return r


func _novo_na_mesma_ordem(o: Obstacles) -> Obstacles:
	var r := Obstacles.new()
	for c in o.caixas:
		var mn: Vector3 = c[0]
		var mx: Vector3 = c[1]
		r.add_caixa((mn + mx) * 0.5, mx - mn, float(c[2]))
	for b in o.bolas:
		r.add_bola(b[0], float(b[1]), float(b[2]))
	for h in o.hastes:
		r.add_haste(h[0], h[1], float(h[2]), float(h[3]))
	for t in o.telhados:
		var mn: Vector3 = t[0]
		var mx: Vector3 = t[1]
		var ax := bool(t[2])
		var base := Vector3((mn.x + mx.x) * 0.5, mn.y, (mn.z + mx.z) * 0.5)
		r.add_telhado(base, float(t[4]) * 2.0, float(t[3]), (mx.x - mn.x) if ax else (mx.z - mn.z), ax, float(t[5]))
	for f in o.fios:
		r.add_fio(f[0], f[1])
	return r


func test_obstaculos_iguais_aos_de_antes() -> void:
	for mapa in ["bairro", "praia"]:
		var raiz := Node3D.new()
		Bairro.criar(raiz, 6, 7, mapa)
		var novo := _novo_na_mesma_ordem(Bairro.obstaculos)
		var velho = _copia_antiga(Bairro.obstaculos)
		raiz.free()
		var rng := RandomNumberGenerator.new()
		rng.seed = 329
		var lim := Rect2(-90, -90, 180, 180)
		var tocou := 0
		for k in 20000:
			var p := Vector3(rng.randf_range(lim.position.x, lim.end.x), rng.randf_range(-0.5, 16.0), rng.randf_range(lim.position.y, lim.end.y))
			var a: Array = novo.contato(p)
			var b: Array = velho.contato(p)
			if a != b:
				assert_eq(a, b, "%s: contato igual em %s" % [mapa, p])
				return
			if not a.is_empty():
				tocou += 1
			var q := p + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
			assert_eq(novo.resolver_n(p, q), velho.resolver_n(p, q), "%s: empurrão igual" % mapa)
		# segmentos de linha perto dos fios (o enrosco no fio)
		var no_fio := 0
		for k in 6000:
			var f: Array = novo.fios[rng.randi() % novo.fios.size()]
			var c: Vector3 = (f[0] as Vector3).lerp(f[1], rng.randf()) + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.5, 1.5))
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.2, 1.2)
			var a2: Array = novo.contato_segmento_fio(c - d, c + d)
			var b2: Array = velho.contato_segmento_fio(c - d, c + d)
			if a2 != b2:
				assert_eq(a2, b2, "%s: fio igual" % mapa)
				return
			if not a2.is_empty():
				no_fio += 1
		print("      [%s] %d pontos encostando, %d segmentos no fio: iguais aos de antes" % [mapa, tocou, no_fio])
		assert_true(tocou > 200 and no_fio > 50, "o teste passou por encostos de verdade")


## A linha que atravessou a outra no subpasso (estava de um lado no começo,
## está do outro agora, já longe) continua na lista de pares: o contato
## confere a travessia com o prev e devolve a linha para o lado de antes.
func test_par_que_atravessou_no_subpasso_entra() -> void:
	var a := ParticleChain.new(ParticleChain.Kind.LINE, Vector3(-3, 2, 0), Vector3(3, 2, 0), 6, 0.05, 0.0005, 0.001, 1.0)
	var b := ParticleChain.new(ParticleChain.Kind.LINE, Vector3(0, -1, 0.3), Vector3(0, 5, 0.3), 6, 0.05, 0.0005, 0.001, 1.0)
	# b estava a 30 cm na frente de a; agora está 30 cm atrás (passou por ela)
	b.prev = b.pos.duplicate()
	for i in b.size():
		b.pos[i].z = -0.3
	var pares := LineContact.find_pairs([a, b], PackedInt32Array([0, 1]), 0.04)
	assert_false(pares.is_empty(), "o par que atravessou entra na lista")
	a.medir_mov_max()
	b.medir_mov_max()
	var forca := 0.0
	for p in pares:
		forca = maxf(forca, LineContact.solve_pair(a, p[1], b, p[3], 0.02, 1.0 / 180.0, 0.0))
	assert_true(forca > 0.0, "e o contato devolve a linha (força %.2f)" % forca)
