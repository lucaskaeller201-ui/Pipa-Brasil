extends RefCounted
## D-249: copa de árvore cheia e fixa (pedido do Lucas: as árvores mudavam de
## forma a cada ângulo e eram ralas). Antes: um cartão com 8 fotos da copa que
## girava para a câmera. Agora: um miolo fechado (não deixa ver através) e
## dezenas de tufos de folhas (quadrados com recorte) parados em volta dele,
## virados para fora, com a luz de uma bola (a normal aponta para fora do
## centro da copa): de qualquer lado a copa é redonda e cheia, e escurece
## por dentro e embaixo. Folhas desenhadas por código (sem foto nem licença).
## Uma malha por variante, usada por todas as árvores (o que muda é o giro e
## o tamanho). Balança com o vento no shader.

const VARIANTES := 4
static var _malhas: Array = []
static var _mat: ShaderMaterial
static var _mat_miolo: ShaderMaterial
static var _tex: ImageTexture
static var _tex_pronta: Texture2D
const FOLHAS_PNG := "res://assets/vegetacao/folhas_copa.png"   ## D-265
static var tufos := 80
static var _n := 0   ## por copa (no celular menos: ver preparar)


## Folhas: um tufo redondo de ~260 folhinhas (elipses com nervura), em tons de
## verde, mais densas no meio. 256 × 256, com mipmaps.
static func textura() -> Texture2D:
	# D-265: a imagem nova (512, borda lisa, folhas com forma de folha) vem
	# pronta de tools/texturas/gerar_folhas.py; a de antes fica de reserva
	if _tex_pronta == null and ResourceLoader.exists(FOLHAS_PNG):
		_tex_pronta = load(FOLHAS_PNG) as Texture2D
	if _tex_pronta != null:
		return _tex_pronta
	if _tex != null:
		return _tex
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.16, 0.3, 0.1, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 249
	var verdes := [Color(0.3, 0.48, 0.14), Color(0.36, 0.56, 0.17), Color(0.44, 0.62, 0.2), Color(0.25, 0.41, 0.12), Color(0.5, 0.66, 0.22), Color(0.4, 0.52, 0.15)]
	for k in 520:
		# mais folhas perto do meio (o tufo é redondo, com a borda recortada)
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 104.0
		var cx := 128.0 + cos(ang) * r
		var cy := 128.0 + sin(ang) * r * 0.92
		var comp := rng.randf_range(8.0, 13.0)
		var larg := comp * rng.randf_range(0.36, 0.5)
		var giro := rng.randf() * TAU
		var cs := cos(giro)
		var sn := sin(giro)
		var cor: Color = verdes[rng.randi() % verdes.size()]
		# folhas de cima e de fora mais claras (a luz vem de cima)
		cor = cor.lightened(clampf((128.0 - cy) / 260.0, 0.0, 0.25) + rng.randf_range(-0.05, 0.08))
		var raio := int(ceil(comp)) + 1
		for y in range(maxi(0, int(cy) - raio), mini(n, int(cy) + raio + 1)):
			for x in range(maxi(0, int(cx) - raio), mini(n, int(cx) + raio + 1)):
				var dx := x - cx
				var dy := y - cy
				var u := (dx * cs + dy * sn) / comp
				var v := (-dx * sn + dy * cs) / larg
				var d := u * u + v * v
				if d > 1.0:
					continue
				var c := cor
				if absf(v) < 0.12 and absf(u) < 0.85:
					c = cor.darkened(0.18)   # nervura
				c = c.darkened(d * 0.15)      # borda da folha um pouco mais escura
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://game/world/shaders/arvore_cheia.gdshader")
		_mat.set_shader_parameter("folhas", textura())
		_mat_miolo = ShaderMaterial.new()
		_mat_miolo.shader = _mat.shader
		_mat_miolo.set_shader_parameter("folhas", textura())
		_mat_miolo.set_shader_parameter("miolo", 1.0)
	return _mat


static func material_miolo() -> ShaderMaterial:
	material()
	return _mat_miolo


## Malha da copa de raio 1 (escalar pelo raio da árvore), variante v.
## Superfície 0: miolo; superfície 1: tufos. COLOR.r = escurecimento (por
## dentro e embaixo), COLOR.g = quanto balança (mais na borda e em cima).
static func malha(v: int) -> ArrayMesh:
	if _malhas.size() == VARIANTES and _malhas[v % VARIANTES] != null:
		return _malhas[v % VARIANTES]
	if _malhas.size() != VARIANTES:
		_malhas.resize(VARIANTES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2490 + v
	var am := ArrayMesh.new()
	# forma: uma bola achatada com 3 a 5 "lombadas" (copa irregular)
	var lombadas: Array = []
	for k in 3 + v % 3:
		var a := rng.randf() * TAU
		var e := rng.randf_range(-0.2, 0.6)
		lombadas.append([Vector3(cos(a) * cos(e), sin(e) * 0.8, sin(a) * cos(e)).normalized(), rng.randf_range(0.12, 0.25)])
	var forma := func(d: Vector3) -> float:
		var r := 1.0
		for l in lombadas:
			r += float(l[1]) * pow(maxf(d.dot(l[0]), 0.0), 3.0)
		return r
	# --- miolo: esfera baixa, achatada, deformada pelas lombadas ---
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anel := 10
	var gomos := 14
	var achata := 0.78
	for i in anel:
		for j in gomos:
			var quad: Array = []
			for di in [0, 1]:
				for dj in [0, 1]:
					var th := PI * float(i + di) / anel
					var ph := TAU * float(j + dj) / gomos
					var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
					var p: Vector3 = d * float(forma.call(d)) * 0.78
					p.y *= achata
					quad.append([p, d])
			for idx in [0, 1, 3, 0, 3, 2]:
				var q: Array = quad[idx]
				var d: Vector3 = q[1]
				st.set_color(Color(0.55 + 0.25 * clampf(d.y + 0.3, 0.0, 1.0), 0.2, 0.0))
				st.set_normal(d)
				st.set_uv(Vector2(0.5 + d.x * 0.45, 0.5 + d.z * 0.45))
				st.add_vertex(q[0])
	st.commit(am)
	# --- tufos de folhas parados em volta, virados para fora ---
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in tufos:
		# direção bem espalhada (espiral de Fibonacci com um pouco de sorte)
		var y := 1.0 - 1.85 * (float(k) + 0.5) / tufos
		var rr := sqrt(maxf(0.0, 1.0 - y * y))
		var a := float(k) * 2.39996 + rng.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a) * rr, y, sin(a) * rr).normalized()
		var fundo := rng.randf_range(0.82, 1.02)
		var c: Vector3 = d * float(forma.call(d)) * fundo
		c.y *= achata
		var tam := rng.randf_range(0.45, 0.66)
		# o tufo fica quase de frente para fora, com uma inclinação qualquer
		var n := (d + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.35), rng.randf_range(-0.35, 0.35))).normalized()
		var t := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var b := n.cross(t).normalized()
		var giro := rng.randf() * TAU
		var t2 := t * cos(giro) + b * sin(giro)
		var b2 := n.cross(t2).normalized()
		var cantos := [c - t2 * tam - b2 * tam, c + t2 * tam - b2 * tam, c + t2 * tam + b2 * tam, c - t2 * tam + b2 * tam]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		# D-265: um pouco mais claro por dentro (as sombras ficavam pesadas)
		var escuro := 0.8 + 0.24 * clampf(d.y * 0.6 + 0.55, 0.0, 1.0)
		var tom := rng.randf()   # D-265: cada tufo num tom
		var balanca := clampf(0.4 + d.y * 0.4 + 0.3, 0.2, 1.0)
		for idx in [0, 1, 2, 0, 2, 3]:
			var p: Vector3 = cantos[idx]
			# luz de bola: a normal sai do centro da copa (fica redonda e macia)
			st2.set_normal((p * Vector3(1.0, 1.0 / achata, 1.0)).normalized().lerp(n, 0.25).normalized())
			st2.set_color(Color(escuro, balanca, tom))
			st2.set_uv(uvs[idx])
			st2.add_vertex(p)
	st2.commit(am)
	_malhas[v % VARIANTES] = am
	return am


## Põe a copa (com o miolo e os tufos) em `centro`, com raio horizontal `raio`.
## D-326: a copa entra numa lista (por variante) e, no fim da montagem do
## mapa (`fechar`), cada variante vira um MultiMesh: as mesmas copas, nos
## mesmos lugares, com o mesmo balanço (o shader usa MODEL_MATRIX, que no
## MultiMesh já é a transformação de cada copa), em 4 desenhos em vez de um
## por árvore (e o mesmo na sombra).
static var _copas := {}   ## variante -> Array[Transform3D]


static func copa(_pai: Node3D, centro: Vector3, raio: float, rng: RandomNumberGenerator) -> void:
	_n += 1
	var v := rng.randi() % VARIANTES
	malha(v)
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(raio, raio * rng.randf_range(0.85, 1.05), raio))
	if not _copas.has(v):
		_copas[v] = []
	(_copas[v] as Array).append(Transform3D(b, centro))


## D-326: as copas da lista viram um MultiMesh por variante, em `raiz`.
static func fechar(raiz: Node3D) -> void:
	for v in _copas:
		var lista: Array = _copas[v]
		if lista.is_empty():
			continue
		var am := malha(int(v))
		am.surface_set_material(0, material_miolo())
		am.surface_set_material(1, material())
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = am
		mm.instance_count = lista.size()
		for k in lista.size():
			mm.set_instance_transform(k, lista[k])
		var mi := MultiMeshInstance3D.new()
		mi.name = "CopaCheia_v%d" % int(v)
		mi.multimesh = mm
		mi.extra_cull_margin = 0.5   # o balanço passa um pouco da caixa
		raiz.add_child(mi)
	_copas.clear()
