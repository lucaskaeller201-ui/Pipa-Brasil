class_name Cristo
extends RefCounted
## D-352: o Cristo de braços abertos mais realista (pedido do Lucas). Antes
## eram caixas e cilindros; agora a estátua é uma malha só, feita por código:
## o manto girado em volta (de corte achatado, como a estátua, com as pregas
## caindo até a barra), o cordão na cintura, o coração no peito, os ombros
## largos, os braços afinando até os pulsos, as mangas caindo embaixo dos
## braços, as mãos abertas com o polegar, a cabeça um pouco inclinada para a
## frente com o cabelo e a barba. Embaixo, o pedestal em degraus com a porta
## da capela. Medidas do de verdade (30 m de estátua, 28 m de braço a braço,
## 8 m de pedestal) vezes `escala`. Uma malha e um material: leve de longe.

const SEG := 28


static func malha(escala := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := escala
	# --- o manto (y de 9 a 25 m): perfil [y, raio], achatado na frente/trás
	var perfil := [[9.0, 2.45], [9.35, 2.5], [10.0, 2.3], [12.0, 2.08], [14.5, 1.93], [17.0, 1.8],
		[18.7, 1.7], [19.0, 1.82], [19.3, 1.7], [21.0, 1.82], [23.0, 2.02], [24.3, 2.15], [25.0, 2.05], [25.5, 1.4], [25.8, 0.8]]
	var grade: Array = []
	for pr in perfil:
		var y: float = pr[0]
		var r: float = pr[1]
		var anel: Array = []
		for k in SEG + 1:
			var a := TAU * k / SEG
			var frente := cos(a)   # +z é a frente
			# pregas: mais fundas perto da barra, somem acima da cintura
			var dobra := clampf((18.5 - y) / 9.0, 0.0, 1.0)
			var prega := 0.22 * dobra * cos(a * 11.0 + 0.4) * (0.6 + 0.4 * absf(frente))
			var rr := r * (1.22 if y < 25.2 else 1.0) + prega
			anel.append(Vector3(sin(a) * rr, y, cos(a) * rr * 0.64) * s)
		grade.append(anel)
	_grade(st, grade, true)
	# o coração no peito (um pouco saltado)
	_elipsoide(st, Vector3(0.5, 23.1, 1.6) * s, Vector3(0.38, 0.42, 0.22) * s, Basis.IDENTITY, 10, 7)
	# --- pescoço e cabeça (inclinada ~12° para a frente)
	_tubo(st, [Vector3(0, 25.2, 0) * s, Vector3(0, 26.6, 0.08) * s], [1.0 * s, 0.8 * s], 14, 0.9)
	var inclina := Basis(Vector3.RIGHT, deg_to_rad(12.0))
	var cab := Vector3(0, 27.85, 0.2) * s
	_elipsoide(st, cab, Vector3(1.05, 1.42, 1.18) * s, inclina, 16, 12)
	# cabelo (cai atrás até os ombros) e barba
	_elipsoide(st, cab + inclina * Vector3(0, 0.15, -0.28) * s, Vector3(1.18, 1.5, 1.15) * s, inclina, 16, 12)
	_elipsoide(st, cab + inclina * Vector3(0, -1.3, -0.5) * s, Vector3(1.15, 1.05, 0.6) * s, inclina, 12, 8)
	_elipsoide(st, cab + inclina * Vector3(0, -0.85, 0.5) * s, Vector3(0.68, 0.62, 0.62) * s, inclina, 12, 8)
	# o nariz (só um volume, rente ao rosto)
	_elipsoide(st, cab + inclina * Vector3(0, 0.0, 1.0) * s, Vector3(0.16, 0.34, 0.16) * s, inclina, 8, 6)
	for lado in [-1.0, 1.0]:
		# --- ombro, braço e antebraço (afinando), um pouco caídos nas pontas
		var pts := [Vector3(1.2 * lado, 24.6, 0), Vector3(2.6 * lado, 25.1, 0), Vector3(5.5 * lado, 25.15, 0.05),
			Vector3(8.5 * lado, 25.05, 0.1), Vector3(11.3 * lado, 24.85, 0.15), Vector3(12.5 * lado, 24.75, 0.15)]
		var raios := [1.55, 1.15, 0.98, 0.84, 0.64, 0.56]
		var p2: Array = []
		var r2: Array = []
		for k in pts.size():
			p2.append((pts[k] as Vector3) * s)
			r2.append(float(raios[k]) * s)
		_tubo(st, p2, r2, 14, 0.85)
		# --- a manga caindo embaixo do braço (como pano), do ombro ao meio do antebraço
		_manga(st, lado, s)
		# --- a mão aberta (palma para a frente, dedos juntos e um pouco caídos)
		var pulso := Vector3(12.55 * lado, 24.72, 0.15) * s
		var giro := Basis(Vector3.FORWARD, deg_to_rad(-14.0) * lado)
		_caixa_suave(st, pulso + giro * Vector3(0.75 * lado, -0.05, 0) * s, Vector3(1.5, 1.25, 0.38) * s, giro)
		_caixa_suave(st, pulso + giro * Vector3(0.35 * lado, 0.62, 0.15) * s, Vector3(0.75, 0.32, 0.3) * s, giro * Basis(Vector3.FORWARD, deg_to_rad(35.0) * lado))
	st.index()
	return st.commit()


static func pedestal(escala := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := escala
	_caixa(st, Vector3(0, 0.5, 0) * s, Vector3(10.0, 1.0, 10.0) * s)          # base
	_caixa(st, Vector3(0, 1.25, 0) * s, Vector3(9.0, 0.5, 9.0) * s)           # degrau
	_caixa(st, Vector3(0, 4.6, 0) * s, Vector3(7.6, 6.2, 7.6) * s)            # o bloco (capela)
	# as faixas verticais do art déco nas quinas
	for qx in [-1.0, 1.0]:
		for qz in [-1.0, 1.0]:
			_caixa(st, Vector3(3.75 * qx, 4.6, 3.75 * qz) * s, Vector3(0.6, 6.2, 0.6) * s)
	# a porta da capela (moldura saltada e o vão fundo)
	_caixa(st, Vector3(0, 3.0, 3.86) * s, Vector3(2.6, 3.4, 0.16) * s)
	_caixa(st, Vector3(0, 7.85, 0) * s, Vector3(8.4, 0.5, 8.4) * s)           # cornija
	_caixa(st, Vector3(0, 8.4, 0) * s, Vector3(6.8, 0.6, 6.8) * s)            # o patamar dos pés
	_caixa(st, Vector3(0, 8.85, 0) * s, Vector3(5.6, 0.3, 4.4) * s)
	return st.commit()


## A porta (escura), para pintar à parte.
static func porta(escala := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_caixa(st, Vector3(0, 2.7, 3.95) * escala, Vector3(1.6, 2.6, 0.06) * escala)
	return st.commit()


static func _manga(st: SurfaceTool, lado: float, s: float) -> void:
	# borda de cima colada no braço; a de baixo cai em curva (mais funda perto
	# do corpo) e sobe até o antebraço. Pano com espessura (frente e trás).
	var n := 10
	var cima: Array = []
	var baixo: Array = []
	for k in n + 1:
		var u := float(k) / n
		var x := lerpf(2.3, 8.8, u)
		var yc := lerpf(24.6, 24.75, u)
		var yb := lerpf(21.6, 24.3, pow(u, 1.25))
		yb += sin(u * PI * 3.0) * 0.12 * (1.0 - u)   # ondinha do pano
		cima.append(Vector3(x * lado, yc, 0) * s)
		baixo.append(Vector3(x * lado, yb, 0) * s)
	var grade: Array = []
	for f in [0.42, 0.0, -0.42]:
		var linha: Array = []
		for k in n + 1:
			var esp := float(f) * lerpf(1.0, 0.4, float(k) / n)
			linha.append((cima[k] as Vector3) + Vector3(0, 0, esp * s))
		grade.append(linha)
	var g2: Array = []
	for k in n + 1:
		var u := float(k) / n
		var esp := lerpf(0.42, 0.17, u) * s
		var a: Vector3 = cima[k]
		var b: Vector3 = baixo[k]
		var meio := (a + b) * 0.5
		g2.append([a + Vector3(0, 0, esp), meio + Vector3(0, 0, esp * 1.1), b + Vector3(0, 0, esp * 0.6), b, b - Vector3(0, 0, esp * 0.6), meio - Vector3(0, 0, esp * 1.1), a - Vector3(0, 0, esp)])
	# g2 por coluna -> grade por anel (7 voltas em volta do pano)
	var gr: Array = []
	for j in 7:
		var linha: Array = []
		for k in n + 1:
			linha.append(g2[k][j])
		gr.append(linha)
	_grade(st, gr, lado > 0.0)


## Emite uma grade (linhas × colunas) com normais pelas diferenças.
static func _grade(st: SurfaceTool, g: Array, fora: bool) -> void:
	var nl := g.size()
	var nc: int = (g[0] as Array).size()
	var normais: Array = []
	for i in nl:
		var linha: Array = []
		for j in nc:
			var pi_: Vector3 = g[mini(i + 1, nl - 1)][j] - g[maxi(i - 1, 0)][j]
			var pj: Vector3 = g[i][mini(j + 1, nc - 1)] - g[i][maxi(j - 1, 0)]
			var nn := pj.cross(pi_)
			if not fora:
				nn = -nn
			linha.append(nn.normalized() if nn.length_squared() > 1e-12 else Vector3.UP)
		normais.append(linha)
	for i in nl - 1:
		for j in nc - 1:
			# Godot: a frente do triângulo é a do sentido horário (visto de fora)
			var q := [[i, j], [i + 1, j + 1], [i, j + 1], [i, j], [i + 1, j], [i + 1, j + 1]]
			if not fora:
				q = [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]
			for v in q:
				st.set_normal(normais[v[0]][v[1]])
				st.add_vertex(g[v[0]][v[1]])


static func _elipsoide(st: SurfaceTool, c: Vector3, r: Vector3, b: Basis, seg: int, aneis: int) -> void:
	var g: Array = []
	for i in aneis + 1:
		var v := PI * float(i) / aneis - PI * 0.5
		var linha: Array = []
		for j in seg + 1:
			var u := TAU * float(j) / seg
			var p := Vector3(cos(v) * sin(u) * r.x, sin(v) * r.y, cos(v) * cos(u) * r.z)
			linha.append(c + b * p)
		g.append(linha)
	_grade(st, g, true)


## Um tubo por pontos (raios em cada um), de corte elíptico (`achata` em z).
static func _tubo(st: SurfaceTool, pts: Array, raios: Array, seg: int, achata: float) -> void:
	var g: Array = []
	for k in pts.size():
		var p: Vector3 = pts[k]
		var t: Vector3 = (pts[mini(k + 1, pts.size() - 1)] as Vector3) - (pts[maxi(k - 1, 0)] as Vector3)
		t = t.normalized()
		var a := Vector3.UP if absf(t.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var x := t.cross(a).normalized()
		var y := t.cross(x).normalized()
		var linha: Array = []
		for j in seg + 1:
			var u := TAU * float(j) / seg
			var rr: float = raios[k]
			var dz := x * cos(u) * rr * (achata if absf(x.z) > 0.5 else 1.0)
			var dy := y * sin(u) * rr * (achata if absf(y.z) > 0.5 else 1.0)
			linha.append(p + dz + dy)
		g.append(linha)
	# tampas: fecha as pontas puxando para o centro
	var ini: Array = []
	var fim: Array = []
	for j in seg + 1:
		ini.append(pts[0])
		fim.append(pts[-1])
	g.push_front(ini)
	g.append(fim)
	_grade(st, g, true)


static func _caixa(st: SurfaceTool, c: Vector3, t: Vector3, b := Basis.IDENTITY) -> void:
	var h := t * 0.5
	var faces := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT]]
	for f in faces:
		var n: Vector3 = f[0]
		var v: Vector3 = f[1]
		var u: Vector3 = f[2]
		var cc := c + b * (n * h)
		var uu := b * (u * h)
		var vv := b * (v * h)
		var cs := [cc - uu - vv, cc + uu - vv, cc + uu + vv, cc - uu + vv]
		var nn := (b * n).normalized()
		var ordem := [0, 1, 2, 0, 2, 3]
		if ((cs[1] as Vector3) - cs[0]).cross((cs[2] as Vector3) - cs[0]).dot(nn) > 0.0:
			ordem = [0, 2, 1, 0, 3, 2]
		for i in ordem:
			st.set_normal(nn)
			st.add_vertex(cs[i])


## Caixa de cantos arredondados (um elipsoide "quadrado"): a mão.
static func _caixa_suave(st: SurfaceTool, c: Vector3, t: Vector3, b: Basis) -> void:
	var g: Array = []
	var aneis := 8
	var seg := 12
	for i in aneis + 1:
		var v := PI * float(i) / aneis - PI * 0.5
		var linha: Array = []
		for j in seg + 1:
			var u := TAU * float(j) / seg
			var cv := cos(v)
			var sv := sin(v)
			var p := Vector3(_sq(cv) * _sq(sin(u)), _sq(sv), _sq(cv) * _sq(cos(u)))
			linha.append(c + b * Vector3(p.x * t.x * 0.5, p.y * t.y * 0.5, p.z * t.z * 0.5))
		g.append(linha)
	_grade(st, g, true)


static func _sq(x: float) -> float:
	return signf(x) * pow(absf(x), 0.45)
