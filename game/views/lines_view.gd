extends MeshInstance3D
## Desenha cadeias de pontos (linha, rabiola) e setas de força.
## D-086: tudo vai para listas de vértices e sobe de uma vez numa ArrayMesh no
## fim do quadro (uma superfície só) — chamar vértice por vértice era lento
## no celular.
## As cadeias são desenhadas como fitas viradas para a câmera, com uma largura
## mínima na tela: uma linha de 0,6 mm a 50 m continua visível (D-017).

var _am := ArrayMesh.new()
var _tv := PackedVector3Array()   ## triângulos
var _tc := PackedColorArray()
var _lv := PackedVector3Array()   ## segmentos (setas)
var _lc := PackedColorArray()
var _marcado := false
var _material := StandardMaterial3D.new()

## Posição da câmera e largura mínima (m de largura por m de distância).
## Atualizadas pelo laboratório a cada quadro.
var camera_position := Vector3.ZERO
var min_width_per_meter := 0.002

## D-360: as fitinhas vão para a placa de vídeo (uma instância por fita, a
## forma no fita.gdshader). false: montadas ponto a ponto no processador como
## antes (os testes da forma da fita usam esse caminho).
var fitas_na_gpu := true
var _mm_fitas: MultiMeshInstance3D
var _fb := PackedFloat32Array()   ## 20 números por fita (posição 3×4, cor, custom)
var n_fitas := 0


func _init() -> void:
	mesh = _am
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.no_depth_test = false
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func limpar() -> void:
	n_fitas = 0
	_tv.clear()
	_tc.clear()
	_lv.clear()
	_lc.clear()
	_marcar()


func _marcar() -> void:
	if not _marcado:
		_marcado = true
		_enviar.call_deferred()


## Sobe as listas para a malha (uma vez por quadro).
func _enviar() -> void:
	_marcado = false
	_enviar_fitas()
	_am.clear_surfaces()
	for par in [[_tv, _tc, Mesh.PRIMITIVE_TRIANGLES], [_lv, _lc, Mesh.PRIMITIVE_LINES]]:
		var v: PackedVector3Array = par[0]
		if v.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = par[1]
		_am.add_surface_from_arrays(par[2], arr)
		_am.surface_set_material(_am.get_surface_count() - 1, _material)


func _tri(a: Vector3, b: Vector3, c: Vector3, cor: Color) -> void:
	_tv.append(a)
	_tv.append(b)
	_tv.append(c)
	_tc.append(cor)
	_tc.append(cor)
	_tc.append(cor)


## Desenha a cadeia como fita. `largura` é a largura real (m); a fita nunca fica
## mais fina que `min_width_per_meter` × distância até a câmera.
func desenhar_cadeia(pontos: PackedVector3Array, cor: Color, largura := 0.0006, minimo := 1.0, suave := 4, cores: Array = []) -> void:
	if pontos.size() < 2:
		return
	# D-073: curva suave passando pelos pontos da física (Catmull-Rom) e fita
	# contínua nas emendas — sem os "V" nos nós. Só desenho: os pontos são os
	# da simulação, nada é mexido nela.
	var p := suavizar(pontos, suave) if suave > 1 else pontos   # D-085: menos pontos nas linhas dos bots
	_marcar()
	var lados := PackedVector3Array()
	lados.resize(p.size())
	for i in p.size():
		var dir := p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
		lados[i] = _lado(p[i], dir if dir.length_squared() > 1e-12 else Vector3.UP, largura, minimo)
	var acum := 0.0
	for i in p.size() - 1:
		var a := p[i]
		var b := p[i + 1]
		if (b - a).length_squared() < 1e-12:
			continue
		var la := lados[i]
		var lb := lados[i + 1]
		var cs := cor
		if not cores.is_empty():
			# D-130: linha de 2 ou 3 cores, em trechos alternados de ~40 cm
			cs = cores[int(acum / 0.4) % cores.size()]
			acum += a.distance_to(b)
		_tri(a - la, a + la, b + lb, cs)
		_tri(a - la, b + lb, b - lb, cs)


## Pontos intermediários numa curva Catmull-Rom (passa por todos os pontos).
static func suavizar(pontos: PackedVector3Array, por_trecho := 4) -> PackedVector3Array:
	var n := pontos.size()
	if n < 3:
		return pontos
	var saida := PackedVector3Array()
	for i in n - 1:
		var p0 := pontos[maxi(i - 1, 0)]
		var p1 := pontos[i]
		var p2 := pontos[i + 1]
		var p3 := pontos[mini(i + 2, n - 1)]
		for k in por_trecho:
			var t := float(k) / por_trecho
			var t2 := t * t
			var t3 := t2 * t
			saida.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	saida.append(pontos[n - 1])
	return saida


func _lado(p: Vector3, dir: Vector3, largura: float, minimo := 1.0) -> Vector3:
	var para_camera := camera_position - p
	var lado := dir.cross(para_camera)
	if lado.length_squared() < 1e-10:
		lado = dir.cross(Vector3.UP)
	var meia := 0.5 * maxf(largura, minimo * min_width_per_meter * para_camera.length())
	return lado.normalized() * meia


## Rabiola de fitinhas (D-043). D-150: como a de verdade — um laço a cada
## ~11 cm ao longo da rabiola (no barbante já suavizado, não nos pontos da
## física), cada laço com duas pontas de plástico fino que caem e tremulam
## (fita curva, mais fina na ponta, com brilho), nada de retângulo reto.
## Só desenho: os pontos são os da física.
## D-159: fitinhas de verdade (como as de rabiola vendidas em rolo, de 30 cm):
## cada fita de plástico é amarrada pelo meio no barbante e fica com as duas
## metades (~15 cm) soltas, finas (1 cm), torcidas como na foto, brilhando nas
## torções e tremulando para trás no vento. Só desenho: os pontos são os da
## física. comp: tamanho de cada metade (enrolada na pipa, bem menor).
const ESPACO_FITAS := 0.24       ## m entre uma fita e a próxima (D-236; era 0,1)
const MEIA_LARGURA_FITA := 0.005  ## m: fita de 1 cm (D-236; era 2,2 cm)


func desenhar_fitinhas(pontos: PackedVector3Array, cores: Array, tempo: float, comp := 0.21) -> void:
	if pontos.size() < 2 or cores.is_empty():
		return
	_marcar()
	# D-162: de longe a curva não precisa de pontos extras
	var perto := pontos[0].distance_squared_to(camera_position) < 400.0
	var p := suavizar(pontos, 3) if pontos.size() >= 3 and perto else pontos
	# D-214: uma fita a cada ~10 cm; D-236: o Lucas quer fitas finas e
	# separadas (juntas não pareciam reais): uma a cada 24 cm
	var passo := ESPACO_FITAS
	var falta := passo * 0.5
	var k := 0
	var nc := cores.size()
	for i in range(1, p.size()):
		var a := p[i - 1]
		var b := p[i]
		var seg := a.distance_to(b)
		if seg < 1e-5 or not is_finite(seg) or seg > 200.0:
			continue   # D-232: um trecho absurdo (estado estragado) não trava o jogo
		var dir := (b - a) / seg
		var andou := 0.0
		while andou + falta <= seg:
			andou += falta
			falta = passo
			var c := a + dir * andou
			var para_camera := camera_position - c
			# de longe a fita some (fica só o barbante), como na vida real
			var px := min_width_per_meter * 0.5 * para_camera.length()
			var tam := 2.0 * comp / maxf(px, 1e-6)   # tamanho da fita na tela (em "pontos")
			# D-300: de longe as fitas sumiam (abaixo de ~6 pontos na tela, a
			# mais de ~65 m) e só o pedaço de rabiola mais perto aparecia: a de
			# 15 a 25 m parecia ter 5 m. Agora, de longe, fica uma fita a cada
			# `pula`, maior na mesma proporção (o tamanho na tela não cai de
			# ~6 pontos, até o limite da D-048): a rabiola aparece inteira,
			# com o mesmo custo.
			var cresce := 1.0
			if tam < 6.4:
				var pula := mini(ceili(6.4 / maxf(tam, 0.5)), 8)
				if k % pula != 0:
					k += 1
					continue
				# D-048: de longe a fita não pode ficar maior que a pipa: cresce
				# no máximo 20% (fita de ~50 cm); fica pequena, mas aparece
				cresce = minf(6.4 / maxf(tam, 0.5), 1.8)   # D-310: era 1,2 (de longe a fita some)
			# D-162 (FPS): fita pequena na tela tem menos pedaços; bem pequena,
			# metade das fitas (a rabiola de longe parece igual)
			var n := 2 if tam < 45.0 else (4 if tam < 90.0 else 6)   # D-354: no mínimo 2 (a curva mole aparece de longe)
			if tam < 22.0 and cresce <= 1.0 and k % 2 == 1:
				k += 1
				continue
			var lado := dir.cross(para_camera)
			if lado.length_squared() < 1e-10:
				k += 1
				continue
			lado = lado.normalized()
			var normal := lado.cross(dir)
			var cf: Color = cores[k % nc]
			var h := fposmod(k * 0.618, 1.0)
			# D-160: uma tira só, amarrada pela pontinha no barbante; o vento
			# leva a tira inteira para trás (ora para um lado, ora para o outro)
			var metade := -1.0 if k % 2 == 0 else 1.0
			# D-236: fina de perto (1 cm), mas nunca menor que ~1 ponto na tela,
			# senão de longe a fita vira poeira e a rabiola some
			if fitas_na_gpu:
				_fita_gpu(c, dir, lado * metade, normal, 2.0 * comp * cresce * (0.85 + 0.3 * h), cf, k, n, maxf(MEIA_LARGURA_FITA, px * 0.9))
			else:
				_fita(c, dir, lado * metade, normal, 2.0 * comp * cresce * (0.85 + 0.3 * h), cf, tempo, k, n, maxf(MEIA_LARGURA_FITA, px * 0.9))
			k += 1
		falta -= (seg - andou)


## D-360: uma fita para a placa de vídeo: só o nó (c), os eixos (para onde
## sai, a normal, para trás) e os números dela. A forma é feita no fita.gdshader
## com as mesmas contas de _fita.
func _fita_gpu(c: Vector3, dir: Vector3, saida: Vector3, normal: Vector3, comp: float, cor: Color, semente: int, n: int, meia_largura: float) -> void:
	var i := n_fitas * 20
	if i + 20 > _fb.size():
		_fb.resize(maxi(_fb.size() * 2, 256 * 20))   # cresce com folga (o resto fica de fora: visible_instance_count)
	_fb[i] = saida.x
	_fb[i + 1] = normal.x
	_fb[i + 2] = dir.x
	_fb[i + 3] = c.x
	_fb[i + 4] = saida.y
	_fb[i + 5] = normal.y
	_fb[i + 6] = dir.y
	_fb[i + 7] = c.y
	_fb[i + 8] = saida.z
	_fb[i + 9] = normal.z
	_fb[i + 10] = dir.z
	_fb[i + 11] = c.z
	_fb[i + 12] = cor.r
	_fb[i + 13] = cor.g
	_fb[i + 14] = cor.b
	_fb[i + 15] = cor.a
	_fb[i + 16] = comp
	_fb[i + 17] = float(semente)
	_fb[i + 18] = meia_largura
	_fb[i + 19] = 1.0 if n > 2 else 0.0
	n_fitas += 1


## A malha de uma fita: tira de 6 pedaços (UV.x de 0 na raiz a 1 na ponta,
## UV.y −1/+1 os dois lados).
static func _malha_fita() -> ArrayMesh:
	var n := 6
	var vs := PackedVector3Array()
	var uv := PackedVector2Array()
	var cs := PackedColorArray()
	for j in n + 1:
		for lado in [-1.0, 1.0]:
			vs.append(Vector3.ZERO)
			uv.append(Vector2(float(j) / n, lado))
			cs.append(Color.WHITE)
	var idx := PackedInt32Array()
	for j in n:
		var a := j * 2
		idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-1.0, -1.0, -1.0), Vector3(2.0, 2.0, 2.0))
	return m


func _enviar_fitas() -> void:
	if _mm_fitas == null:
		if n_fitas == 0:
			return
		_mm_fitas = MultiMeshInstance3D.new()
		_mm_fitas.name = "Fitas"
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _malha_fita()
		_mm_fitas.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = load("res://game/views/shaders/fita.gdshader")
		_mm_fitas.material_override = mat
		_mm_fitas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mm_fitas.top_level = true   # as posições já são do mundo
		add_child(_mm_fitas)
		_mm_fitas.global_transform = Transform3D.IDENTITY
		# a caixa de todas as fitas: o céu todo (não some por estar fora da caixa)
		_mm_fitas.custom_aabb = AABB(Vector3(-2000.0, -50.0, -2000.0), Vector3(4000.0, 1000.0, 4000.0))
	var m := _mm_fitas.multimesh
	var cap := _fb.size() / 20
	if m.instance_count != cap:
		m.instance_count = cap   # (só quando a lista cresce)
	if n_fitas > 0:
		m.buffer = _fb
	m.visible_instance_count = n_fitas


## Uma fita: presa pela ponta no nó, vai para trás com o barbante (o vento leva)
## abrindo um pouco para o lado, torce em volta de si mesma (larga quando
## está de frente, fininha quando de lado, um brilho nas torções) e tremula.
## `n` pedaços (D-162: menos pedaços quando a fita é pequena na tela).
func _fita(c: Vector3, dir: Vector3, saida: Vector3, normal: Vector3, comp: float, cor: Color, tempo: float, semente: int, n := 6, meia_largura := MEIA_LARGURA_FITA) -> void:
	var ant_a := Vector3.ZERO
	var ant_b := Vector3.ZERO
	var ant_c := cor
	var torce0 := float(semente) * 2.399
	var voltas := 1.2 + 0.6 * fposmod(semente * 0.37, 1.0)
	var f1 := tempo * 15.0 + semente * 1.7
	var f2 := tempo * 11.0 + semente * 0.9
	# D-236: cada fita abre mais para o lado (soltas, cada uma se vê)
	# D-353: no alto pareciam coladas no barbante: passaram a sair a 35°–60°.
	# D-354: mas ficaram "durinhas para os lados" (o Lucas): agora a fita é
	# mole: sai do nó para o lado e vai CURVANDO para trás com o vento (o
	# pano não fica reto), cai um pouco com o peso, e uma onda corre por ela
	# (tremula mais na ponta); o vento muda o quanto ela abre, devagar.
	var hs := fposmod(semente * 0.53, 1.0)
	var abre := 0.5 + 0.3 * hs + 0.18 * sin(tempo * 2.3 + semente * 2.3) + 0.08 * sin(tempo * 5.1 + semente)
	# de longe (fita aumentada, D-300) abre menos: não fica maior que a pipa
	abre *= clampf(0.45 / maxf(comp, 0.01), 0.5, 1.0)
	var fora_plano := normal * (comp * 0.3 * (fposmod(semente * 0.29, 1.0) - 0.5))
	var branco := Color(1, 1, 1, cor.a)
	for j in n + 1:
		var s := float(j) / n
		# onda correndo da raiz para a ponta (mais forte na ponta)
		var treme := sin(f1 - s * 6.0) * s
		var treme2 := cos(f2 - s * 4.0) * s
		# para o lado primeiro, depois curvando para trás (curva mole)
		var lateral := abre * comp * 1.25 * (s - 0.5 * s * s)
		var atras := comp * (0.3 * s + 0.65 * s * s)
		var pos := c + saida * lateral + dir * atras + fora_plano * s + Vector3.DOWN * (comp * 0.18 * s * s) \
			+ saida * (comp * 0.16 * treme) + normal * (comp * 0.24 * treme2)
		# torção: a fita gira em volta do comprimento
		var ang := torce0 + s * TAU * voltas + tempo * 6.0 * s
		var ca := cos(ang)
		var sa := sin(ang)
		var w := (saida * ca + normal * sa) * (meia_largura * (1.0 - 0.2 * s))   # D-214: 2 cm; D-236: 1 cm, fina
		var cor_j := cor.darkened(0.25 * (1.0 - absf(ca)))
		if n > 2:
			var s2 := sa * sa
			cor_j = cor_j.lerp(branco, s2 * s2 * s2 * 0.12)   # D-236: papel quase fosco (D-214: era plástico brilhante, 0,4)
		var pa := pos - w
		var pb := pos + w
		if j > 0:
			_tv.append(ant_a)
			_tv.append(ant_b)
			_tv.append(pb)
			_tv.append(ant_a)
			_tv.append(pb)
			_tv.append(pa)
			_tc.append(ant_c)
			_tc.append(ant_c)
			_tc.append(ant_c)
			_tc.append(cor_j)
			_tc.append(cor_j)
			_tc.append(cor_j)
		ant_a = pa
		ant_b = pb
		ant_c = cor_j


## D-123: rabiola de fita acetinada — uma fita contínua e lisa (curva suave),
## que torce devagar (o brilho do cetim aparece e some nas torções),
## ondula ao longo do comprimento (mais com a pipa rápida) e troca de cor em
## faixas. Só desenho: os pontos são os da física.
func desenhar_rabiola(pontos: PackedVector3Array, cores: Array, tempo: float, rapidez := 0.0) -> void:
	if pontos.size() < 2 or cores.is_empty():
		return
	var p := suavizar(pontos, 4)
	_marcar()
	var n := p.size()
	var largura := 0.028
	var acum := 0.0
	var onda := clampf(0.015 + rapidez * 0.004, 0.015, 0.06)
	var anterior_a := Vector3.ZERO
	var anterior_b := Vector3.ZERO
	var anterior_c := Color.WHITE
	for i in n:
		var dir := p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]
		if dir.length_squared() < 1e-12:
			dir = Vector3.DOWN
		dir = dir.normalized()
		if i > 0:
			acum += p[i].distance_to(p[i - 1])
		var para_camera := (camera_position - p[i])
		var lado := dir.cross(para_camera)
		if lado.length_squared() < 1e-10:
			lado = dir.cross(Vector3.UP)
		lado = lado.normalized()
		var normal := lado.cross(dir).normalized()
		# torção e onda que correm pela fita
		var fase := acum * 3.2 - tempo * 4.5
		var torcao := cos(fase * 0.7)
		var desloca := lado * sin(fase) * onda * minf(1.0, acum)
		var meia := 0.5 * maxf(largura * absf(torcao) + 0.004, min_width_per_meter * para_camera.length())
		var eixo := (lado * torcao + normal * sin(fase * 0.7) * 0.4).normalized()
		var centro := p[i] + desloca
		var base: Color = cores[int(acum / 0.3) % cores.size()]
		var brilho := clampf(absf(torcao), 0.0, 1.0)
		var cor := base.lerp(Color(1, 1, 1, base.a), 0.28 * brilho * brilho).darkened(0.18 * (1.0 - brilho))
		var a := centro - eixo * meia
		var b2 := centro + eixo * meia
		if i > 0:
			_tri(anterior_a, anterior_b, b2, anterior_c)
			_tri(anterior_a, b2, a, cor)
		anterior_a = a
		anterior_b = b2
		anterior_c = cor


## Desenha várias setas (origem, vetor) numa única superfície.
func desenhar_setas(setas: Array, cores: Array) -> void:
	if setas.is_empty():
		return
	_marcar()
	for i in setas.size():
		var origem: Vector3 = setas[i][0]
		var vetor: Vector3 = setas[i][1]
		var tamanho := vetor.length()
		if tamanho < 0.02:
			continue
		var fim := origem + vetor
		var dir := vetor / tamanho
		var lado := dir.cross(Vector3.UP)
		if lado.length() < 0.1:
			lado = dir.cross(Vector3.RIGHT)
		lado = lado.normalized() * minf(0.15, tamanho * 0.25)
		var recuo := dir * minf(0.3, tamanho * 0.3)
		var cs: Color = cores[i]
		for p in [origem, fim, fim, fim - recuo + lado, fim, fim - recuo - lado]:
			_lv.append(p)
			_lc.append(cs)
