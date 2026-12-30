extends Node3D
## Desenha a pipa a partir da definição e acompanha o estado do KiteBody.
## Só leitura: nada aqui altera a física.

const SkinsAnimadas := preload("res://game/views/skins_animadas.gd")   # D-342
const Estilos := preload("res://game/views/estilos_pipa.gd")

var _cabresto: ImmediateMesh
const ESCALA_DESENHO := 1.3   ## D-176: a pipa desenhada 30% maior que a da física (só visual); D-300: o Lucas confirmou que o tamanho das pipas estava bom
var _tow := Vector3.ZERO
## D-315: as pipas grandes (gigante, de 1,2 a 1,5 m, com rabiola de 20 e 25 m)
## já têm o tamanho de verdade na física: desenhadas sem os 30% a mais (com
## eles ficavam com ~2 m e a rabiola de 20 m parecia curta perto delas)
var _escala := ESCALA_DESENHO


## D-316: as estampas ficam guardadas depois da primeira vez (antes, quando
## a última pipa com aquela estampa sumia, a imagem saía da memória e a
## próxima pipa igual carregava de novo: um tranco no celular logo depois do
## corte, quando o bot sobe outra pipa).
static var _texturas := {}


static func textura(arq: String) -> Texture2D:
	if not _texturas.has(arq):
		_texturas[arq] = load(arq)
	return _texturas[arq]


## D-316: carrega antes (na tela de carregamento) a estampa das pipas que vão
## aparecer, para não dar tranco quando ela sobe.
static func preparar(estilo: Dictionary) -> void:
	var arq := Estilos.estampa(estilo) if not estilo.is_empty() else ""
	if arq != "" and ResourceLoader.exists(arq):
		textura(arq)


## D-315: quanto a pipa cresce no desenho (as grandes, nada).
static func escala_de(estilo: Dictionary) -> float:
	return 1.0 if bool(estilo.get("gigante", false)) else ESCALA_DESENHO


## D-176: ponto do modelo da física já no tamanho desenhado (o cabresto fica
## no lugar; o resto cresce em volta dele).
func no_desenho(p_local: Vector3) -> Vector3:
	return _tow + (p_local - _tow) * _escala


## D-255: a pipa na mão (carregada e na largada) tem o cabresto curto, como o
## de verdade: o nó a ~16 cm do papel (o da física fica a ~36 cm no desenho,
## e de perto parecia enorme). Só o desenho dessas pipas; a que voa continua
## com o nó no ponto da física. Ligar antes de construir().
var cabresto_curto := false
const NO_CURTO := 0.43   ## fração da distância do nó ao papel na física


## Onde fica o nó do cabresto, no espaço da pipa (antes de crescer).
func _no_cru(def: KiteDefinition) -> Vector3:
	if not cabresto_curto:
		return def.tow_point
	return Vector3(def.tow_point.x, def.tow_point.y, def.tow_point.z * NO_CURTO)


## O nó do cabresto já no desenho (onde a linha amarra), no espaço do nó.
var _no_local := Vector3.ZERO
func ponto_do_no() -> Vector3:
	return _no_local


## D-255: onde a mão segura a pipa: na vareta do meio, no terço de baixo
## (como no Manda Busca), e não no cabresto. No espaço do nó.
var _pegada_local := Vector3.ZERO
func ponto_da_pegada() -> Vector3:
	return _pegada_local


## `estilo` (de estilos_pipa.gd) muda só o desenho: forma e estampa (D-043).
## D-159: materiais que envergam juntos (papel, varetas, barbante do bico)
var _mats_enverga: Array = []
var flexibilidade := 0.7   ## quanto a pipa cede (murcha 1; dura bem menos)
const ENVERGA_MAX := 0.95   ## D-340: rad na ponta da asa com carga cheia (era 0,52)
var _meia_alt := 0.0       ## D-340: meia altura da pipa (do cruzamento às pontas)
var _centro_y := 0.0
var _meia := 0.25

## D-303: a seda e o plástico moles no vento. O vento que bate na pipa (o da
## física: vento menos a velocidade dela) embarriga a vela e faz ela tremer;
## vento afrouxando, ela murcha e fica mole; rajada, enche e estala. Só
## desenho (o voo não muda).
const MOLE := {"seda": 1.0, "transparente": 1.25, "laminado": 0.8, "plastico": 1.25}
const BOJO_MAX := 0.045       ## m de barriga no meio do painel (pipa de 60 cm)
const TREMOR_BASE := 0.003    ## m de tremido com vento firme
const TREMOR_MOLE := 0.014    ## m a mais com a vela frouxa (vento caindo)
const TREMOR_RAJADA := 0.004  ## m a mais na rajada (D-317: era 0,012, parecia tranco)
const PRESSAO_CHEIA := 9.0    ## m/s de vento na vela que a deixa bem cheia
var _mat_vela: ShaderMaterial
var _mole := 1.0
var _bojo := 0.0
var _tremor := 0.0
var _va_lento := 0.0
var _t_vela := -1.0
var _rajada := 0.0
var _frouxa := 0.0
var _fase_bate := randf() * TAU


## D-159: quanto cada modelo cede na puxada (a murcha é a mais mole; raias,
## pipões e lápis também cedem; a britt é dura).
static func flexibilidade_de(estilo: Dictionary) -> float:
	var nome := String(estilo.get("nome", ""))
	# D-340: o Lucas quer a pipa murchando e envergando bem mais (como no
	# Manda Busca), varetas também: todas mais moles
	if nome.contains("Murcha") or nome.contains("Mucha"):
		return 1.0
	if nome.contains("Lápis") or nome.contains("Raia") or nome.contains("Pião") or nome.contains("Raião"):
		return 0.8   # D-196: era 0,55
	if nome.contains("Britt") or nome.contains("Caixão") or nome.contains("Sputnik"):
		return 0.35   # era 0,25
	return 0.7   # era 0,45


func construir(def: KiteDefinition, estilo := {}) -> void:
	for filho in get_children():
		filho.queue_free()
	_mats_enverga.clear()
	flexibilidade = flexibilidade_de(estilo)
	_escala = escala_de(estilo)
	_meia = maxf(absf(def.corners[2].x), absf(def.corners[3].x))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if estilo.is_empty():
		# Vela: triângulos de cima vermelhos, de baixo amarelos.
		for i in def.triangles.size():
			var tri := i / 3
			st.set_color(Color(0.90, 0.18, 0.15) if tri < 2 else Color(1.0, 0.82, 0.20))
			st.set_uv(Vector2(def.triangles[i].x, -def.triangles[i].y))
			st.add_vertex(def.triangles[i])
	elif Estilos.tem_aro(estilo):
		_vela_perfil(st, def, estilo)   # D-162: raquete, balão (contorno curvo)
	else:
		_vela_estampada(st, def, estilo)
	st.generate_normals()
	st.generate_tangents()
	# D-075: papel de seda (fibra, amassado, luz atravessando, varetas por dentro)
	var vela_material := ShaderMaterial.new()
	var mat_nome := Estilos.material(estilo) if not estilo.is_empty() else "seda"
	vela_material.shader = load("res://game/world/shaders/seda_transparente.gdshader" if mat_nome == "transparente" else "res://game/world/shaders/seda.gdshader")
	vela_material.set_shader_parameter("laminado", 1.0 if mat_nome == "laminado" else 0.0)
	# D-203: estampa em imagem (alta resolução, lisa e brilhante)
	var arq_estampa := Estilos.estampa(estilo) if not estilo.is_empty() else ""
	if arq_estampa != "" and ResourceLoader.exists(arq_estampa):
		var ce := contorno(def, estilo)
		var topo_papel: float = (ce[1] as Vector3).y if Estilos.aberto(estilo) else (ce[0] as Vector3).y
		vela_material.set_shader_parameter("estampa", textura(arq_estampa))
		vela_material.set_shader_parameter("usa_estampa", 1.0)
		vela_material.set_shader_parameter("estampa_meia", maxf((ce[1] as Vector3).x, (ce[2] as Vector3).x))
		vela_material.set_shader_parameter("estampa_topo", topo_papel)
		vela_material.set_shader_parameter("estampa_alt", topo_papel - (ce[3] as Vector3).y)
		vela_material.set_shader_parameter("laminado", 0.55)   # plástico impresso: brilha sem virar metal
	var y_sup := def.corners[2].y
	var y_inf := def.corners[2].y - 0.15
	if not estilo.is_empty():
		var cc := contorno(def, estilo)
		y_sup = (cc[1] as Vector3).y
		y_inf = (cc[2] as Vector3).y
	# D-342: skin animada (só as raras) e o mapa do desenho também sem estampa
	var ef := SkinsAnimadas.efeitos_de(estilo)
	if ef != 0:
		vela_material.set_shader_parameter("efeitos", ef)
		vela_material.set_shader_parameter("efeito_cor", SkinsAnimadas.COR_RAIO)
		vela_material.set_shader_parameter("efeito_fase", randf() * 50.0)
		if not (arq_estampa != "" and ResourceLoader.exists(arq_estampa)) and not estilo.is_empty():
			var ce2 := contorno(def, estilo)
			vela_material.set_shader_parameter("estampa_meia", maxf((ce2[1] as Vector3).x, (ce2[2] as Vector3).x))
			vela_material.set_shader_parameter("estampa_topo", (ce2[0] as Vector3).y)
			vela_material.set_shader_parameter("estampa_alt", (ce2[0] as Vector3).y - (ce2[3] as Vector3).y)
	vela_material.set_shader_parameter("ponta_y", def.corners[1].y)   # D-303
	vela_material.set_shader_parameter("fase", randf() * TAU)
	_mat_vela = vela_material
	_mole = MOLE.get(mat_nome, 1.0) * (1.25 if usa_estampa_plastico(estilo) else 1.0)
	vela_material.set_shader_parameter("vareta_sup_y", y_sup)
	vela_material.set_shader_parameter("vareta_inf_y", y_inf)
	if tem_arco(def, estilo):   # D-343: a marca da vareta no papel acompanha o arco
		var cc4 := contorno(def, estilo)
		vela_material.set_shader_parameter("arco_altura", ARCO_ALTURA * ((cc4[0] as Vector3).y - (cc4[1] as Vector3).y))
		vela_material.set_shader_parameter("arco_meia", maxf(absf((cc4[1] as Vector3).x), 0.01))
	if not estilo.is_empty():
		var cc2 := contorno(def, estilo)
		_meia = maxf(absf((cc2[1] as Vector3).x), absf((cc2[2] as Vector3).x))
	# D-340: a vareta do meio dobra em volta do cruzamento das varetas
	_centro_y = y_sup
	var y_topo := def.corners[0].y
	var y_base := def.corners[1].y
	if not estilo.is_empty():
		var cc3 := contorno(def, estilo)
		y_topo = (cc3[0] as Vector3).y
		y_base = (cc3[3] as Vector3).y
	_meia_alt = maxf(absf(y_topo - y_sup), absf(y_sup - y_base))
	_mats_enverga.append(vela_material)
	var vela := MeshInstance3D.new()
	vela.name = "Vela"
	vela.mesh = st.commit()
	vela.material_override = vela_material
	# a pipa não faz sombra em si mesma (senão a luz não atravessa o papel)
	vela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vela)
	_varetas(def, estilo)
	_abas.clear()
	if estilo.has("abas"):
		_fazer_abas(def, estilo)

	# Varetas e cabresto.
	var linhas := ImmediateMesh.new()
	var material := ShaderMaterial.new()   # D-159: o barbante do bico enverga junto
	material.shader = load("res://game/world/shaders/pipa_linha.gdshader")
	_mats_enverga.append(material)
	var top := def.corners[0]
	var bottom := def.corners[1]
	var left := def.corners[2]
	var right := def.corners[3]
	linhas.surface_begin(Mesh.PRIMITIVE_LINES, material)
	linhas.surface_set_color(Color(0.35, 0.22, 0.10))
	if estilo.is_empty():
		for p in [top, bottom, left, right]:
			linhas.surface_add_vertex(p)
	else:
		# vareta central e as duas varetas atravessadas do modelo
		var c := contorno(def, estilo)
		var sup: Vector3 = c[1]
		var inf: Vector3 = c[2]
		# (as varetas agora são de bambu com volume: _varetas)
		pass
		# linha do bico: da ponta da vareta central às pontas da vareta de cima
		if Estilos.aberto(estilo):
			linhas.surface_set_color(Color(0.95, 0.95, 0.95))
			for p in [c[0], sup, c[0], Vector3(-sup.x, sup.y, 0.0)]:
				linhas.surface_add_vertex(p)
		linhas.surface_set_color(Color(0.35, 0.22, 0.10))
	linhas.surface_set_color(Color(0.95, 0.95, 0.95))
	# D-198: o cabresto como o de verdade (fotos e moldes que o Lucas mandou).
	# Só o desenho: a linha continua presa no mesmo ponto da física (o nó).
	var pernas := pernas_do_cabresto(def, estilo)
	var no := _no_cru(def)
	# D-352: o cabresto é só o barbante mole (D-348); a reta dura que ficava
	# junto aparecia em dobro (o Lucas: "ficou o duro e o molengo").
	# (um ponto parado no nó: a superfície não pode ficar vazia)
	linhas.surface_add_vertex(no)
	linhas.surface_add_vertex(no)
	linhas.surface_end()
	# D-091: o cabresto com volume (barbante), para aparecer de perto
	# D-348: mole (faz barriga e balança quando frouxo; shader cabresto_mole)
	var cab := SurfaceTool.new()
	cab.begin(Mesh.PRIMITIVE_TRIANGLES)
	cab.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for k in pernas.size():
		_tubo_mole(cab, pernas[k], no, 0.0011, float(k))
	cab.generate_normals()
	var cab_mat := ShaderMaterial.new()
	cab_mat.shader = preload("res://game/world/shaders/cabresto_mole.gdshader")
	_mat_cabresto = cab_mat
	var cab_no := MeshInstance3D.new()
	cab_no.name = "Cabresto"
	cab_no.mesh = cab.commit()
	cab_no.material_override = cab_mat
	cab_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cab_no)
	var estrutura := MeshInstance3D.new()
	estrutura.name = "Estrutura"
	estrutura.mesh = linhas
	add_child(estrutura)
	_cabresto = linhas
	# D-216: "biquinho" (fotos do Lucas): uma pipinha de papel presa na ponta
	# da antena que a pipa já tem (a vareta do meio acima do papel, com a
	# linha do bico até as pontas), pendurada para baixo, dentro do triângulo
	# da linha do bico. Sem antena nem linha a mais.
	if bool(estilo.get("bico", false)) and Estilos.aberto(estilo):
		var ponta := (contorno(def, estilo)[0] as Vector3)
		var cores_e: Array = estilo.get("cores", [])
		var ca: Color = cores_e[0] if cores_e.size() > 0 else Color(0.1, 0.6, 0.3)
		var cb: Color = cores_e[1] if cores_e.size() > 1 else ca.darkened(0.5)
		var st_b := SurfaceTool.new()
		st_b.begin(Mesh.PRIMITIVE_TRIANGLES)
		var alto := ponta + Vector3(0.0, 0.0, 0.004)
		var meio_y := ponta.y - 0.028
		var baixo := alto - Vector3(0.0, 0.11, 0.0)
		var larg := 0.034
		for lado in [-1.0, 1.0]:
			st_b.set_color(ca if lado < 0.0 else cb)
			var asa := Vector3(lado * larg, meio_y, alto.z)
			for v in [alto, asa, baixo]:
				st_b.add_vertex(v)
		st_b.generate_normals()
		var mq := StandardMaterial3D.new()
		mq.vertex_color_use_as_albedo = true
		mq.cull_mode = BaseMaterial3D.CULL_DISABLED
		mq.roughness = 0.5
		var q := MeshInstance3D.new()
		q.mesh = st_b.commit()
		q.material_override = mq
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.name = "Biquinho"
		add_child(q)
	# D-176: pipas maiores no desenho (pedido do Lucas). Só o desenho cresce,
	# em volta do ponto do cabresto (onde a linha prende): a física (tamanho,
	# área, peso, voo) continua a mesma.
	_tow = def.tow_point
	_no_local = no_desenho(no)
	_pegada_local = no_desenho(Vector3(0.0, lerpf(def.corners[1].y, def.corners[0].y, 0.04), 0.0))   # D-339: no bico de baixo (era 0.25: a vareta do meio)
	var cresce := Transform3D(Basis.from_scale(Vector3.ONE * _escala), def.tow_point * (1.0 - _escala))
	for filho in get_children():
		if not (filho as Node).is_queued_for_deletion() and filho is Node3D:
			(filho as Node3D).transform = cresce * (filho as Node3D).transform


## D-198: de onde saem os barbantes do cabresto até o nó (o tow_point da
## física). Como o Lucas mostrou:
## D-200: todas como a de plástico (foto da pipa preta e a vermelha): duas
## pernas compridas na vareta central, de onde o papel começa em cima (não na
## ponta do bico) e da ponta de baixo, sem estirante.
static func pernas_do_cabresto(def: KiteDefinition, estilo: Dictionary) -> PackedVector3Array:
	var top := def.corners[0]
	var bottom := def.corners[1]
	var f := 0.004   # na frente do papel (o barbante passa pelo furo)
	if estilo.is_empty():
		return PackedVector3Array([Vector3(0.0, top.y - 0.02, f), Vector3(0.0, (top.y + bottom.y) * 0.5, f), Vector3(0.0, bottom.y + 0.02, f), Vector3(def.corners[3].x, def.corners[3].y, f)])
	var c := contorno(def, estilo)
	var cima: Vector3 = c[0]
	var sup: Vector3 = c[1]
	var inf: Vector3 = c[2]
	var baixo: Vector3 = c[3]
	# D-200: o cabresto prende onde o PAPEL começa (o Lucas marcou na foto):
	# nas pipas "abertas" (o bico de cima é só vareta e barbante), no
	# cruzamento da vareta de cima; não na ponta do bico. Embaixo, na ponta.
	var topo_papel := Vector3(0.0, sup.y - 0.01, f) if Estilos.aberto(estilo) else Vector3(0.0, cima.y - 0.02, f)
	# D-344: nas quadradas de vareta em arco (flechinha), o de cima amarra no
	# meio do arco, onde ele cruza a vareta do meio (o Lucas marcou na foto)
	if tem_arco(def, estilo):
		topo_papel = Vector3(0.0, ponto_do_arco(sup, cima, 0.5).y, f)
	var pe := Vector3(0.0, baixo.y + 0.015, f)
	# D-200: o Lucas — todos os cabrestos são como o da pipa de plástico:
	# duas pernas, de onde o papel começa e da ponta de baixo, sem estirante
	return PackedVector3Array([topo_papel, pe])


## D-348: o cabresto mole. folga 0..1 (1 = frouxo, na mão); balanco: o
## quanto balança; empurra: m no mundo (a mão mexeu: ele fica para trás).
var _mat_cabresto: ShaderMaterial
var _folga := 0.0


func cabresto_mole(folga: float, balanco: float, empurra := Vector3.ZERO) -> void:
	if _mat_cabresto == null:
		return
	_mat_cabresto.set_shader_parameter("folga", folga)
	_mat_cabresto.set_shader_parameter("balanco", balanco)
	_mat_cabresto.set_shader_parameter("empurra", empurra)


## D-348: tubo do cabresto em pedaços (para dobrar no shader): UV.x vai de 0
## (na pipa) a 1 (no nó); UV.y é a perna; CUSTOM0 = a perna (xyz) e o
## comprimento (w).
static func _tubo_mole(st: SurfaceTool, a: Vector3, b: Vector3, r: float, perna: float) -> void:
	const PEDACOS := 8
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var v := d.cross(u).normalized() * r
	var anel := [u, v, -u, -v]
	var cu := Color(b.x - a.x, b.y - a.y, b.z - a.z, a.distance_to(b))
	for i in PEDACOS:
		var t0 := float(i) / PEDACOS
		var t1 := float(i + 1) / PEDACOS
		var p0 := a.lerp(b, t0)
		var p1 := a.lerp(b, t1)
		for q in 4:
			var p: Vector3 = anel[q]
			var w: Vector3 = anel[(q + 1) % 4]
			for x in [[p0 + p, t0], [p1 + p, t1], [p1 + w, t1], [p0 + p, t0], [p1 + w, t1], [p0 + w, t0]]:
				st.set_uv(Vector2(float(x[1]), perna))
				st.set_custom(0, cu)
				st.add_vertex(x[0])


## Tubo fino de a até b (barbante do cabresto).
static func _tubo(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var v := d.cross(u).normalized() * r
	var anel := [u, v, -u, -v]
	for q in 4:
		var p: Vector3 = anel[q]
		var w: Vector3 = anel[(q + 1) % 4]
		for x in [a + p, b + p, b + w, a + p, b + w, a + w]:
			st.add_vertex(x)


## Varetas de bambu de verdade (finas, com volume), atrás do papel (D-075).
const ARCO_PASSOS := 12
const ARCO_ALTURA := 0.55   ## D-343: o meio do arco sobe 55% do caminho até a ponta de cima


## D-343: pipa quadrada de uma atravessada só (flechinha, volantines,
## patang): a atravessada é um arco.
static func tem_arco(def: KiteDefinition, estilo: Dictionary) -> bool:
	if estilo.is_empty() or Estilos.tem_aro(estilo):
		return false
	var c := contorno(def, estilo)
	return absf((c[1] as Vector3).y - (c[2] as Vector3).y) < 1e-3


## D-343: o ponto do arco da vareta atravessada (t de 0 a 1, de um lado ao
## outro): nas pontas dos lados, e no meio mais perto da ponta de cima.
static func ponto_do_arco(lado: Vector3, topo: Vector3, t: float) -> Vector3:
	var u := 2.0 * t - 1.0
	return Vector3(lado.x * u, lado.y + ARCO_ALTURA * (topo.y - lado.y) * (1.0 - u * u), 0.0)


func _varetas(def: KiteDefinition, estilo: Dictionary) -> void:
	var pares: Array = []
	if estilo.is_empty():
		pares = [[def.corners[0], def.corners[1]], [def.corners[2], def.corners[3]]]
	else:
		var c := contorno(def, estilo)
		var sup: Vector3 = c[1]
		var inf: Vector3 = c[2]
		pares = [[c[0], c[3]], [Vector3(-sup.x, sup.y, 0.0), sup], [Vector3(-inf.x, inf.y, 0.0), inf]]
		if tem_arco(def, estilo):
			# D-343: pipa quadrada de uma vareta atravessada só (flechinha,
			# volantines, patang): a atravessada é um arco, presa nas pontas
			# dos lados e envergada para cima no meio (como na foto do Lucas)
			pares = [[c[0], c[3]]]
			for ka in ARCO_PASSOS:
				pares.append([ponto_do_arco(sup, c[0], float(ka) / ARCO_PASSOS), ponto_do_arco(sup, c[0], float(ka + 1) / ARCO_PASSOS), true])
		if Estilos.tem_aro(estilo):
			# D-162: o aro de fibra em volta do contorno curvo
			pares = [[c[0], c[3]], [Vector3(-sup.x, sup.y, 0.0), sup]]
			var m_a: Array = estilo["m"]
			var s_a := (def.corners[0].y - def.corners[1].y) / float(m_a[0])
			var pf := Estilos.perfil(estilo)
			for lado_a in [-1.0, 1.0]:
				for q in pf.size() - 1:
					var pa := Vector3(lado_a * pf[q].y * s_a, def.corners[0].y - pf[q].x * s_a, 0.0)
					var pb := Vector3(lado_a * pf[q + 1].y * s_a, def.corners[0].y - pf[q + 1].x * s_a, 0.0)
					if pa.distance_to(pb) > 1e-4 and (pf[q].y > 0.0 or pf[q + 1].y > 0.0):
						pares.append([pa, pb, true])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.72, 0.58, 0.36))
	var r := 0.0028
	for par in pares:
		var a: Vector3 = par[0]
		var b: Vector3 = par[1]
		# vareta atravessada verga um pouco (como na pipa de verdade)
		var passos := 1 if par.size() > 2 else 6
		for k in passos:
			var t0 := float(k) / passos
			var t1 := float(k + 1) / passos
			var p0 := a.lerp(b, t0)
			var p1 := a.lerp(b, t1)
			# D-091: as varetas ficam atrás do papel (o cabresto sai pela frente,
			# virada para o pipeiro), e a vareta atravessada enverga para trás
			# (a envergadura): as pontas vão para trás do meio
			p0.z = -0.004
			p1.z = -0.004
			# D-308: sem a curva fixa para trás: ela saía de trás do papel e,
			# envergando, as pontas passavam da pipa nos lados (e de baixo
			# parecia a vareta caída). O papel e a vareta envergam juntos
			# (envergar_v), como na pipa de verdade, colados.
			var d := (p1 - p0).normalized()
			var lado := d.cross(Vector3.BACK).normalized() * r
			var cima := Vector3.BACK * r
			var anel := [lado, cima, -lado, -cima]
			for q in 4:
				var u: Vector3 = anel[q]
				var w: Vector3 = anel[(q + 1) % 4]
				for v in [p0 + u, p1 + u, p1 + w, p0 + u, p1 + w, p0 + w]:
					st.add_vertex(v)
	st.generate_normals()
	var mat := ShaderMaterial.new()   # D-159: as varetas envergam com o papel
	mat.shader = load("res://game/world/shaders/pipa_peca.gdshader")
	mat.set_shader_parameter("rugosidade", 0.6)
	_mats_enverga.append(mat)
	var m := MeshInstance3D.new()
	m.name = "Varetas"
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


var _abas: Array = []   ## D-134: [pivô, lado] das abas que balançam


## D-134: abas triangulares dos lados (Sputnik, Caixão): presas nas pontas da
## vareta de cima, soltas embaixo; balançam com o vento (mais rápido com a pipa
## andando) — é o que segura a pipa, como uma rabiola.
func _fazer_abas(def: KiteDefinition, estilo: Dictionary) -> void:
	var pts := contorno(def, estilo)
	var sup: Vector3 = pts[1]
	var inf: Vector3 = pts[2]
	var ab: Array = estilo["abas"]
	var comprimento := (sup.y - inf.y + 0.05) * float(ab[0])
	var largura := absf(sup.x) * float(ab[1])
	var cor: Color = (estilo["cores"] as Array)[1]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.7
	for lado in [-1.0, 1.0]:
		var piv := Node3D.new()
		piv.position = Vector3(sup.x * lado, sup.y, 0.002)
		add_child(piv)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.BACK)
		for q in [Vector3.ZERO, Vector3(lado * largura, -comprimento * 0.55, 0.0), Vector3(0.0, -comprimento, 0.0)]:
			st.add_vertex(q)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(mi)
		_abas.append([piv, lado])


## D-159: quanto a pipa está envergando agora: carga 0..1 (puxada, puxão,
## desbico, tenteio) e assimetria −1..1 (no tenteio um lado cede mais).
var _enverga := 0.0
var _assim := 0.0


func envergar(carga: float, assimetria: float, delta: float) -> void:
	# ângulo da ponta da asa: murcha até ~0,42 rad (24°), britt ~6°
	# D-166: 0,42 → 0,48; D-176: 0,62 — varetas de fibra são moles, a pipa
	# murcha (cede nas pontas) bem mais na puxada
	# D-196: 0,62 → 0,52 (o Lucas: algumas pipas muito envergadas); a murcha
	# continua a mais mole (~30° na ponta)
	# D-303: a vela mole também mexe a pipa toda: rajada empurra as asas para
	# trás e, frouxa, as asas "batem" (uma cede, depois a outra) — de longe é o
	# que se vê da seda mole
	var t_bate := Time.get_ticks_msec() / 1000.0
	# D-317: a rajada não dá mais tranco na envergadura (parecia coice da pipa)
	# D-306: só a vela frouxa (sem carga) bate; puxando, a pipa fica firme e
	# simétrica (o bater na puxada parecia a pipa virando de lado)
	assimetria += sin(t_bate * (2.5 + _frouxa * 2.0) + _fase_bate) * 0.5 * _frouxa * _mole * (1.0 - clampf(carga, 0.0, 1.0))
	# D-340: 0,52 → 0,95 rad na ponta da asa (a murcha chega a ~55°)
	var quer := clampf(carga, 0.0, 1.0) * flexibilidade * ENVERGA_MAX
	# cede e volta devagar (a fibra volta). D-341: era 14/6 por segundo; com a
	# envergada maior (D-340) um puxão fechava a pipa num quadro e parecia
	# tranco ("tábua dobrando para frente e para trás")
	var k := 1.0 - exp(-(5.0 if quer > _enverga else 3.0) * delta)
	_enverga = lerpf(_enverga, quer, k)
	_assim = lerpf(_assim, clampf(assimetria, -1.0, 1.0) * 0.35, k)
	for m in _mats_enverga:
		(m as ShaderMaterial).set_shader_parameter("enverga", _enverga)
		(m as ShaderMaterial).set_shader_parameter("assimetria", _assim)
		(m as ShaderMaterial).set_shader_parameter("meia_envergadura", _meia)
		(m as ShaderMaterial).set_shader_parameter("meia_altura", _meia_alt)
		(m as ShaderMaterial).set_shader_parameter("centro_y", _centro_y)
	for a in _abas:
		var piv: Node3D = a[0]
		if not piv.has_meta("p0"):
			piv.set_meta("p0", piv.position)
		var p0: Vector3 = piv.get_meta("p0")
		var u := clampf(p0.x / maxf(_meia, 0.01), -1.3, 1.3)
		var ang := _enverga * u * (1.0 + _assim * signf(u))
		piv.position = p0.rotated(Vector3.UP, ang)


func enverga_atual() -> float:
	return _enverga


static func usa_estampa_plastico(estilo: Dictionary) -> bool:
	return not estilo.is_empty() and Estilos.estampa(estilo) != ""   # estampa impressa: plástico


## D-303: quanto a vela está cheia, mole ou tremendo agora (vem do vento na
## pipa). Devolve [bojo m, tremor m, frequência rad/s].
func vela_no_vento(kite: KiteBody, dt: float) -> Array:
	var va := kite.last_wind - kite.velocity
	var vel := va.length()
	var normal := Basis(kite.rotation).z
	var p := clampf(absf(va.dot(normal)) / PRESSAO_CHEIA, 0.0, 1.3)
	if _va_lento <= 0.0:
		_va_lento = vel
	_va_lento = lerpf(_va_lento, vel, 1.0 - exp(-dt * 1.2))
	var rajada := (vel - _va_lento) / maxf(_va_lento, 2.0)
	var quer_bojo := BOJO_MAX * _mole * (0.2 + 0.8 * minf(p, 1.0)) * (1.0 + 0.4 * clampf(rajada, 0.0, 1.0))
	# enche rápido, murcha um pouco mais devagar
	_bojo = lerpf(_bojo, quer_bojo, 1.0 - exp(-dt * (10.0 if quer_bojo > _bojo else 4.0)))
	var frouxa := clampf(1.0 - p, 0.0, 1.0)
	_rajada = rajada
	_frouxa = frouxa
	var quer_tremor := _mole * (TREMOR_BASE + TREMOR_MOLE * frouxa + TREMOR_RAJADA * clampf(absf(rajada) * 2.0, 0.0, 1.0))
	_tremor = lerpf(_tremor, quer_tremor, 1.0 - exp(-dt * 6.0))
	var freq := 6.0 + 1.6 * vel * (0.6 + 0.4 * minf(p, 1.0))
	return [_bojo, _tremor, freq]


## D-355: na mão (ou chegando nela, já sem a linha puxando), a pipa volta a
## ficar reta: a vareta desenverga e a vela desmurcha (sem vento, sem
## tremer). O Lucas: "quando chega na minha mão deveria ficar normal/reta".
## `rapidez` em 1/s (quanto maior, mais rápido assenta).
func relaxar(delta: float, rapidez := 6.0) -> void:
	var k := 1.0 - exp(-rapidez * maxf(delta, 0.0))
	_enverga = lerpf(_enverga, 0.0, k)
	_assim = lerpf(_assim, 0.0, k)
	for m in _mats_enverga:
		(m as ShaderMaterial).set_shader_parameter("enverga", _enverga)
		(m as ShaderMaterial).set_shader_parameter("assimetria", _assim)
	for a in _abas:
		var piv: Node3D = a[0]
		if piv.has_meta("p0"):
			var p0: Vector3 = piv.get_meta("p0")
			piv.position = p0.rotated(Vector3.UP, _enverga * clampf(p0.x / maxf(_meia, 0.01), -1.3, 1.3))
	_bojo = lerpf(_bojo, 0.0, k)
	_tremor = lerpf(_tremor, 0.0, k)
	if _mat_vela != null:
		_mat_vela.set_shader_parameter("vela_bojo", _bojo)
		_mat_vela.set_shader_parameter("tremor", _tremor)


func atualizar(kite: KiteBody) -> void:
	transform = Transform3D(Basis(kite.rotation), kite.position)
	# D-348: com a linha esticada o cabresto fica quase reto; frouxa, mole
	if _mat_cabresto != null:
		var quer := 0.08 if kite.pull_taut else 0.8
		var nova := move_toward(_folga, quer, 0.05)
		if absf(nova - _folga) > 1e-4:
			_folga = nova
			_mat_cabresto.set_shader_parameter("folga", _folga)
	if _mat_vela != null:
		var agora := Time.get_ticks_msec() / 1000.0
		var dt := clampf(agora - _t_vela, 0.0, 0.1) if _t_vela >= 0.0 else 0.016
		_t_vela = agora
		var v: Array = vela_no_vento(kite, maxf(dt, 0.001))
		_mat_vela.set_shader_parameter("vela_bojo", v[0])
		_mat_vela.set_shader_parameter("tremor", v[1])
		_mat_vela.set_shader_parameter("tremor_freq", v[2])
	if not _abas.is_empty():
		var t := Time.get_ticks_msec() / 1000.0
		var vel := kite.velocity.length()
		for a in _abas:
			var piv: Node3D = a[0]
			var lado: float = a[1]
			var bate := sin(t * (9.0 + vel * 1.5) + lado * 1.3) * (0.25 + clampf(vel * 0.06, 0.0, 0.5))
			piv.rotation = Vector3(0.35 + bate, 0.0, lado * 0.12 * sin(t * 5.0 + lado))


## Vela no formato do modelo (D-045): bico, caixa e rabeta com as medidas
## do pipeiro, na escala do comprimento da pipa da física; estampa por ponto.
func _vela_estampada(st: SurfaceTool, def: KiteDefinition, estilo: Dictionary) -> void:
	var pts := contorno(def, estilo)
	var top: Vector3 = pts[0]
	var sup_d: Vector3 = pts[1]
	var inf_d: Vector3 = pts[2]
	var bottom: Vector3 = pts[3]
	var meia := maxf(sup_d.x, inf_d.x)
	var comprimento := top.y - bottom.y
	var tb := (top.y - sup_d.y) / comprimento
	var tc := (top.y - inf_d.y) / comprimento
	# três faixas: bico (ponta → vareta de cima), caixa, rabeta (→ ponta de baixo)
	var nu := 16
	var nv := 6
	# O bico (acima da vareta de cima) não tem papel: só a linha que vai da
	# ponta às pontas da vareta (D-047). A vela começa na vareta de cima.
	var primeira := 1 if Estilos.aberto(estilo) else 0
	for fx in range(primeira, 3):
		var y0: float
		var y1: float
		var w0: float
		var w1: float
		if fx == 0:
			y0 = top.y
			y1 = sup_d.y
			w0 = 0.0
			w1 = sup_d.x
		elif fx == 1:
			y0 = sup_d.y
			y1 = inf_d.y
			w0 = sup_d.x
			w1 = inf_d.x
		else:
			y0 = inf_d.y
			y1 = bottom.y
			w0 = inf_d.x
			w1 = 0.0
		for j in nv:
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			var ya := lerpf(y0, y1, v0)
			var yb := lerpf(y0, y1, v1)
			var wa := lerpf(w0, w1, v0)
			var wb := lerpf(w0, w1, v1)
			for i in nu:
				var u0 := lerpf(-1.0, 1.0, float(i) / nu)
				var u1 := lerpf(-1.0, 1.0, float(i + 1) / nu)
				var p00 := Vector3(u0 * wa, ya, 0.0)
				var p10 := Vector3(u1 * wa, ya, 0.0)
				var p11 := Vector3(u1 * wb, yb, 0.0)
				var p01 := Vector3(u0 * wb, yb, 0.0)
				var c := (p00 + p10 + p11 + p01) * 0.25
				st.set_color(Estilos.cor(estilo, c.x / meia, (top.y - c.y) / comprimento, tb, tc))
				var uvs2 := [Vector2(u0, (top.y - ya) / comprimento), Vector2(u1, (top.y - ya) / comprimento), Vector2(u1, (top.y - yb) / comprimento),
					Vector2(u0, (top.y - ya) / comprimento), Vector2(u1, (top.y - yb) / comprimento), Vector2(u0, (top.y - yb) / comprimento)]
				var kk := 0
				for p in [p00, p10, p11, p00, p11, p01]:
					st.set_uv(Vector2(p.x, -p.y))
					st.set_uv2(uvs2[kk])   # D-303: lado a lado e de cima para baixo (a vela mole)
					kk += 1
					st.add_vertex(p)


## D-162: vela pelo perfil (contorno curvo): faixas entre os pontos do
## perfil; na raquete o cabo (abaixo do aro) não tem papel.
func _vela_perfil(st: SurfaceTool, def: KiteDefinition, estilo: Dictionary) -> void:
	var m: Array = estilo["m"]
	var top := def.corners[0]
	var bottom := def.corners[1]
	var comprimento := top.y - bottom.y
	var s := comprimento / float(m[0])
	var pf := Estilos.perfil(estilo)
	var meia := 0.0
	for q in pf:
		meia = maxf(meia, q.y * s)
	var tb := float(m[3]) / float(m[0])
	var nu := 16
	for k in pf.size() - 1:
		var ya := top.y - pf[k].x * s
		var yb := top.y - pf[k + 1].x * s
		var wa := pf[k].y * s
		var wb := pf[k + 1].y * s
		if ya - yb < 1e-5 or (wa < 1e-5 and wb < 1e-5):
			continue
		for i in nu:
			var u0 := lerpf(-1.0, 1.0, float(i) / nu)
			var u1 := lerpf(-1.0, 1.0, float(i + 1) / nu)
			var p00 := Vector3(u0 * wa, ya, 0.0)
			var p10 := Vector3(u1 * wa, ya, 0.0)
			var p11 := Vector3(u1 * wb, yb, 0.0)
			var p01 := Vector3(u0 * wb, yb, 0.0)
			var c := (p00 + p10 + p11 + p01) * 0.25
			st.set_color(Estilos.cor(estilo, c.x / maxf(meia, 1e-4), (top.y - c.y) / comprimento, 0.0, tb))
			var uvs2 := [Vector2(u0, (top.y - ya) / comprimento), Vector2(u1, (top.y - ya) / comprimento), Vector2(u1, (top.y - yb) / comprimento),
				Vector2(u0, (top.y - ya) / comprimento), Vector2(u1, (top.y - yb) / comprimento), Vector2(u0, (top.y - yb) / comprimento)]
			var kk := 0
			for p in [p00, p10, p11, p00, p11, p01]:
				st.set_uv(Vector2(p.x, -p.y))
				st.set_uv2(uvs2[kk])   # D-303
				kk += 1
				st.add_vertex(p)


## Pontos do contorno (lado direito): [ponta de cima, vareta de cima, vareta
## de baixo, ponta de baixo], na escala da pipa da física.
static func contorno(def: KiteDefinition, estilo: Dictionary) -> Array:
	var m: Array = estilo["m"]
	var top := def.corners[0]
	var bottom := def.corners[1]
	var s := (top.y - bottom.y) / float(m[0])
	var sup := Vector3(float(m[1]) * 0.5 * s, top.y - float(m[3]) * s, 0.0)
	var inf := Vector3(float(m[2]) * 0.5 * s, top.y - (float(m[3]) + float(m[4])) * s, 0.0)
	if Estilos.tem_aro(estilo):
		inf = sup   # D-162: raquete e balão: uma vareta atravessada (no meio do aro)
	return [Vector3(0.0, top.y, 0.0), sup, inf, Vector3(0.0, bottom.y, 0.0)]
