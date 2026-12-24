extends Node3D
## D-127: rua viva. Carros, motos e bicicletas circulando pelo anel de ruas
## do bairro (mão inglesa não: no Brasil anda pela direita), pedestres nas
## calçadas (sozinhos, em dupla, com criança, com carrinho de bebê, com
## cachorro), cachorros soltos perto das casas. Tudo leve: caminhos fixos
## (sem atravessar casa), para quando tem alguém na frente, e quem está
## longe da câmera não é animado.
##
## Os veículos estacionados ficam na lista `estacionados`: o jogador pode
## montar/entrar e dirigir (livre.gd).

const Veiculo := preload("res://game/vida/veiculo.gd")
const Cachorro := preload("res://game/vida/cachorro.gd")
const Gaiola := preload("res://game/vida/gaiola.gd")
const Pessoa := preload("res://game/world/pessoa.gd")
const Bairro := preload("res://game/world/bairro.gd")

## anel de ruas (centro das pistas), nos cantos uma curva redonda
const CANTOS := [Vector2(-56.0, 30.0), Vector2(66.0, 30.0), Vector2(66.0, -58.0), Vector2(-56.0, -58.0)]
const RAIO_CURVA := 7.0
const FAIXA := 2.0          ## m do centro da rua até o meio da faixa
const CALCADA := 5.2        ## m do centro da rua até o meio da calçada
const CORES_CARRO := [Color(0.85, 0.85, 0.86), Color(0.12, 0.12, 0.13), Color(0.7, 0.08, 0.08), Color(0.1, 0.25, 0.6),
	Color(0.55, 0.56, 0.58), Color(0.95, 0.95, 0.95), Color(0.15, 0.4, 0.2), Color(0.85, 0.6, 0.1)]

var veiculos: Array = []      ## [{v: Veiculo, sentido, s, vel, vdes}]
var estacionados: Array = []  ## Veiculo
var gaiolas: Array = []       ## D-150: pedestres com gaiola de passarinho
var parados: Array = []      ## D-272: atendentes das lojinhas e vendedores dos carrinhos [{p, olha}]
var bicicletas_encostadas: Array = []   ## D-272: Veiculo (só enfeite)
var pedestres: Array = []     ## [{p, laco, s, vel, sentido, lado, crianca, carrinho, cao, dono}]
var caes: Array = []          ## [{c, modo, ...}]
var _caminhos: Array = []     ## [faixa sentido 0, faixa sentido 1] -> {"pts", "s", "total"}
var _calcadas: Array = []     ## [de fora, de dentro]
var _rng := RandomNumberGenerator.new()
var camera: Camera3D
## quem o trânsito respeita (o jogador a pé ou dirigindo)
var jogador_pos := Vector3(9999, 0, 9999)
var jogador_veiculo: Node3D


var _mundo: MundoSolido
var _quadro_anim := 0
var v_ultima := Vector3.ZERO


func montar(qualidade: String, mundo: MundoSolido) -> void:
	_rng.seed = 4242
	_mundo = mundo
	_caminhos = [_laco(1.0, FAIXA), _laco(-1.0, FAIXA)]
	_calcadas = [_laco(1.0, CALCADA, 2.5), _laco(1.0, -CALCADA, 2.5)]
	var leve := qualidade == "leve"
	var medio := qualidade == "medio"
	var n_carros := 4 if leve else (6 if medio else 10)
	var n_motos := 2 if leve else (3 if medio else 4)
	var n_bikes := 2 if leve else (3 if medio else 4)
	var lista: Array = []
	for i in n_carros:
		lista.append(Veiculo.CARRO)
	for i in n_motos:
		lista.append(Veiculo.MOTO)
	for i in n_bikes:
		lista.append(Veiculo.BICICLETA)
	_montar_faixas()
	for i in lista.size():
		var tipo: String = lista[i]
		var v: Node3D = Veiculo.new()
		add_child(v)
		v.call("construir", tipo, CORES_CARRO[_rng.randi() % CORES_CARRO.size()])
		v.set("no_transito", true)
		v.set("parado_na_rua", false)
		var vdes := 9.0 if tipo == Veiculo.CARRO else (10.5 if tipo == Veiculo.MOTO else 4.5)
		var ent := {"v": v, "tipo": tipo, "f": 0, "s": 0.0, "vel": 0.0, "andou": 0.0, "pausa": 0.0,
			"vdes": vdes * _rng.randf_range(0.8, 1.15), "fase": _rng.randf() * TAU, "fora": true, "cruz": -1}
		# D-133: todo veículo do trânsito tem gente dirigindo/pedalando
		if Pessoa.disponivel():
			var mods := _modelos_disponiveis()
			var todos: Array = (mods["homens"] as Array) + (mods["mulheres"] as Array)
			ent["piloto"] = _pessoa(String(todos[_rng.randi() % todos.size()]))
		veiculos.append(ent)
		# D-137: começa espalhado pelas ruas (cada um numa rua e num ponto)
		_entrar(ent, true)
	# estacionados perto da sua laje (para pegar e sair andando)
	for e in [[Veiculo.BICICLETA, Vector3(7.6, 0.0, -2.5), 0.0, Color(0.1, 0.55, 0.85)],
			[Veiculo.MOTO, Vector3(-6.8, 0.0, -2.0), PI, Color(0.75, 0.1, 0.1)],
			[Veiculo.CARRO, Vector3(-1.5, 0.0, -9.0), PI * 0.5, Color(0.95, 0.75, 0.15)]]:
		var pv: Node3D = Veiculo.new()
		add_child(pv)
		pv.call("construir", e[0], e[3])
		pv.position = e[1]
		pv.position.y = Bairro.chao_y(pv.position.x, pv.position.z)   # D-152
		pv.set("rumo", e[2])
		pv.rotation.y = e[2]
		estacionados.append(pv)
	_pedestres(leve, mundo, medio)
	_vida_parada(leve, medio)


## caminho fechado em volta do anel, deslocado para a direita do sentido
func _laco(sentido: float, desloca: float, raio := RAIO_CURVA) -> Dictionary:
	var cantos: Array = CANTOS.duplicate()
	if sentido < 0.0:
		cantos.reverse()
	var pts := PackedVector2Array()
	var n := cantos.size()
	for i in n:
		var a: Vector2 = cantos[(i - 1 + n) % n]
		var b: Vector2 = cantos[i]
		var c: Vector2 = cantos[(i + 1) % n]
		var d1 := (b - a).normalized()
		var d2 := (c - b).normalized()
		var r1 := Vector2(-d1.y, d1.x)
		var r2 := Vector2(-d2.y, d2.x)
		# curva redonda no canto (deslocada para o lado da faixa)
		var p_in := b - d1 * raio + r1 * desloca
		var p_out := b + d2 * raio + r2 * desloca
		var controle := b + (r1 + r2) * desloca
		for k in 9:
			var t := float(k) / 8.0
			pts.append(p_in.lerp(controle, t).lerp(controle.lerp(p_out, t), t))
	var s := PackedFloat32Array()
	var total := 0.0
	for i in pts.size():
		s.append(total)
		total += pts[i].distance_to(pts[(i + 1) % pts.size()])
	return {"pts": pts, "s": s, "total": total}


func _no_laco(cam: Dictionary, s: float) -> Array:
	var pts: PackedVector2Array = cam["pts"]
	var ss: PackedFloat32Array = cam["s"]
	var total: float = cam["total"]
	s = fposmod(s, total)
	var i := ss.bsearch(s, true) - 1
	i = clampi(i, 0, pts.size() - 1)
	var a := pts[i]
	var b := pts[(i + 1) % pts.size()]
	var seg := ss[i + 1] - ss[i] if i + 1 < ss.size() else total - ss[i]
	var t := clampf((s - ss[i]) / maxf(seg, 1e-4), 0.0, 1.0)
	var p := a.lerp(b, t)
	var d := (b - a).normalized()
	return [Vector3(p.x, Bairro.chao_y(p.x, p.y), p.y), atan2(-d.x, -d.y)]


var custo_us := 0   ## D-137: tempo gasto (para a linha de desempenho)


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	var cam_pos := camera.global_position if camera != null else Vector3.ZERO
	_trafego(delta)
	_andar_pedestres(delta, cam_pos)
	_conversar(delta, cam_pos)
	_parados_passo(delta, cam_pos)
	for c in caes:
		var d: Dictionary = c
		(d["c"] as Node3D).call("passo", delta, cam_pos)
	custo_us += Time.get_ticks_usec() - t0


# ---------------- D-137: trânsito de passagem ----------------
# Cada rua tem duas faixas (mão para a direita). O veículo entra numa ponta
# da rua (longe da câmera), atravessa o bairro e sai na outra; depois volta
# por outra rua, outro sentido, outra velocidade. No cruzamento só passa um
# eixo de cada vez (sem bater); às vezes para um pouco antes de cruzar,
# varia a velocidade, e bicicleta e moto param na beira um tempinho.

var _faixas: Array = []   ## {"o": início, "d": direção, "len", "eixo": 0 (x) / 1 (z)}
var _cruzes: Array = []   ## Rect2 dos cruzamentos (x, z)
var _t := 0.0


func _montar_faixas() -> void:
	_faixas.clear()
	_cruzes.clear()
	var ruas: Array = Bairro._ruas
	for r in ruas:
		var rv: Vector4 = r
		if rv.x < -500.0:
			var c := (rv.z + rv.w) * 0.5
			for sentido in [1.0, -1.0]:
				var x0 := -130.0 if sentido > 0.0 else 135.0
				_faixas.append({"o": Vector3(x0, 0.0, c), "d": Vector3(sentido, 0.0, 0.0), "len": 265.0, "eixo": 0})
		else:
			var c := (rv.x + rv.y) * 0.5
			var z0 := maxf(rv.z + 1.0, -135.0)
			var z1 := minf(rv.w - 1.0, 90.0)
			for sentido in [1.0, -1.0]:
				_faixas.append({"o": Vector3(c, 0.0, z0 if sentido > 0.0 else z1), "d": Vector3(0.0, 0.0, sentido), "len": z1 - z0, "eixo": 1})
	for a in ruas:
		var ra: Vector4 = a
		if ra.x >= -500.0:
			continue
		for b in ruas:
			var rb: Vector4 = b
			if rb.x < -500.0:
				continue
			if rb.z <= ra.w + 0.5 and rb.w >= ra.z - 0.5:
				_cruzes.append(Rect2(rb.x - 1.5, ra.z - 1.5, rb.y - rb.x + 3.0, ra.w - ra.z + 3.0))


## Onde fica (centro, rumo) o veículo na faixa f, a s metros do começo.
func _na_faixa(e: Dictionary) -> Vector3:
	var f: Dictionary = _faixas[int(e["f"])]
	var d: Vector3 = f["d"]
	var direita := Vector3(-d.z, 0.0, d.x)
	var lado := FAIXA
	if String(e["tipo"]) == Veiculo.BICICLETA:
		lado = FAIXA + 0.9 + sin(_t * 0.7 + float(e["fase"])) * 0.15
	elif String(e["tipo"]) == Veiculo.MOTO:
		lado = FAIXA + 0.5 * sin(_t * 0.23 + float(e["fase"]))
	if float(e["pausa"]) > 0.0 and String(e["tipo"]) != Veiculo.CARRO:
		lado = FAIXA + 1.5
	return (f["o"] as Vector3) + d * float(e["s"]) + direita * lado


## Metros até entrar no cruzamento r indo de pos na direção d (ou 999).
func _ate_o_cruzamento(r: Rect2, pos: Vector3, d: Vector3) -> float:
	if absf(d.x) > 0.5:
		if pos.z < r.position.y or pos.z > r.end.y:
			return 999.0
		var dx := (r.position.x - pos.x) if d.x > 0.0 else (pos.x - r.end.x)
		return dx if dx >= 0.0 else 999.0
	if pos.x < r.position.x or pos.x > r.end.x:
		return 999.0
	var dz := (r.position.y - pos.z) if d.z > 0.0 else (pos.z - r.end.y)
	return dz if dz >= 0.0 else 999.0


## Põe o veículo numa ponta de rua (ou espalhado, no começo do jogo).
func _entrar(e: Dictionary, espalhado := false) -> bool:
	var cam_pos := camera.global_position if camera != null else Vector3(9999.0, 0.0, 9999.0)
	for tent in 12:
		var fi := _rng.randi() % _faixas.size()
		var f: Dictionary = _faixas[fi]
		var s0 := _rng.randf_range(10.0, float(f["len"]) - 20.0) if espalhado else 0.0
		var p := (f["o"] as Vector3) + (f["d"] as Vector3) * s0
		if not espalhado and p.distance_to(cam_pos) < 40.0:
			continue
		var no_cruz := false
		for r in _cruzes:
			if (r as Rect2).grow(10.0).has_point(Vector2(p.x, p.z)):
				no_cruz = true
		if espalhado and no_cruz:
			continue
		var livre := true
		for o in veiculos:
			if o != e and not bool(o["fora"]) and int(o["f"]) == fi and absf(float(o["s"]) - s0) < 14.0:
				livre = false
		if not livre:
			continue
		e["f"] = fi
		e["s"] = s0
		e["vel"] = float(e["vdes"]) * 0.7
		e["fora"] = false
		e["cruz"] = -1
		(e["v"] as Node3D).visible = true
		var pos := _na_faixa(e)
		var d: Vector3 = f["d"]
		var v: Node3D = e["v"]
		v.position = Vector3(pos.x, Bairro.chao_y(pos.x, pos.z), pos.z)
		v.set("rumo", atan2(-d.x, -d.z))
		v.rotation.y = atan2(-d.x, -d.z)
		return true
	return false


func _trafego(dt: float) -> void:
	_t += dt
	for i in veiculos.size():
		var e: Dictionary = veiculos[i]
		var v: Node3D = e["v"]
		if bool(e["fora"]):
			v.visible = false
			if e.has("piloto"):
				(e["piloto"] as Node3D).visible = false
			e["pausa"] = float(e["pausa"]) - dt
			if float(e["pausa"]) <= 0.0 and not _entrar(e):
				e["pausa"] = 0.5
			continue
		var f: Dictionary = _faixas[int(e["f"])]
		var d: Vector3 = f["d"]
		var pos := _na_faixa(e)
		# quem está na frente (veículo no mesmo sentido, o jogador, estacionados)
		var vao := 999.0
		for j in veiculos.size():
			var o: Dictionary = veiculos[j]
			if j == i or bool(o["fora"]):
				continue
			var po: Vector3 = (o["v"] as Node3D).position
			var rel := po - pos
			var na_frente := rel.dot(d)
			var lado := absf(rel.x * d.z - rel.z * d.x)
			var fo: Dictionary = _faixas[int(o["f"])]
			if na_frente > 0.0 and na_frente < 16.0 and lado < 1.7 and (fo["d"] as Vector3).dot(d) > 0.5:
				vao = minf(vao, na_frente)
		var obst := [jogador_pos]
		if jogador_veiculo != null and is_instance_valid(jogador_veiculo):
			obst.append(jogador_veiculo.position)
		for est in estacionados:
			obst.append((est as Node3D).position)
		for o in obst:
			var rel: Vector3 = (o as Vector3) - pos
			var na_frente := rel.dot(d)
			var lado := absf(rel.x * d.z - rel.z * d.x)
			if na_frente > 0.0 and na_frente < 14.0 and lado < 1.8:
				vao = minf(vao, na_frente)
		# cruzamento: só um eixo de cada vez; às vezes para para olhar
		var dentro := -1
		var adiante := -1
		var dist_cruz := 999.0
		for k in _cruzes.size():
			var r: Rect2 = _cruzes[k]
			if r.has_point(Vector2(pos.x, pos.z)):
				dentro = k
			else:
				var dd := _ate_o_cruzamento(r, pos, d)
				if dd < 16.0 and dd < dist_cruz:
					dist_cruz = dd
					adiante = k
		e["cruz"] = dentro
		if adiante >= 0 and dentro < 0:
			var ocupado := false
			for o in veiculos:
				if o != e and not bool(o["fora"]) and int(o["cruz"]) == adiante and int((_faixas[int(o["f"])] as Dictionary)["eixo"]) != int(f["eixo"]):
					ocupado = true
			if ocupado:
				vao = minf(vao, dist_cruz + 4.0)   # para 2,5 m antes
			elif dist_cruz <= 4.5:
				e["cruz"] = adiante   # reserva: o outro eixo espera
			elif dist_cruz < 8.0 and not e.has("olhou_%d" % adiante):
				e["olhou_%d" % adiante] = true
				if _rng.randf() < 0.25:
					e["pausa"] = _rng.randf_range(0.6, 1.8)
		# pausa: para (bicicleta/moto encostam na beira)
		var vdes: float = float(e["vdes"]) * (1.0 + 0.12 * sin(_t * 0.25 + float(e["fase"])))
		if float(e["pausa"]) > 0.0:
			e["pausa"] = float(e["pausa"]) - dt
			vdes = 0.0
		elif String(e["tipo"]) != Veiculo.CARRO and _rng.randf() < dt * 0.01 and dentro < 0 and adiante < 0:
			e["pausa"] = _rng.randf_range(2.0, 6.0)
		vdes = minf(vdes, maxf(0.0, (vao - 6.5) * 0.9))
		var vel: float = e["vel"]
		vel = move_toward(vel, vdes, (3.0 if vdes > vel else 7.0) * dt)
		e["vel"] = vel
		e["s"] = float(e["s"]) + vel * dt
		e["andou"] = float(e["andou"]) + vel * dt
		if float(e["s"]) > float(f["len"]):
			# chegou na ponta: sai e volta mais tarde por outra rua
			e["fora"] = true
			e["pausa"] = _rng.randf_range(1.0, 6.0)
			for k in e.keys():
				if String(k).begins_with("olhou_"):
					e.erase(k)
			continue
		v.call("seguir", _na_faixa(e), atan2(-d.x, -d.z), vel, dt)
		if e.has("piloto"):
			_pilotar(e["piloto"], v, dt)


## D-133: a pessoa sentada no veículo (pés nos pedais/pedaleiras, mãos no
## guidão). No carro aparece pelo vidro. De longe, não anima.
func _pilotar(c: Node3D, v: Node3D, dt: float) -> void:
	var cam_pos := camera.global_position if camera != null else Vector3.ZERO
	var dist := v.global_position.distance_to(cam_pos)
	c.visible = dist < 60.0   # D-139: de longe nem se vê quem está pilotando
	if not c.visible:
		return
	var assento: Vector3 = v.call("assento")
	c.global_position = assento - v.global_basis.y * 0.93
	c.global_rotation = v.global_rotation
	if dist > 30.0:
		_quadro_anim += 1
		if (_quadro_anim + c.get_instance_id()) % 2 == 0:
			return
	c.set("montado_pes", v.call("pes"))
	c.call("atualizar", v.call("guidao"), assento + (v.call("frente") as Vector3) * 20.0, 0.0, dt)


# ---------------- pedestres ----------------

func _modelos_disponiveis() -> Dictionary:
	var adultos: Array = []
	var mulheres: Array = []
	var criancas: Array = []
	for nome in Pessoa.MODELOS + Pessoa.OUTROS:
		adultos.append(nome)
	for k in range(1, 21):
		var f := "Female_Adult_%02d" % k
		if ResourceLoader.exists(Pessoa.PASTA + f + ".glb"):
			mulheres.append(f)
	var dir := DirAccess.open(Pessoa.PASTA)
	if dir != null:
		for arq in dir.get_files():
			var a := arq.trim_suffix(".import")
			if a.ends_with(".glb") and a.to_lower().contains("child"):
				var n := a.trim_suffix(".glb")
				if not criancas.has(n):
					criancas.append(n)
	return {"homens": adultos, "mulheres": mulheres, "criancas": criancas}


func _pessoa(nome: String, escala := 1.0) -> Node3D:
	var p: Node3D = Pessoa.new()
	add_child(p)
	if p.has_method("construir_modelo"):
		p.call("construir_modelo", nome, false)
	p.scale = Vector3.ONE * escala
	p.set("sem_linha", true)
	return p


func _pedestres(leve: bool, mundo: MundoSolido, medio := false) -> void:
	if not Pessoa.disponivel():
		return
	var mods := _modelos_disponiveis()
	var grupos := 6 if leve else (9 if medio else 13)   # D-137: mais gente na rua
	for g in grupos:
		var laco := g % 2
		var cal: Dictionary = _calcadas[laco]
		var s0 := float(cal["total"]) * (float(g) + _rng.randf()) / grupos
		var sentido := 1.0 if _rng.randf() < 0.5 else -1.0
		var tipo := g % 5   # 0 sozinho, 1 dupla, 2 com criança, 3 com carrinho, 4 com cachorro
		var mulher: bool = not (mods["mulheres"] as Array).is_empty() and _rng.randf() < 0.5
		var lista: Array = mods["mulheres"] if mulher else mods["homens"]
		var adulto := _pessoa(String(lista[_rng.randi() % lista.size()]))
		var dono := {"p": adulto, "laco": laco, "s": s0, "vel": _rng.randf_range(1.05, 1.45), "sentido": sentido, "lado": 0.0, "papel": "adulto"}
		pedestres.append(dono)
		# D-150: quem anda sozinho às vezes leva a gaiola com o passarinho
		# (sem sortear: g = 0, 5, 10… — o resto da rua sai igual)
		if tipo == 0 and not leve:
			var gai: Node3D = Gaiola.new()
			add_child(gai)
			gai.call("construir", Gaiola.ESPECIES[(g / 5) % Gaiola.ESPECIES.size()], g * 7 + 3)
			gai.scale = Vector3.ONE * GAIOLA_ESCALA
			adulto.set("mao_alvo_local", GAIOLA_MAO)   # D-157: como de verdade, à frente segurando por baixo
			dono["gaiola"] = gai
			gaiolas.append(dono)
		match tipo:
			1:
				var outro_lista: Array = mods["homens"] if mulher else (mods["mulheres"] if not (mods["mulheres"] as Array).is_empty() else mods["homens"])
				var par := _pessoa(String(outro_lista[_rng.randi() % outro_lista.size()]))
				pedestres.append({"p": par, "segue": dono, "lado": 0.65, "atras": 0.0, "papel": "par"})
			2:
				var c: Node3D
				if not (mods["criancas"] as Array).is_empty():
					c = _pessoa(String(mods["criancas"][_rng.randi() % (mods["criancas"] as Array).size()]))
				else:
					c = _pessoa(String(mods["homens"][_rng.randi() % (mods["homens"] as Array).size()]), 0.62)
				pedestres.append({"p": c, "segue": dono, "lado": 0.55, "atras": -0.1, "papel": "crianca"})
			3:
				var carrinho := _carrinho()
				dono["carrinho"] = carrinho
			4:
				var cao: Node3D = Cachorro.new()
				add_child(cao)
				cao.call("construir", _rng.randi() % 5, _rng.randf_range(0.7, 1.15))
				cao.set("dono", adulto)
				cao.set("mundo", mundo)
				caes.append({"c": cao})
	# D-145: rodinhas de conversa: duas pessoas paradas na calçada, uma de
	# frente para a outra, conversando (as falas só se ouvem chegando perto)
	_conversas_idx = _ler_conversas()
	for k in (3 if leve else (4 if medio else 6)):
		var cal3: Dictionary = _calcadas[k % 2]
		var lp: Array = _no_laco(cal3, float(cal3["total"]) * (k + 0.61) / 6.3)
		var centro: Vector3 = lp[0]
		var ang3 := float(lp[1]) if lp.size() > 1 else 0.0
		var dir3 := Vector3(-sin(ang3), 0.0, -cos(ang3))
		var gente: Array = []
		for j in 2:
			var lista3: Array = mods["mulheres"] if ((k + j) % 2 == 0 and not (mods["mulheres"] as Array).is_empty()) else mods["homens"]
			var pe := _pessoa(String(lista3[_rng.randi() % lista3.size()]))
			pe.position = centro + dir3 * (0.5 if j == 0 else -0.5)
			pe.set("conversando", 1.0)
			gente.append(pe)
		var voz := AudioStreamPlayer3D.new()
		voz.unit_size = 2.2
		voz.max_distance = 11.0
		voz.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		voz.volume_db = -2.0
		voz.bus = "Master"
		add_child(voz)
		rodinhas.append({"gente": gente, "centro": centro, "conv": _rng.randi() % maxi(1, _conversas_idx.size()), "fala": -1, "espera": _rng.randf_range(0.5, 4.0), "voz": voz})
	# cachorros soltos, descansando ou farejando na frente de casas
	for k in (4 if leve else (5 if medio else 6)):   # D-179: mais cachorros (eram 2/3/5)
		var cao: Node3D = Cachorro.new()
		add_child(cao)
		cao.call("construir", (k + 2) % 5, _rng.randf_range(0.7, 1.2))
		var cal2: Dictionary = _calcadas[k % 2]
		var pos: Array = _no_laco(cal2, float(cal2["total"]) * (k + 0.37) / 6.0)
		cao.set("casa", pos[0])
		cao.set("mundo", mundo)
		cao.position = pos[0]
		caes.append({"c": cao})


# ---------------- D-145: conversas na rua ----------------
var rodinhas: Array = []
var _conversas_idx: Array = []
const VOZES := "res://assets/sons/vozes/"


func _ler_conversas() -> Array:
	if not FileAccess.file_exists(VOZES + "conversas.json"):
		return []
	var txt := FileAccess.get_file_as_string(VOZES + "conversas.json")
	var dados: Variant = JSON.parse_string(txt)
	return dados if dados is Array else []


## Cada rodinha: quem tem a palavra gesticula e a fala sai da boca dela; entre
## uma fala e outra, uma pausinha; no fim da conversa, um tempo calados e
## começam outra. Longe da câmera não toca nada (e só mexe de vez em quando).
func _conversar(dt: float, cam_pos: Vector3) -> void:
	for r in rodinhas:
		var gente: Array = r["gente"]
		var centro: Vector3 = r["centro"]
		var dist := centro.distance_to(cam_pos)
		var a: Node3D = gente[0]
		var b: Node3D = gente[1]
		if dist < 45.0:
			var cada := 1 if dist < 20.0 else 3
			if (Engine.get_process_frames() + a.get_instance_id()) % cada == 0:
				for j in 2:
					var eu: Node3D = gente[j]
					var outro: Node3D = gente[1 - j]
					eu.call("andar", Vector3.ZERO, dt * cada)
					eu.call("atualizar", eu.global_transform * Vector3(0.2, 0.9, -0.1), outro.global_position + Vector3(0.0, 1.55, 0.0), 0.0, dt * cada)
		var voz: AudioStreamPlayer3D = r["voz"]
		if _conversas_idx.is_empty():
			continue
		var conv: Array = _conversas_idx[int(r["conv"]) % _conversas_idx.size()]
		if voz.playing:
			continue
		# acabou a fala (ou ainda não começou)
		var i := int(r["fala"])
		if i >= 0:
			(gente[int(conv[i]["quem"])] as Node3D).set("falando", 0.0)
		r["espera"] = float(r["espera"]) - dt
		if float(r["espera"]) > 0.0:
			continue
		i += 1
		if i >= conv.size():
			r["fala"] = -1
			r["conv"] = _rng.randi() % _conversas_idx.size()
			r["espera"] = _rng.randf_range(4.0, 9.0)
			continue
		r["fala"] = i
		r["espera"] = _rng.randf_range(0.25, 0.7)
		var quem: Node3D = gente[int(conv[i]["quem"])]
		quem.set("falando", 1.0)
		if dist > 14.0:
			# longe: ninguém ouve; a conversa segue no tempo dela, sem tocar
			r["espera"] = float(conv[i]["dur"]) + 0.5
			continue
		var st: AudioStream = load(VOZES + String(conv[i]["arquivo"]))
		if st == null:
			continue
		voz.stream = st
		voz.global_position = quem.global_position + Vector3(0.0, 1.6, 0.0)
		voz.play()


func _carrinho() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var tecido := StandardMaterial3D.new()
	tecido.albedo_color = [Color(0.2, 0.35, 0.65), Color(0.75, 0.3, 0.45), Color(0.3, 0.3, 0.32)][_rng.randi() % 3]
	tecido.roughness = 0.9
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.15, 0.15, 0.16)
	var cesto := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.45, 0.28, 0.75)
	cesto.mesh = b
	cesto.material_override = tecido
	cesto.position = Vector3(0.0, 0.62, 0.0)
	n.add_child(cesto)
	var capota := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.26
	esf.height = 0.52
	esf.is_hemisphere = true
	capota.mesh = esf
	capota.material_override = tecido
	capota.position = Vector3(0.0, 0.76, -0.22)
	capota.rotation.x = -0.4
	n.add_child(capota)
	for x in [-0.2, 0.2]:
		for z in [-0.28, 0.28]:
			var r := MeshInstance3D.new()
			var cil := CylinderMesh.new()
			cil.top_radius = 0.09
			cil.bottom_radius = 0.09
			cil.height = 0.04
			r.mesh = cil
			r.material_override = ferro
			r.position = Vector3(x, 0.09, z)
			r.rotation.z = PI * 0.5
			n.add_child(r)
	var alca := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.45, 0.03, 0.03)
	alca.mesh = bb
	alca.material_override = ferro
	alca.position = Vector3(0.0, 0.98, 0.5)
	n.add_child(alca)
	_juntar_partes(n)   # D-326: 7 peças -> 1 malha com 2 partes (tecido e ferro)
	return n


## D-326: as peças paradas de um objeto (que anda inteiro) numa malha só,
## uma parte por material: a mesma imagem com menos desenhos.
static func _juntar_partes(n: Node3D) -> void:
	var juntas := {}   # material -> SurfaceTool
	var ordem: Array = []
	var pecas: Array = []
	for c in n.get_children():
		if not (c is MeshInstance3D) or (c as MeshInstance3D).mesh == null:
			continue
		var mi := c as MeshInstance3D
		var mat: Material = mi.material_override
		if not juntas.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			juntas[mat] = st
			ordem.append(mat)
		for k in mi.mesh.get_surface_count():
			(juntas[mat] as SurfaceTool).append_from(mi.mesh, k, mi.transform)
		pecas.append(mi)
	if pecas.size() < 2:
		return
	for mi in pecas:
		n.remove_child(mi)
		(mi as Node).queue_free()
	var malha := ArrayMesh.new()
	for mat in ordem:
		(juntas[mat] as SurfaceTool).commit(malha)
	var unico := MeshInstance3D.new()
	unico.name = "Junto"
	unico.mesh = malha
	for k in ordem.size():
		unico.set_surface_override_material(k, ordem[k])
	n.add_child(unico)


func _andar_pedestres(dt: float, cam_pos: Vector3) -> void:
	for e in pedestres:
		var d: Dictionary = e
		var p: Node3D = d["p"]
		if d.has("segue"):
			continue
		var cal: Dictionary = _calcadas[int(d["laco"])]
		var vel: float = d["vel"]
		# alguém (o jogador, um veículo dirigido) na frente: espera / desvia
		var aqui: Array = _no_laco(cal, float(d["s"]))
		var fr := Vector3(-sin(float(aqui[1])), 0.0, -cos(float(aqui[1]))) * float(d["sentido"])
		# D-323: desvia para o lado livre (longe de você), começando uns 4 m
		# antes, e passa a 1,2 m; só diminui o passo se estiver bem colado.
		# Antes ia sempre 0,7 m para o mesmo lado e, a menos de 1 m, parava na
		# sua frente.
		var desvio := 0.0
		var lado0 := Vector3(-fr.z, 0.0, fr.x)
		var desviando := false
		for o in [jogador_pos, jogador_veiculo.position if jogador_veiculo != null and is_instance_valid(jogador_veiculo) else Vector3(9999, 0, 9999)]:
			var rel: Vector3 = (o as Vector3) - (aqui[0] as Vector3)
			rel.y = 0.0
			var na_frente := rel.dot(fr)
			var lat := rel.dot(lado0)
			if na_frente > -0.7 and na_frente < 4.5 and absf(lat - float(d["lado"])) < 1.5:
				if not d.has("desvia"):
					d["desvia"] = -1.0 if lat > float(d["lado"]) else 1.0
				desvio = clampf(lat + float(d["desvia"]) * 1.2, -1.7, 1.7)
				desviando = true
				if na_frente > 0.0 and na_frente < 0.9 and absf(lat - float(d["lado"])) < 0.55:
					vel *= 0.35
		if not desviando:
			d.erase("desvia")
		d["lado"] = lerpf(float(d["lado"]), desvio, 1.0 - exp(-3.5 * dt))
		d["s"] = fposmod(float(d["s"]) + vel * float(d["sentido"]) * dt, float(cal["total"]))
		var novo: Array = _no_laco(cal, float(d["s"]))
		var rumo := float(novo[1]) + (0.0 if float(d["sentido"]) > 0.0 else PI)
		var dir := Vector3(-sin(rumo), 0.0, -cos(rumo))
		var lado := Vector3(-dir.z, 0.0, dir.x)
		var pos: Vector3 = (novo[0] as Vector3) + lado * float(d["lado"])
		_mover_pessoa(p, pos, dir, vel, dt, cam_pos)
		if d.has("carrinho"):
			var c: Node3D = d["carrinho"]
			c.position = pos + dir * 0.85
			c.rotation.y = rumo + PI
		if d.has("gaiola"):
			_segurar_gaiola(d, p, pos, rumo, dt, cam_pos)
		d["dir"] = dir
		d["pos"] = pos
	for e in pedestres:
		var d: Dictionary = e
		if not d.has("segue"):
			continue
		var dono: Dictionary = d["segue"]
		if not dono.has("dir"):
			continue
		var dir: Vector3 = dono["dir"]
		var lado := Vector3(-dir.z, 0.0, dir.x)
		var pos: Vector3 = (dono["pos"] as Vector3) + lado * float(d["lado"]) + dir * float(d["atras"])
		_mover_pessoa(d["p"], pos, dir, float(dono["vel"]), dt, cam_pos)


## D-157: a gaiola carregada como de verdade (foto do Lucas): braço direito
## à frente do corpo, a mão por baixo segurando a base, na altura do peito;
## a gaiola de frente, sem balançar como bolsa (antes ia pendurada pela alça).
const GAIOLA_MAO := Vector3(0.4, 1.1, -0.36)   ## mão: à direita, altura do peito, à frente
const GAIOLA_ESCALA := 1.3                      ## do tamanho das gaiolas de passeio


func _segurar_gaiola(d: Dictionary, p: Node3D, pos: Vector3, rumo: float, dt: float, cam_pos: Vector3) -> void:
	var gai: Node3D = d["gaiola"]
	gai.visible = p.visible
	if not p.visible:
		return
	# a base em cima da palma (o mesmo ponto para onde o braço vai)
	var palma := p.global_transform * (GAIOLA_MAO + Vector3(0.0, 0.03, -0.02))
	var bob := sin(Time.get_ticks_msec() * 0.009 + float(d["s"])) * 0.01
	gai.global_position = palma + Vector3(0.0, bob, 0.0)
	gai.rotation = Vector3(0.0, rumo, 0.0)
	gai.call("passo", dt, cam_pos)


func _mover_pessoa(p: Node3D, pos: Vector3, dir: Vector3, vel: float, dt: float, cam_pos: Vector3) -> void:
	var antes := p.position
	var longe_cam := camera != null and pos.distance_squared_to(cam_pos) > 1600.0
	# não atravessa poste, árvore, escada nem parede: desvia (mundo sólido)
	# (de longe ninguém vê: não confere, fica mais leve)
	if _mundo != null and not longe_cam:
		var c := _mundo.empurrar(Vector2(pos.x, pos.z), 0.25, 0.0, 0.1, 1.6)
		pos = Vector3(c.x, 0.0, c.y)
	pos.y = Bairro.chao_y(pos.x, pos.z)   # D-152: no morro, a ladeira
	p.position = pos
	var dist := pos.distance_to(cam_pos)
	var longe := dist > 75.0
	p.visible = not longe
	if longe:
		return
	# D-133: de longe anima um quadro sim, outro não (ninguém percebe; o celular agradece)
	if dist > 28.0:
		# D-137: longe anima 1 quadro em 2; bem longe, 1 em 3
		var cada := 3 if dist > 45.0 else 2
		if (Engine.get_process_frames() + p.get_instance_id()) % cada != 0:
			return
		v_ultima = (pos - antes) / maxf(dt, 1e-4)
		dt *= float(cada)
		p.call("andar", v_ultima, dt)
		p.call("atualizar", p.global_transform * Vector3(0.3, 0.95, -0.1), pos + dir * 20.0 + Vector3(0.0, 1.6, 0.0), 0.0, dt)
		return
	var v := (pos - antes) / maxf(dt, 1e-4)
	p.call("andar", v, dt)
	p.call("atualizar", p.global_transform * Vector3(0.3, 0.95, -0.1), pos + dir * 20.0 + Vector3(0.0, 1.6, 0.0), 0.0, dt)


## veículo mais perto do ponto (para montar/entrar), ou null
func veiculo_perto(p: Vector3, raio := 2.6) -> Node3D:
	var melhor: Node3D = null
	var md := raio
	for v in estacionados:
		var n: Node3D = v
		var d := Vector2(n.position.x - p.x, n.position.z - p.z).length()
		if d < md:
			md = d
			melhor = n
	return melhor


func todos_veiculos() -> Array:
	var out: Array = estacionados.duplicate()
	for e in veiculos:
		if not bool(e["fora"]):
			out.append(e["v"])
	return out


# ---------------- D-272: gente parada, cachorros dormindo, bicicletas encostadas ----------------

## Atendentes atrás do balcão das lojinhas e vendedores do lado dos carrinhos
## de picolé e pipoca (Bairro.lojinhas, Bairro.carrinhos); cachorros dormindo
## na calçada das lojinhas e perto dos carrinhos; bicicletas encostadas na
## parede do lado das lojinhas (só enfeite: não dá para pegar). Depois de todo
## o resto (o sorteio da rua sai igual).
func _vida_parada(leve: bool, medio: bool) -> void:
	# cachorros dormindo
	var lugares_c: Array = []
	for lj: Dictionary in Bairro.lojinhas:
		lugares_c.append(lj["cachorro"])
	for cp: Vector3 in Bairro.carrinhos:
		lugares_c.append(cp + Vector3(-0.4, 0.0, 1.35))
	for k in 2:   # e na calçada mesmo (o Morro não tem lojinha nem carrinho)
		var cal: Dictionary = _calcadas[(k + 1) % 2]
		var lp: Array = _no_laco(cal, float(cal["total"]) * (k + 0.83) / 2.7)
		lugares_c.append((lp[0] as Vector3) + Vector3(0.0, 0.0, 0.0))
	for i in mini(lugares_c.size(), 2 if leve else 4):
		var cao: Node3D = Cachorro.new()
		add_child(cao)
		cao.call("construir", (i + 3) % 5, _rng.randf_range(0.8, 1.1))
		cao.set("dorme", true)
		var p: Vector3 = lugares_c[i]
		cao.position = Vector3(p.x, Bairro.chao_y(p.x, p.z), p.z)
		cao.rotation.y = _rng.randf() * TAU
		caes.append({"c": cao})
	# atendentes e vendedores
	if Pessoa.disponivel():
		var mods := _modelos_disponiveis()
		var todos: Array = (mods["homens"] as Array) + (mods["mulheres"] as Array)
		var lista: Array = []
		for lj: Dictionary in Bairro.lojinhas:
			lista.append(lj["atendente"])
		if not leve:
			for cp: Vector3 in Bairro.carrinhos:
				lista.append([cp + Vector3(0.35, 0.0, 0.8), cp + Vector3(0.35, 0.0, 6.0)])
		for i in lista.size():
			if todos.is_empty():
				break
			var it: Array = lista[i]
			var pe := _pessoa(String(todos[(i * 3 + 1) % todos.size()]))
			var pos: Vector3 = it[0]
			var olha: Vector3 = it[1]
			pe.position = Vector3(pos.x, maxf(pos.y, Bairro.chao_y(pos.x, pos.z)), pos.z)
			pe.look_at(Vector3(olha.x, pe.position.y, olha.z), Vector3.UP)
			pe.set("conversando", 1.0)
			parados.append({"p": pe, "olha": olha})
	# bicicletas encostadas na parede do lado das lojinhas
	for i in mini(Bairro.lojinhas.size(), 1 if leve else (2 if medio else 3)):
		var b: Array = Bairro.lojinhas[i]["bicicleta"]
		var pos: Vector3 = b[0]
		var fr: Vector3 = b[1]
		var parede: Vector3 = b[2]
		var v: Node3D = Veiculo.new()
		add_child(v)
		v.call("construir", Veiculo.BICICLETA, [Color(0.1, 0.55, 0.85), Color(0.85, 0.15, 0.15), Color(0.15, 0.15, 0.15)][i % 3])
		var rumo := atan2(-fr.x, -fr.z)
		v.set("rumo", rumo)
		var giro := Basis(Vector3.UP, rumo)
		# inclinada para a parede (gira no eixo da frente: +a leva o alto para −x)
		var a := -0.2 if parede.dot(giro.x) > 0.0 else 0.2
		v.transform = Transform3D(giro * Basis(Vector3(0.0, 0.0, 1.0), a), Vector3(pos.x, Bairro.chao_y(pos.x, pos.z), pos.z))
		for g in v.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = 45.0
		bicicletas_encostadas.append(v)


func _parados_passo(dt: float, cam_pos: Vector3) -> void:
	for d: Dictionary in parados:
		var p: Node3D = d["p"]
		var dist := p.global_position.distance_to(cam_pos)
		p.visible = dist < 75.0
		if dist > 45.0:
			continue
		var cada := 1 if dist < 20.0 else 3
		if (Engine.get_process_frames() + p.get_instance_id()) % cada != 0:
			continue
		p.call("andar", Vector3.ZERO, dt * cada)   # parado, de pé
		# olha para você quando chega perto; senão para a rua
		var alvo: Vector3 = (cam_pos if dist < 9.0 else (d["olha"] as Vector3) + Vector3(0.0, 1.5, 0.0))
		p.call("atualizar", p.global_transform * Vector3(0.2, 0.95, -0.1), alvo, 0.0, dt * cada)
