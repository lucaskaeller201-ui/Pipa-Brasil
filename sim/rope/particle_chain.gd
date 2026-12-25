class_name ParticleChain
extends RefCounted
## RopePhysics / TailPhysics: cadeia de partículas com XPBD.
##
## Usada para a linha (arrasto de cilindro, só a componente perpendicular do
## vento) e para a rabiola (arrasto de fita, em todas as direções).
## Cada segmento é uma restrição de distância com complacência (a linha estica
## um pouco sob tensão, como o náilon).

enum Kind { LINE, TAIL }

const GRAVITY := Vector3(0.0, -9.81, 0.0)
const RHO := 1.2
const GROUND_FRICTION := 0.5  ## fração do deslizamento mantida ao tocar o chão

## Último pipeiro (Flyer) cuja linha encostou nesta cadeia; diz quem cortou.
var last_contact: RefCounted
var contato_resta := 0.0   ## D-199: s que ainda contam como "encostada numa linha" (1 s depois do último contato)
var kind: Kind = Kind.LINE
var pos := PackedVector3Array()
var prev := PackedVector3Array()
## D-197: o quanto a partícula que mais andou neste subpasso andou (desde
## `prev`), atualizado pelo contato antes de cada passada. Duas linhas mais
## longe que isso (somado) não podem ter se atravessado neste subpasso.
var mov_max := 0.0


func medir_mov_max() -> void:
	var m := 0.0
	var n := mini(pos.size(), prev.size())
	for k in n:
		m = maxf(m, pos[k].distance_squared_to(prev[k]))
	mov_max = sqrt(m)
var vel := PackedVector3Array()
var inv_mass := PackedFloat64Array()
var rest := PackedFloat64Array()  ## m: comprimento de repouso de cada segmento
var rest_length := 0.0      ## m: comprimento nominal de um segmento
var compliance_per_meter := 0.0  ## m/N por metro de linha
var mass_per_particle := 0.0
var thickness := 0.0        ## m: diâmetro da linha ou largura da rabiola
var drag_coefficient := 1.0
## D-305: rabiola: quanto do arrasto age ao longo dela (1 = igual em todas as
## direções, como antes). Fita esticada no vento é empurrada de lado (arrasto
## normal), mas escorrega fácil no sentido do comprimento; com menos arrasto
## ao longo ela pende com o peso (curva de verdade) e balança no vento.
var arrasto_ao_longo := 1.0
## D-310: os redemoinhos pequenos do vento (de 8 a 30 m, levados pelo vento)
## mexem a rabiola, que é leve; na pipa e na linha eles se anulam (são
## pequenos perto do tamanho delas e da sua inércia). Intensidade relativa à
## velocidade do vento (0 = sem, como antes; o jogo liga).
static var turbulencia_rabiola := 0.0
const _RED_K := [0.21, 0.42, 0.78]      ## rad/m (λ ≈ 30, 15 e 8 m)
const _RED_A := [0.55, 0.35, 0.2]       ## peso de cada tamanho
const _RED_F := [0.0, 2.1, 4.4]         ## fase
## Combate virtual: desgaste por ponto do material, em faixas de WEAR_BIN
## metros contadas a partir da ponta de fora (lado da pipa). Essa coordenada
## não muda quando a carretilha solta ou enrola linha (isso acontece na mão).
const WEAR_BIN := 0.05
var wear_bins := {}   ## faixa (int) -> desgaste acumulado (float)
var strength := 1.0   ## desgaste em que a linha rompe
var corte := 1.0
var ini_passo := PackedVector3Array()   ## D-196: posições no começo do passo (lado do fio)      ## D-181: quanto esta linha gasta a outra no relô (1 = normal)

var _forces := PackedVector3Array()


func _init(p_kind: Kind, start: Vector3, end: Vector3, segments: int, total_mass: float,
		compliance_per_meter: float, p_thickness: float, p_drag_coefficient: float) -> void:
	kind = p_kind
	var n := segments + 1
	pos.resize(n)
	prev.resize(n)
	vel.resize(n)
	inv_mass.resize(n)
	_forces.resize(n)
	rest.resize(segments)
	mass_per_particle = total_mass / segments
	for i in n:
		pos[i] = start.lerp(end, float(i) / segments)
		prev[i] = pos[i]
		vel[i] = Vector3.ZERO
		inv_mass[i] = segments / total_mass
	rest_length = start.distance_to(end) / segments
	for i in segments:
		rest[i] = rest_length
	self.compliance_per_meter = compliance_per_meter
	thickness = p_thickness
	drag_coefficient = p_drag_coefficient


func size() -> int:
	return pos.size()


func rest_total() -> float:
	var total := 0.0
	for r in rest:
		total += r
	return total


## Muda o comprimento da linha no segmento da mão (índice 0), como uma
## carretilha: positivo solta linha, negativo recolhe. Cria ou remove nós
## para manter os segmentos perto do comprimento nominal.
func change_length(delta: float) -> void:
	if not is_finite(delta) or not is_finite(rest[0]):
		push_warning("change_length: valor inválido (%s); ignorado" % delta)
		return
	delta = clampf(delta, -2.0, 2.0)
	rest[0] += delta
	while rest[0] > 1.5 * rest_length:
		var a := pos[0]
		var b := pos[1]
		var r0 := rest[0]
		var novo := a.lerp(b, (r0 - rest_length) / r0)
		pos.insert(1, novo)
		prev.insert(1, novo)
		vel.insert(1, vel[1])
		inv_mass.insert(1, 1.0 / mass_per_particle)
		_forces.insert(1, Vector3.ZERO)
		rest[0] = r0 - rest_length
		rest.insert(1, rest_length)
	while rest[0] < 0.3 * rest_length and pos.size() > 3:
		rest[0] += rest[1]
		rest.remove_at(1)
		pos.remove_at(1)
		prev.remove_at(1)
		vel.remove_at(1)
		inv_mass.remove_at(1)
		_forces.remove_at(1)
	rest[0] = maxf(rest[0], 0.05)


## D-274: muda o tamanho dos pedaços novos (que a carretilha solta daqui em
## diante), com a massa por metro igual. Linha muito comprida (mais de 260 m)
## usa pedaços de 2,5 m: menos pontos, a física continua leve.
var segmento_longo := false   ## D-274: está com os pedaços de 2,5 m
var _segmento_antes := 0.0


func mudar_segmento(novo: float) -> void:
	if novo <= 0.0 or is_equal_approx(novo, rest_length):
		return
	mass_per_particle *= novo / rest_length
	rest_length = novo


## D-274: liga (linha comprida) ou desliga os pedaços de 2,5 m.
func segmento_para(total: float) -> void:
	if total > 260.0 and not segmento_longo:
		segmento_longo = true
		_segmento_antes = rest_length
		mudar_segmento(maxf(2.5, rest_length))
	elif total < 200.0 and segmento_longo:
		segmento_longo = false
		mudar_segmento(_segmento_antes)


## Coordenada no material: distância ao longo da linha, a partir da ponta de
## fora, do ponto no parâmetro s (0..1) do segmento i.
func material_coordinate(i: int, s: float) -> float:
	var total := (1.0 - s) * rest[i]
	for k in range(i + 1, rest.size()):
		total += rest[k]
	return total


## Inverso de material_coordinate: devolve Vector2(segmento, s) do ponto que
## está a `m` metros da ponta de fora. Satura nas pontas.
func locate_material(m: float) -> Vector2:
	var acumulado := 0.0
	for i in range(rest.size() - 1, -1, -1):
		if acumulado + rest[i] >= m:
			return Vector2(i, clampf(1.0 - (m - acumulado) / rest[i], 0.0, 1.0))
		acumulado += rest[i]
	return Vector2(0, 0.0)


func add_wear(i: int, s: float, amount: float) -> void:
	var faixa := floori(material_coordinate(i, s) / WEAR_BIN)
	wear_bins[faixa] = float(wear_bins.get(faixa, 0.0)) + amount


## Maior desgaste num ponto da linha.
func max_wear() -> float:
	var maior := 0.0
	for v in wear_bins.values():
		maior = maxf(maior, float(v))
	return maior


## Segmento onde está o ponto mais desgastado, ou -1 se não há desgaste.
func weakest_segment() -> int:
	if wear_bins.is_empty():
		return -1
	var pior := 0
	var maior := -1.0
	for k in wear_bins:
		if float(wear_bins[k]) > maior:
			maior = float(wear_bins[k])
			pior = int(k)
	var alvo := (pior + 0.5) * WEAR_BIN
	var acumulado := 0.0
	for i in range(rest.size() - 1, -1, -1):
		acumulado += rest[i]
		if acumulado >= alvo:
			return i
	return 0


## Rompe a cadeia no segmento `segment`. O segmento rompido é dividido ao meio
## (um ponto novo em cada pedaço), para nenhum comprimento de linha sumir.
## Esta cadeia fica com o lado da partícula 0 (a mão, na linha de um pipeiro)
## e a cadeia devolvida fica com o resto, com a ponta solta no começo.
## D-251: `s` (0 a 1) é onde, dentro do segmento, a linha rompe (o ponto do
## cruzamento); antes era sempre o meio do segmento (até meio pedaço de linha
## longe de onde as linhas se cruzavam).
func split(segment: int, s := 0.5) -> ParticleChain:
	var n := pos.size()
	var seg_c := clampi(segment, 0, n - 2)
	var sc := clampf(s, 0.05, 0.95)
	var meio := pos[seg_c].lerp(pos[seg_c + 1], sc)
	var vel_meio := vel[seg_c].lerp(vel[seg_c + 1], sc)
	var metade := rest[seg_c] * sc
	var metade_fora := rest[seg_c] * (1.0 - sc)

	var resto := ParticleChain.new(kind, meio, pos[n - 1], 1, mass_per_particle, compliance_per_meter, thickness, drag_coefficient)
	resto.arrasto_ao_longo = arrasto_ao_longo
	resto.strength = strength
	resto.corte = corte   # D-181
	resto.marca = marca   # D-328
	resto.rest_length = rest_length
	resto.mass_per_particle = mass_per_particle
	resto.pos = PackedVector3Array([meio]) + pos.slice(seg_c + 1)
	resto.prev = PackedVector3Array([meio]) + prev.slice(seg_c + 1)
	resto.vel = PackedVector3Array([vel_meio]) + vel.slice(seg_c + 1)
	resto.inv_mass = PackedFloat64Array([1.0 / mass_per_particle]) + inv_mass.slice(seg_c + 1)
	resto.rest = PackedFloat64Array([metade_fora]) + rest.slice(seg_c + 1)
	resto._forces.resize(resto.pos.size())

	pos = pos.slice(0, seg_c + 1)
	pos.append(meio)
	prev = prev.slice(0, seg_c + 1)
	prev.append(meio)
	vel = vel.slice(0, seg_c + 1)
	vel.append(vel_meio)
	inv_mass = inv_mass.slice(0, seg_c + 1)
	inv_mass.append(1.0 / mass_per_particle)
	rest = rest.slice(0, seg_c)
	rest.append(metade)
	_forces.resize(pos.size())
	# Depois da ruptura o desgaste deixa de importar: os dois pedaços recomeçam.
	wear_bins.clear()
	return resto


## D-251: depois do corte a linha não dá coice. A linha esticada guarda o
## estiramento do náilon (~2% com a tensão do vento do jogo); solta de uma
## vez, ele voltava num tranco. Aqui cada pedaço passa a ter o comprimento
## que tem agora (sem estiramento guardado) e a ponta cortada perde a
## velocidade que tinha (a 3 m dela, até 70%): cai e vai com o vento devagar.
## `ponta_fim`: a ponta cortada é a última partícula (senão, a primeira).
func relaxar(ponta_fim: bool) -> void:
	var n := pos.size()
	if n < 2:
		return
	for i in rest.size():
		var d := pos[i].distance_to(pos[i + 1])
		if d > rest[i]:
			rest[i] = d
	var andado := 0.0
	for k in n:
		var i := n - 1 - k if ponta_fim else k
		if andado > 3.0:
			break
		if inv_mass[i] > 0.0:
			var f := lerpf(0.3, 1.0, andado / 3.0)
			vel[i] *= f
		var j := i - 1 if ponta_fim else i + 1
		if j < 0 or j >= n:
			break
		andado += pos[i].distance_to(pos[j])


## Encurta todos os segmentos por um fator (pré-tensão no lançamento).
func scale_rest(factor: float) -> void:
	for i in rest.size():
		rest[i] *= factor
	rest_length *= factor


func current_length() -> float:
	var total := 0.0
	for i in pos.size() - 1:
		total += pos[i].distance_to(pos[i + 1])
	return total


## Gravidade + arrasto do vento, distribuídos nas partículas.
## D-086: reaproveitar o vento do subpasso anterior (ligado pelo SimWorld leve)
static var reusar_vento := false
var _vento := PackedVector3Array()


func compute_forces(wind: WindField, t: float) -> void:
	# D-325: as mesmas contas, com o que não muda dentro do laço calculado uma
	# vez e as listas em variáveis locais (no celular é o laço mais rodado da
	# física: cada pedaço de cada linha, 3 vezes por passo)
	var n := pos.size()
	var reusa := reusar_vento and _vento.size() == n - 1
	if not reusa:
		_vento.resize(n - 1)
	var p := pos
	var vv := vel
	var im := inv_mass
	var fo := _forces
	for i in n:
		fo[i] = GRAVITY / im[i] if im[i] > 0.0 else Vector3.ZERO
	var k0 := 0.5 * RHO * drag_coefficient * thickness
	var meio_h := 0.5 * _h_ult
	var e_linha := kind == Kind.LINE
	var cruzado := not e_linha and arrasto_ao_longo < 1.0
	var turb := kind == Kind.TAIL and turbulencia_rabiola > 0.0
	for i in n - 1:
		var a := p[i]
		var b := p[i + 1]
		var seg := b - a
		var seg_len := seg.length()
		if seg_len < 1e-6:
			continue
		var e := seg / seg_len
		if not reusa:
			var mid := (a + b) * 0.5
			var w := wind.sample(mid, t)
			if turb:
				w += _redemoinhos(w, mid, t)
			_vento[i] = w
		var vrel: Vector3 = _vento[i] - (vv[i] + vv[i + 1]) * 0.5
		var vr_len := vrel.length()
		var fd: Vector3
		if e_linha:
			var vn := vrel - e * vrel.dot(e)
			fd = vn * (k0 * seg_len * vn.length())
		elif cruzado:
			# princípio do fluxo cruzado (como na linha): de lado conta só a parte
			# do vento que cruza a fita; ao longo, um atrito pequeno
			var vt := e * vrel.dot(e)
			var vn := vrel - vt
			fd = (vn * vn.length() + vt * (vr_len * arrasto_ao_longo)) * (k0 * seg_len)
		else:
			fd = vrel * (k0 * seg_len * vr_len)
		# D-260: o arrasto só pode frear o ponto até a velocidade do vento,
		# nunca passar dela num subpasso (pontos leves da rabiola, puxados
		# rápido, passavam do ponto, voltavam mais rápido e a conta explodia)
		var lim := vr_len / (meio_h * maxf(maxf(im[i], im[i + 1]), 1e-6))
		var fl := fd.length()
		if fl > lim:
			fd *= lim / fl
		fo[i] += fd * 0.5
		fo[i + 1] += fd * 0.5
	_forces = fo


## D-328: marca de quem desenha (a cor da linha do dono). A física não usa;
## passa para os pedaços no split, para um pedaço caído manter a cor.
var marca: Variant = null
var _h_ult := 1.0 / 180.0   ## D-260: o subpasso (para o limite do arrasto)


## D-310: o vento dos redemoinhos num ponto (de lado e para cima/baixo),
## "congelados" e levados pelo vento (a fase anda com a velocidade dele).
static func _redemoinhos(v: Vector3, p: Vector3, t: float) -> Vector3:
	var s := v.length()
	if s < 0.5:
		return Vector3.ZERO
	var d := v / s
	var lado := d.cross(Vector3.UP)
	if lado.length_squared() < 1e-6:
		return Vector3.ZERO
	lado = lado.normalized()
	var x := p.dot(d) - s * t
	var y := p.dot(lado)
	var lat := 0.0
	var ver := 0.0
	for i in 3:
		var k: float = _RED_K[i]
		var a: float = _RED_A[i]
		lat += a * sin(k * x + 0.37 * k * y + float(_RED_F[i]))
		ver += a * sin(k * x * 0.83 - 0.29 * k * y + float(_RED_F[i]) + 1.3)
	return (lado * lat + Vector3.UP * (0.6 * ver)) * (turbulencia_rabiola * s)


func integrate(h: float) -> void:
	_h_ult = h
	for i in pos.size():
		prev[i] = pos[i]
		var w := inv_mass[i]
		if w <= 0.0:
			continue
		vel[i] += _forces[i] * (h * w)
		pos[i] += vel[i] * h


## Uma passada de Gauss-Seidel nas restrições de distância.
## Devolve o multiplicador do primeiro segmento (útil para medir tensão).
func solve_segments(h: float) -> float:
	var alpha_per_meter := compliance_per_meter / (h * h)
	var first_dl := 0.0
	for i in pos.size() - 1:
		var w1 := inv_mass[i]
		var w2 := inv_mass[i + 1]
		var seg_rest := rest[i]
		var wsum := w1 + w2 + alpha_per_meter * seg_rest
		if wsum <= 0.0:
			continue
		var d := pos[i] - pos[i + 1]
		var dist := d.length()
		if dist < 1e-9:
			continue
		var n := d / dist
		var dl := -(dist - seg_rest) / wsum
		pos[i] += n * (w1 * dl)
		pos[i + 1] -= n * (w2 * dl)
		if i == 0:
			first_dl = dl
	return first_dl


## D-245: todas as restrições de distância de uma vez (sistema tridiagonal,
## algoritmo de Thomas), em vez de uma por uma. Na passada uma por uma
## (`solve_segments`) a correção anda um segmento por passada: numa linha de
## 60 a 80 pedaços a tensão não chega inteira ao meio e a linha fica com
## barriga a mais (medido em test_barriga: 4,4% com 10 passadas, 2,3% com 80,
## com a mesma tensão e a mesma altura da pipa). Aqui cada correção já leva
## em conta as vizinhas: é a mesma restrição (mesma complacência, mesmos
## pesos), resolvida até o fim na posição linearizada.
## Linha (i, i+1), n_i = direção de i+1 para i:
##   (w_i + w_{i+1} + α_i) λ_i − w_i (n_i·n_{i−1}) λ_{i−1} − w_{i+1} (n_i·n_{i+1}) λ_{i+1} = −C_i
##   Δp_i = w_i (n_i λ_i − n_{i−1} λ_{i−1})
var _dir := PackedVector3Array()
var _diag := PackedFloat64Array()
var _sup := PackedFloat64Array()
var _lam := PackedFloat64Array()


func solve_direct(h: float) -> float:
	var n := pos.size()
	var m := n - 1
	if m < 1:
		return 0.0
	if _dir.size() != m:
		_dir.resize(m)
		_diag.resize(m)
		_sup.resize(m)
		_lam.resize(m)
	var alpha_per_meter := compliance_per_meter / (h * h)
	for i in m:
		var d := pos[i] - pos[i + 1]
		var dist := d.length()
		var e := d / dist if dist > 1e-9 else Vector3.ZERO
		_dir[i] = e
		_diag[i] = inv_mass[i] + inv_mass[i + 1] + alpha_per_meter * rest[i]
		_lam[i] = -(dist - rest[i]) if dist > 1e-9 else 0.0
	# _sup[i] = coeficiente entre i e i+1 (simétrico)
	for i in m - 1:
		_sup[i] = -inv_mass[i + 1] * _dir[i].dot(_dir[i + 1])
	# eliminação (Thomas): _diag vira o pivô e _lam o lado direito modificado
	for i in range(1, m):
		var piv := _diag[i - 1]
		if absf(piv) < 1e-12:
			continue
		var f := _sup[i - 1] / piv
		_diag[i] -= f * _sup[i - 1]
		_lam[i] -= f * _lam[i - 1]
	# substituição de trás para frente: _lam vira λ
	for i in range(m - 1, -1, -1):
		var acima := _sup[i] * _lam[i + 1] if i < m - 1 else 0.0
		_lam[i] = (_lam[i] - acima) / _diag[i] if absf(_diag[i]) > 1e-12 else 0.0
	for i in n:
		var w := inv_mass[i]
		if w <= 0.0:
			continue
		var dp := Vector3.ZERO
		if i < m:
			dp += _dir[i] * _lam[i]
		if i > 0:
			dp -= _dir[i - 1] * _lam[i - 1]
		pos[i] += dp * w
	return _lam[0]


## Restrição de alcance máximo a partir da partícula 0 (presa na mão):
## nenhuma partícula fica mais longe da mão do que o comprimento de linha até
## ela. Deixa a linha praticamente inextensível com custo baixo.
func solve_max_reach() -> void:
	var anchor := pos[0]
	var limit := 0.0
	for i in range(1, pos.size()):
		limit += rest[i - 1]
		var d := pos[i] - anchor
		# D-191: a raiz só quando pode passar do limite (folga de 1e-6 no
		# quadrado, para a conta de sempre decidir os casos de fronteira)
		if d.length_squared() <= limit * limit * 0.999999:
			continue
		var dist := d.length()
		if dist > limit:
			pos[i] = anchor + d * (limit / dist)


const RABIOLA_ESCORREGA := 0.98   ## D-318 (0,9), D-319 (0,98): quanto do movimento a rabiola mantém no chão


func solve_ground(terreno: Terreno = null) -> void:
	# D-318: a rabiola (fitas de plástico) escorrega no chão; com a de 50 a
	# 100 m, o fim dela arrastando agarrado no chão segurava a pipa baixa
	var atr := GROUND_FRICTION if kind != Kind.TAIL else RABIOLA_ESCORREGA
	if terreno != null:
		# D-152: chão em declive (morro): mesma regra, na altura do terreno
		var teto := terreno.mais_alto
		for i in pos.size():
			var p := pos[i]
			if p.y >= teto:
				continue   # D-166: acima do ponto mais alto do terreno (mesmo resultado)
			var g := terreno.altura(p.x, p.z)
			if p.y < g:
				var q := prev[i]
				pos[i] = Vector3(q.x + (p.x - q.x) * atr, g, q.z + (p.z - q.z) * atr)
		return
	for i in pos.size():
		var p := pos[i]
		if p.y < 0.0:
			var q := prev[i]
			pos[i] = Vector3(q.x + (p.x - q.x) * atr, 0.0, q.z + (p.z - q.z) * atr)


## D-079: não atravessa casas, postes, árvores (ver Obstacles).
func solve_obstacles(obs: Obstacles) -> void:
	# D-191: os mesmos dois testes rápidos do começo de Obstacles.contato()
	# (acima de tudo; acima da forma mais alta da célula) aqui mesmo: sem
	# chamar o resolver para os pontos que não podem tocar nada (resultado igual)
	var amax := obs.altura_max
	var topo: Dictionary = obs._topo
	var cel := Obstacles.CELULA
	for i in pos.size():
		if inv_mass[i] == 0.0:
			continue
		var p := pos[i]
		if p.y > amax:
			continue
		if p.y > float(topo.get(Vector2i(floori(p.x / cel), floori(p.z / cel)), -INF)):
			continue
		var rn: Array = obs.resolver_n(p, prev[i])
		pos[i] = rn[0]
		# D-260: encosto sem quique. Os obstáculos são conferidos só no último
		# subpasso: um ponto que entrou fundo era jogado para fora de uma vez
		# e saía a 200 m/s (a rabiola explodia e a pipa sumia). Agora a saída
		# não vira velocidade para fora: só para de entrar.
		var nn: Vector3 = rn[1]
		if nn != Vector3.ZERO:
			var vn := (pos[i] - prev[i]).dot(nn)
			if vn > 0.0:
				prev[i] += nn * vn
	# D-080: a linha entre dois pontos pega no fio do poste e enrosca
	if obs.fios.is_empty():
		return
	for i in pos.size() - 1:
		var a := pos[i]
		var b := pos[i + 1]
		if minf(a.y, b.y) > obs.fios_altura_max:
			continue
		var c: Array
		if ini_passo.size() == pos.size():
			c = obs.contato_segmento_fio(a, b, ini_passo[i], ini_passo[i + 1])   # D-196
		else:
			c = obs.contato_segmento_fio(a, b, prev[i], prev[i + 1])
		if c.is_empty():
			continue
		var s: float = c[0]
		var n: Vector3 = c[1]
		var wa := inv_mass[i] * (1.0 - s)
		var wb := inv_mass[i + 1] * s
		var soma := wa * (1.0 - s) + wb * s
		if soma <= 1e-9:
			continue
		var k := float(c[2]) / soma
		pos[i] += n * k * wa
		pos[i + 1] += n * k * wb
		# enroscada: quase não escorrega ao longo do fio
		for j in [i, i + 1]:
			if inv_mass[j] == 0.0:
				continue
			var d: Vector3 = pos[j] - prev[j]
			var tang := d - n * d.dot(n)
			pos[j] -= tang * (1.0 - Obstacles.FIO_ATRITO)


func update_velocities(h: float) -> void:
	for i in pos.size():
		vel[i] = ((pos[i] - prev[i]) / h).limit_length(VEL_MAX)


## D-260: nenhum ponto de linha ou rabiola passa disto (bem acima do que
## acontece voando). Se um encosto ou um puxão de restrição jogar um ponto
## longe num subpasso, a velocidade não vira bola de neve até a conta explodir.
const VEL_MAX := 400.0


func max_speed() -> float:
	var m := 0.0
	for v in vel:
		m = maxf(m, v.length())
	return m
