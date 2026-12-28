extends Node3D
## Mãos em primeira pessoa (D-089): duas mãos humanas (modelos CC0 com unhas,
## pele realista e esqueleto) presas à câmera, que seguem o que a física está
## fazendo — a mão da frente é a mão da linha do pipeiro (Pilot.arm_offset:
## recua quando puxa, avança quando afrouxa), os dedos apertam com a tensão,
## e cada comando tem um movimento próprio:
## - puxando: braçada, uma mão depois da outra, dedos fechados;
## - mandando: dedos abertos deixando a linha correr, a outra mão alimenta;
## - desbicando/tenteando: estalo rápido do pulso (para o lado do toque).
## Na largada (pipa na mão): amarrar no cabresto, levar até a beira, erguer e
## soltar. A animação só mostra o que a física faz; não comanda nada.

const MODELO_D := preload("res://game/assets/maos/Hand_Nails_R.gltf")
const MODELO_E := preload("res://game/assets/maos/Hand_Nails_L.gltf")
const SHADER := preload("res://game/views/shaders/mao.gdshader")
const SHADER_LINHA := preload("res://game/views/shaders/mao_linha.gdshader")
const POSES := ["default_pose", "pinch_tight", "pinch_large", "pinch_flat", "grip", "hold", "cup", "grip_3"]
const FOV_MAOS := 58.0   ## campo de visão das mãos durante o voo (a câmera dá zoom na pipa)

var _mao := {}           ## "d"/"e" -> {raiz, esqueleto, poses, ossos}
var _material: ShaderMaterial
var _material_braco: ShaderMaterial
var _linha_mat: ShaderMaterial
var _linha_malha := ImmediateMesh.new()
var _linha_no: MeshInstance3D
var _escala := 1.0       ## tan(fov da câmera / 2) / tan(fov das mãos / 2)
var _t := 0.0
var _fase_bracada := 0.0
var _fase_alimenta := 0.0
var _atual := {}         ## "d"/"e" -> Transform3D suavizado
var _pesos := {}         ## "d"/"e" -> {pose: peso} suavizado
var cor_linha := Color(0.95, 0.95, 0.95)
var cores_linha: Array = []   ## D-151: linha de 2 ou 3 cores (o pedaço nas mãos também)
var cor_avoada := Color(0.9, 0.9, 0.9)   ## D-220: a linha da avoada (dando o nó)
var _no_tempo := 0.0   ## D-220
var _no_dur := 4.4
var folga_linha := 0.03  ## m de barriga da linha entre as mãos
var _mao_frente := "d"   ## a mão que segura a linha que vai para a pipa
var _bracada := false    ## puxando: a linha sai da mão que está mais à frente (sem salto)
var _rapido := false     ## braçada: segue a mão sem atraso
var pronto := false
var _fase_passo := 0.0
var _sem_linha := false  ## D-137: mãos soltas (sem linha)
var _no_linha := false   ## D-140: dando o nó: a sua linha vai da mão direita para a lata no chão
## D-149: jeito da mão da linha: +1 fechada (puxando/desbicando: punho fechado,
## a linha passando por cima do indicador), -1 aberta (mandando: dedos
## esticados, a linha correndo solta), 0 normal. Os braços (BracosView) leem.
var jeito := {"d": 0.0, "e": 0.0}

## D-205: a carretilha na mão esquerda (como no Manda Busca): a esquerda segura
## o cabo da carretilha o voo todo; a direita desbica e manda linha; puxando,
## a direita põe o dedo num furo da lateral e gira a carretilha rápido,
## enrolando a linha. Tudo no referencial da câmera (sem a escala_vm).
const Carretilha3D := preload("res://game/views/carretilha_3d.gd")
const CARR_CENTRO := Vector3(-0.1555, -0.0989, -0.4581)   ## D-227: anda meia largura a mais no eixo: o cabo (a mão esquerda) fica no mesmo lugar
const CARR_EIXO := Vector3(0.9, 0.22, 0.38)   ## D-206: quase de frente, um pouco para a direita
var segura_carretilha := false   ## neste quadro a esquerda está com a carretilha
var giro_carretilha := 0.0       ## rad (o desenho da carretilha lê)
## D-339: inspecionando a carretilha (0 na mão, 1 na frente dos olhos) e o giro dela
var carr_mostra := 0.0
var carr_giro := 0.0
const CARR_MOSTRA := Vector3(-0.03, -0.05, -0.34)
const CARR_ANDANDO := Vector3(-0.035, -0.035, 0.06)   ## D-342: mais perto do corpo, andando
var _carr_andando := 0.0
var _na_carr := 0.0              ## 0 = direita na linha, 1 = dedo no furo
var _furo := 0
var _off := {"d": Vector3.ZERO, "e": Vector3.ZERO}   ## ponto da mão no referencial do pulso
var _carr_resp := 0.0


## tom: 0 = pele clara, 1 = escura (mistura das duas fotos de pele).
func preparar(tom := 0.45) -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("pele_clara", load("res://game/assets/maos/caucasian_realistic_baseColor.png"))
	_material.set_shader_parameter("pele_escura", load("res://game/assets/maos/african_realistic_baseColor.png"))
	_material.set_shader_parameter("relevo", load("res://game/assets/maos/hands_normal.png"))
	_material.set_shader_parameter("orm", load("res://game/assets/maos/hands_occlusionRoughnessMetallic.png"))
	_material.set_shader_parameter("tom", tom)
	_material.set_shader_parameter("tinta", Color(0.8, 0.7, 0.62))
	_material_braco = _material.duplicate() as ShaderMaterial
	_material_braco.set_shader_parameter("braco", true)
	_material_braco.set_shader_parameter("cor_braco", Color(0.7, 0.5, 0.4).lerp(Color(0.36, 0.24, 0.18), tom))
	for lado in ["d", "e"]:
		var cena: PackedScene = MODELO_D if lado == "d" else MODELO_E
		var raiz := Node3D.new()
		raiz.name = "Mao_" + lado
		add_child(raiz)
		var m := cena.instantiate()
		raiz.add_child(m)
		var esq: Skeleton3D = null
		for n in m.find_children("*", "Skeleton3D", true, false):
			esq = n
		for n in m.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			mi.material_override = _material
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 4.0
		# antebraço (a camiseta é de manga curta). D-090: cápsula comprida, que
		# começa por dentro do pulso (esconde o corte do modelo da mão) e vai
		# até fora da tela; margem de recorte grande, porque o campo de visão
		# das mãos põe o braço na tela num lugar diferente de onde a câmera
		# acha que ele está (no iPhone ele sumia).
		var braco := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.034
		cap.height = 0.62
		cap.radial_segments = 20
		cap.rings = 6
		braco.mesh = cap
		braco.material_override = _material_braco
		braco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		braco.extra_cull_margin = 4.0
		# a cápsula (eixo Y) vai do pulso para trás (+Z da mão), um pouco para baixo.
		# D-091: na medida da abertura do pulso do modelo (medida nos vértices:
		# centro x ∓3,8 mm, y −2,4 mm; meia largura 24 mm de lado, 32 mm de
		# polegar a mindinho) — antes ficava torto e aparecia o corte.
		var giro := Basis(Vector3.RIGHT, deg_to_rad(90.0 + 6.0))
		var centro := Vector3(-0.0038 if lado == "d" else 0.0038, -0.0024, 0.0)
		braco.transform = Transform3D(giro * Basis.from_scale(Vector3(0.78, 1.0, 1.0)), centro + giro * Vector3(0.0, 0.31 - 0.03, 0.0))
		raiz.add_child(braco)
		if lado == "e":
			_relogio(raiz, centro, giro)
		var poses := {}
		var suf := "R" if lado == "d" else "L"
		for p in POSES:
			poses[p] = _ler_pose("res://game/assets/maos/poses/%s_%s.res" % [p, suf], esq)
		var ossos := {}
		if esq != null:
			for nome in ["Thumb_Tip", "Index_Intermediate", "Index_Tip", "Middle_Proximal", "Wrist"]:
				ossos[nome] = esq.find_bone("%s_%s" % [nome, suf])
		_mao[lado] = {"raiz": raiz, "esqueleto": esq, "poses": poses, "ossos": ossos}
		_atual[lado] = Transform3D.IDENTITY
		_pesos[lado] = {"pinch_tight": 1.0}
	_linha_mat = ShaderMaterial.new()
	_linha_mat.shader = SHADER_LINHA
	_linha_no = MeshInstance3D.new()
	_linha_no.name = "LinhaNasMaos"
	_linha_no.mesh = _linha_malha
	_linha_no.material_override = _linha_mat
	_linha_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_linha_no.extra_cull_margin = 4.0
	add_child(_linha_no)
	pronto = true


var _mats_relogio: Array = []


func _mat_relogio(cor: Color, metal: float, aspereza: float, brilho := Color(0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/views/shaders/relogio.gdshader")
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("aspereza", aspereza)
	m.set_shader_parameter("brilho", brilho)
	_mats_relogio.append(m)
	return m


## D-142: relógio de prata no pulso esquerdo: pulseira de elos (anel de metal
## em volta do antebraço), caixa redonda com aro, mostrador azul-escuro com
## os ponteiros e a coroa do lado.
func _relogio(raiz: Node3D, centro: Vector3, giro: Basis) -> void:
	var r := Node3D.new()
	r.name = "Relogio"
	# no antebraço, 4 cm atrás do pulso
	r.transform = Transform3D(giro, centro + giro * Vector3(0.0, 0.045, 0.0))
	raiz.add_child(r)
	var prata := _mat_relogio(Color(0.8, 0.81, 0.84), 1.0, 0.2)
	var pulseira := MeshInstance3D.new()
	var anel := TorusMesh.new()
	anel.inner_radius = 0.0335
	anel.outer_radius = 0.0395
	anel.rings = 28
	anel.ring_segments = 8
	pulseira.mesh = anel
	pulseira.material_override = prata
	pulseira.scale = Vector3(0.8, 1.0, 1.0)
	r.add_child(pulseira)
	# elos (marquinhas na pulseira)
	for k in 14:
		var a := TAU * k / 14.0
		var elo := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.006, 0.0115, 0.004)
		elo.mesh = bx
		elo.material_override = _mat_relogio(Color(0.62, 0.63, 0.66), 1.0, 0.35)
		elo.position = Vector3(cos(a) * 0.0378 * 0.8, 0.0, sin(a) * 0.0378)
		elo.rotation.y = -a
		r.add_child(elo)
	# a caixa fica em cima do pulso (lado de fora: -Z do antebraço aqui)
	var caixa := Node3D.new()
	caixa.position = Vector3(0.0, 0.0, -0.041)
	caixa.rotation.x = -PI * 0.5
	r.add_child(caixa)
	var corpo := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.019
	cil.bottom_radius = 0.0205
	cil.height = 0.009
	cil.radial_segments = 28
	corpo.mesh = cil
	corpo.material_override = prata
	caixa.add_child(corpo)
	var aro := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.0155
	tor.outer_radius = 0.0195
	tor.rings = 28
	tor.ring_segments = 6
	aro.mesh = tor
	aro.position = Vector3(0.0, 0.0048, 0.0)
	aro.material_override = _mat_relogio(Color(0.88, 0.89, 0.92), 1.0, 0.12)
	caixa.add_child(aro)
	var mostrador := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.0158
	disco.bottom_radius = 0.0158
	disco.height = 0.001
	disco.radial_segments = 28
	mostrador.mesh = disco
	mostrador.position = Vector3(0.0, 0.0046, 0.0)
	mostrador.material_override = _mat_relogio(Color(0.03, 0.06, 0.14), 0.2, 0.15, Color(0.01, 0.02, 0.05))
	caixa.add_child(mostrador)
	# índices das horas e ponteiros
	for k in 12:
		var a2 := TAU * k / 12.0
		var ind := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = Vector3(0.0012, 0.0008, 0.0035 if k % 3 == 0 else 0.002)
		ind.mesh = b2
		ind.material_override = _mat_relogio(Color(0.92, 0.93, 0.95), 1.0, 0.2, Color(0.15, 0.15, 0.15))
		ind.position = Vector3(sin(a2) * 0.0128, 0.0054, cos(a2) * 0.0128)
		ind.rotation.y = a2
		caixa.add_child(ind)
	for p in [[0.009, 0.0016, 0.9], [0.0125, 0.0011, 2.6]]:
		var pt := MeshInstance3D.new()
		var b3 := BoxMesh.new()
		b3.size = Vector3(float(p[1]), 0.0006, float(p[0]))
		pt.mesh = b3
		pt.material_override = _mat_relogio(Color(0.95, 0.95, 0.97), 1.0, 0.15, Color(0.2, 0.2, 0.2))
		var piv := Node3D.new()
		piv.position = Vector3(0.0, 0.0058, 0.0)
		piv.rotation.y = float(p[2])
		pt.position = Vector3(0.0, 0.0, float(p[0]) * 0.45)
		piv.add_child(pt)
		caixa.add_child(piv)
	var coroa := MeshInstance3D.new()
	var c2 := CylinderMesh.new()
	c2.top_radius = 0.0025
	c2.bottom_radius = 0.0025
	c2.height = 0.004
	coroa.mesh = c2
	coroa.material_override = prata
	coroa.position = Vector3(0.0215, 0.0, 0.0)
	coroa.rotation.z = PI * 0.5
	caixa.add_child(coroa)
	# D-256: as 33 peças viram UMA malha com uma superfície por material (6):
	# o relógio custava 33 desenhos por quadro (nunca sai da conta: margem de 4 m)
	var juntas := {}   # material -> SurfaceTool
	var mat_de := {}   # D-326: assinatura -> o material que representa os iguais
	for n in r.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var t := mi.transform
		var p: Node = mi.get_parent()
		while p != r and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var mat: Material = mi.material_override
		# D-326: materiais iguais (mesma cor, brilho, textura...) mas objetos
		# diferentes viram um só: o relógio ainda saía com 31 desenhos
		var chave: Variant = _assinatura_material(mat)
		if not mat_de.has(chave):
			mat_de[chave] = mat
		mat = mat_de[chave]
		if not juntas.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			juntas[mat] = st
		for k in mi.mesh.get_surface_count():
			(juntas[mat] as SurfaceTool).append_from(mi.mesh, k, t)
	for n in r.get_children():
		r.remove_child(n)
		n.queue_free()
	var malha := ArrayMesh.new()
	var mats: Array = []
	for mat in juntas:
		(juntas[mat] as SurfaceTool).commit(malha)
		mats.append(mat)
	var unico := MeshInstance3D.new()
	unico.name = "RelogioJunto"
	unico.mesh = malha
	for k in mats.size():
		unico.set_surface_override_material(k, mats[k])
	unico.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unico.extra_cull_margin = 4.0
	r.add_child(unico)


## D-326: o que define a aparência de um material (dois com a mesma
## assinatura desenham igual).
static func _assinatura_material(mat: Material) -> Variant:
	if mat is StandardMaterial3D:
		var m := mat as StandardMaterial3D
		return "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [m.albedo_color, m.metallic, m.roughness, m.emission_enabled, m.emission,
			m.emission_energy_multiplier, m.transparency, m.shading_mode, m.albedo_texture, m.cull_mode]
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null:
		var sm := mat as ShaderMaterial
		var partes := [sm.shader.resource_path]
		for u in sm.shader.get_shader_uniform_list():
			partes.append(str(sm.get_shader_parameter(String(u["name"]))))
		return "|".join(partes)
	return mat


## Rotação de cada osso numa pose (o primeiro quadro da animação da pose).
func _ler_pose(caminho: String, esq: Skeleton3D) -> Dictionary:
	var out := {}
	if esq == null or not ResourceLoader.exists(caminho):
		return out
	var a := load(caminho) as Animation
	if a == null:
		return out
	for i in a.get_track_count():
		var osso := esq.find_bone(String(a.track_get_path(i).get_concatenated_subnames()))
		if osso < 0:
			continue
		match a.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				out[osso] = a.rotation_track_interpolate(i, 0.0)
			Animation.TYPE_VALUE:
				var v: Variant = a.value_track_interpolate(i, 0.0)
				if v is Quaternion:
					out[osso] = v
	return out


func _aplicar_pesos(lado: String) -> void:
	var m: Dictionary = _mao[lado]
	var esq: Skeleton3D = m["esqueleto"]
	if esq == null:
		return
	var pesos: Dictionary = _pesos[lado]
	var acum := {}
	var soma := 0.0
	for p in pesos:
		var w: float = pesos[p]
		if w <= 0.001:
			continue
		var pose: Dictionary = m["poses"].get(p, {})
		soma += w
		for osso in pose:
			var q: Quaternion = pose[osso]
			if acum.has(osso):
				acum[osso] = (acum[osso] as Quaternion).slerp(q, w / soma)
			else:
				acum[osso] = q
	for osso in acum:
		esq.set_bone_pose_rotation(osso, acum[osso])


func _rumo_pesos(lado: String, alvo: Dictionary, k: float) -> void:
	var p: Dictionary = _pesos[lado]
	for nome in POSES:
		var a: float = p.get(nome, 0.0)
		var b: float = alvo.get(nome, 0.0)
		p[nome] = lerpf(a, b, k)
		if not is_finite(p[nome]):
			p[nome] = b if is_finite(b) else 0.0   # D-225


static func _finito(t: Transform3D) -> bool:
	return t.origin.is_finite() and t.basis.x.is_finite() and t.basis.y.is_finite() and t.basis.z.is_finite()


static func _rot(pitch: float, yaw: float, roll: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), deg_to_rad(roll)), EULER_ORDER_YXZ)


## estado:
##   modo: "voo" | "mao" | "amarrar" | "andar" | "erguer"
##   arm (m, Pilot.arm_offset), tensao (N), haul (m/s, + puxa), desbico (s desde o
##   último toque), lado (±1), puxao (bool), fase (0..1 da fase da largada),
##   pipa (Vector3, centro da pipa na mão em coordenadas da câmera)
func atualizar(cam: Camera3D, estado: Dictionary, delta: float) -> void:
	if not pronto:
		return
	_t += delta
	for lado_m in ["d", "e"]:
		var rz := _mao[lado_m]["raiz"] as Node3D
		var o := rz.transform.basis.inverse() * (_ponto_mao_modelo(lado_m) - rz.transform.origin)
		_off[lado_m] = o.limit_length(0.12)
	var modo: String = estado.get("modo", "voo")
	# D-215: andando pela laje ou com a pipa na mão escolhendo, a carretilha
	# também fica na mão esquerda (antes ia para o chão e te seguia)
	segura_carretilha = modo in ["voo", "recolher", "solto", "mao"] or bool(estado.get("uma_mao", false))
	_carr_andando = move_toward(_carr_andando, 1.0 if bool(estado.get("uma_mao", false)) else 0.0, 0.08)
	carr_mostra = float(estado.get("carr_mostra", 0.0))
	carr_giro = float(estado.get("carr_giro", 0.0))
	# D-232: segurando a linha da avoada (antes do nó) a linha não está na
	# carretilha: as duas mãos puxam a linha e a carretilha fica no chão
	var sem_carr := bool(estado.get("sem_carretilha", false))
	if sem_carr:
		segura_carretilha = false
	var girar := 0.0   ## voltas por segundo da carretilha (+ enrola, - solta)
	var dedo_no_furo := false
	_escala = 1.0
	# D-140: no nó a câmera está com o zoom da pipa no alto: as mãos usam o
	# mesmo campo de visão próprio do voo (antes ficavam fora da tela)
	if modo == "voo" or modo == "recolher" or (modo == "no_linha" and cam.fov < 50.0):
		_escala = tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(FOV_MAOS) * 0.5)
	for mat in [_material, _material_braco, _linha_mat]:
		mat.set_shader_parameter("escala_vm", _escala)
	for mat in _mats_relogio:
		mat.set_shader_parameter("escala_vm", _escala)
	var alvo := {}
	var poses := {}
	var flick := 0.0
	_mao_frente = "d"
	_sem_linha = modo == "solto" or modo == "volante" or modo == "carinho" or modo == "bambu" or modo == "marimba" or modo == "mao_sobre_mao"
	_no_linha = modo == "no_linha"
	_rapido = false
	_bracada = false
	var lado_toque: float = estado.get("lado", 1.0)
	var respira := sin(_t * 1.7) * 0.004
	if modo == "voo":
		var arm: float = estado.get("arm", 0.0)
		var tens := clampf(float(estado.get("tensao", 0.0)) / 12.0, 0.0, 1.0)
		var haul: float = estado.get("haul", 0.0)
		var forca := clampf(absf(haul) / 4.0, 0.0, 1.0)
		# D-206: o braço direito mais à frente que o esquerdo (o da carretilha)
		var d := Vector3(0.15, -0.13 + respira + arm * 0.08, -0.52 - arm * 0.3)
		var e := Vector3(-0.13, -0.2 + respira * 0.7, -0.45)
		var rd := Vector3(22.0 + tens * 6.0, 9.0, -14.0)
		var re := Vector3(8.0, -12.0, 18.0)
		var pd := {"pinch_tight": 1.0 - tens * 0.6, "grip": tens * 0.6}
		var pe := {"hold": 1.0}
		folga_linha = lerpf(0.03, 0.01, tens)
		if sem_carr and (haul > 0.2 or bool(estado.get("puxao", false))):
			# D-232: sem a carretilha (segurando a linha da avoada): a braçada
			# de antes (D-092/D-104), uma mão sobre a outra
			var ritmo := clampf(maxf(haul, 0.0) / 0.9, 1.6, 4.6)
			if bool(estado.get("puxao", false)):
				ritmo = 4.6
				forca = 1.0
			_fase_bracada += delta * ritmo
			_rapido = true
			_bracada = true
			var amp := 0.6 + 0.4 * forca
			var ponta := {"d": Vector3(0.025, 0.0, -0.56), "e": Vector3(-0.025, -0.005, -0.56)}
			var corpo := {"d": Vector3(0.08, -0.19, -0.38), "e": Vector3(-0.08, -0.195, -0.38)}
			var res := {}
			for lado in ["d", "e"]:
				var sb := fmod(_fase_bracada + (0.0 if lado == "d" else 0.5), 1.0)
				var sinal := 1.0 if lado == "d" else -1.0
				var f: Vector3 = ponta[lado]
				var c: Vector3 = f.lerp(corpo[lado], amp)
				var pos: Vector3
				var pitch: float
				var pose: Dictionary
				if sb < 0.5:
					var kb := sb / 0.5
					pos = f.lerp(c, kb)
					pitch = lerpf(28.0, -12.0, kb)
					pose = {"grip": 1.0}
				else:
					var kb := smoothstep(0.0, 1.0, (sb - 0.5) / 0.5)
					var arco := sin(kb * PI)
					pos = c.lerp(f, kb) + Vector3(0.05 * sinal, 0.02, 0.03) * arco
					pitch = lerpf(-12.0, 28.0, kb)
					pose = {"pinch_large": 0.7, "default_pose": 0.3}
				res[lado] = [pos, pitch, pose]
			d = res["d"][0]
			e = res["e"][0]
			_mao_frente = "d" if d.z < e.z else "e"
			rd = Vector3(res["d"][1], 9.0, -14.0)
			re = Vector3(res["e"][1], -12.0, 18.0)
			pd = res["d"][2]
			pe = res["e"][2]
			folga_linha = 0.012
		elif sem_carr and haul < -0.2:
			# D-232: mandando sem a carretilha: a direita deixa correr e a
			# esquerda alimenta (como antes da carretilha)
			_fase_alimenta += delta * (0.6 + 1.2 * forca)
			var sa := fmod(_fase_alimenta, 1.0)
			var vai := 0.5 - 0.5 * cos(sa * TAU)
			d += Vector3(0.0, 0.015 * forca, -0.05 * forca)
			e += Vector3(0.03 * vai, 0.05 * vai, -0.09 * vai) * (0.5 + 0.5 * forca)
			rd += Vector3(10.0 * forca, 0.0, -4.0)
			re += Vector3(15.0 * vai, 0.0, 0.0)
			pd = {"pinch_large": 0.7 + 0.3 * forca, "pinch_tight": 0.3 - 0.3 * forca}
			pe = {"pinch_large": vai, "hold": 1.0 - vai}
			folga_linha = 0.03 + 0.03 * forca
		elif haul > 0.2 or bool(estado.get("puxao", false)):
			# PUXANDO (D-205): o dedo no furo da carretilha, girando rápido
			# (antes, D-092, era braçada mão sobre mão)
			girar = clampf(maxf(haul, 0.0) / (TAU * Carretilha3D.RAIO_LINHA), 1.6, 3.2)
			if bool(estado.get("puxao", false)):
				girar = 3.2
				forca = 1.0
			dedo_no_furo = true
			folga_linha = 0.012
		elif haul < -0.2:
			# MANDANDO: dedos abertos, a linha corre; a outra mão alimenta
			_fase_alimenta += delta * (0.6 + 1.2 * forca)
			var s := fmod(_fase_alimenta, 1.0)
			var vai := 0.5 - 0.5 * cos(s * TAU)
			d += Vector3(0.0, 0.015 * forca, -0.05 * forca) + Vector3(sin(_t * 47.0), cos(_t * 39.0), 0.0) * 0.0015 * forca
			rd += Vector3(10.0 * forca, 0.0, -4.0)
			pd = {"pinch_large": 0.7 + 0.3 * forca, "pinch_tight": 0.3 - 0.3 * forca}
			# D-205: a carretilha solta a linha (gira para trás)
			girar = -clampf(absf(haul) / (TAU * Carretilha3D.RAIO_LINHA), 0.5, 6.0)
			folga_linha = 0.03 + 0.03 * forca
		var desde: float = estado.get("desbico", 99.0)
		jeito["d"] = 0.0
		jeito["e"] = 0.0
		if haul < -0.2 and not bool(estado.get("puxao", false)):
			jeito["d"] = -clampf(0.5 + forca, 0.0, 1.0)
		elif bool(estado.get("puxao", false)) or desde < 0.6:
			jeito["d"] = 1.0
		if desde < 0.24:
			# DESBICANDO / TENTEANDO: estalo rápido do pulso para o lado do toque
			var k := desde / 0.24
			flick = sin(k * PI) * (1.0 - k * 0.3)
			pd = {"grip": maxf(0.5, flick), "pinch_tight": 1.0 - maxf(0.5, flick)}
		alvo["d"] = Transform3D(_rot(rd.x, rd.y, rd.z), d)
		alvo["e"] = Transform3D(_rot(re.x, re.y, re.z), e)
		poses["d"] = pd
		poses["e"] = pe
	else:
		jeito["d"] = 0.0
		jeito["e"] = 0.0
		# D-337: os pontos que vêm do mundo (a pipa, a pegada, o cabresto) estão
		# no espaço da câmera de verdade; as mãos são desenhadas com o campo de
		# visão delas (escala_vm). Com a câmera mais aberta (andando, 90°), a
		# mão ia parar 1,8× mais longe do meio da tela: fora da pipa.
		var pipa: Vector3 = _na_tela_das_maos(estado.get("pipa", Vector3(0.0, -0.35, -0.5)))
		var fase: float = estado.get("fase", 0.0)
		match modo:
			"amarrar":
				# D-091: a pipa de frente para os olhos; a mão esquerda segura a
				# vareta do meio embaixo, a direita dá as voltas da linha no cabresto
				var w := _t * TAU * 1.8
				var tp: Transform3D = estado.get("pipa_t", Transform3D(Basis.IDENTITY, pipa))
				tp.origin = _na_tela_das_maos(tp.origin) if estado.has("pipa_t") else tp.origin
				var cab: Vector3 = _na_tela_das_maos(estado["cabresto"]) if estado.has("cabresto") else pipa
				# orientação das mãos no referencial do corpo (dedos para a frente,
				# braço vindo de baixo), não no da câmera, que olha para baixo
				var corpo: Basis = estado.get("corpo", Basis.IDENTITY)
				var embaixo := tp * Vector3(0.0, -0.2, 0.035)
				alvo["e"] = Transform3D(corpo * _rot(-25.0, -20.0, 60.0), embaixo + corpo * Vector3(-0.02, 0.0, 0.03))
				var volta := tp.basis * Vector3(cos(w), sin(w), 0.0) * 0.022
				alvo["d"] = Transform3D(corpo * _rot(-30.0 + sin(w) * 15.0, 25.0, -45.0 + cos(w) * 20.0),
					cab + corpo * Vector3(0.03, -0.02, 0.06) + volta)
				var aperta := 0.5 + 0.5 * sin(w)
				poses["d"] = {"pinch_tight": aperta, "pinch_large": 1.0 - aperta}
				poses["e"] = {"grip": 1.0}
			"andar", "erguer" when bool(estado.get("uma_mao", false)):
				# D-206: a direita segura a pipa e joga para o alto; a esquerda
				# está com a carretilha. D-255: segura na vareta do meio, no
				# terço de baixo (como no Manda Busca), e não no cabresto
				var solta := smoothstep(0.7, 0.95, fase) if modo == "erguer" else 0.0
				var pegada: Vector3 = _na_tela_das_maos(estado["pegada"]) if estado.has("pegada") else pipa + Vector3(0.0, -0.05, 0.0)
				# D-339: inspecionando, a mão gira junto com a pipa (em volta do bico)
				var giro_m := float(estado.get("giro_mao", 0.0))
				var off_m := Basis(Vector3.UP, giro_m) * Vector3(0.01, -0.03 - 0.04 * solta, 0.03)
				alvo["d"] = Transform3D(Basis(Vector3.UP, giro_m) * _rot(40.0 + 30.0 * solta, 10.0, -20.0), pegada + off_m)
				_rapido = estado.has("pegada")   # D-337: a mão acompanha a pipa no balanço do passo (sem atraso)
				alvo["e"] = Transform3D.IDENTITY
				poses["d"] = {"grip": 1.0 - solta, "default_pose": solta}
				poses["e"] = {"grip": 1.0}
				_sem_linha = true
			"andar", "erguer":
				# segurando a pipa pelos lados; erguendo, sobe e solta no fim
				var abre := smoothstep(0.75, 1.0, fase) if modo == "erguer" else 0.0
				alvo["e"] = Transform3D(_rot(70.0, -10.0, 35.0 - 40.0 * abre), pipa + Vector3(-0.17 - 0.1 * abre, -0.08, 0.06))
				alvo["d"] = Transform3D(_rot(70.0, 10.0, -35.0 + 40.0 * abre), pipa + Vector3(0.17 + 0.1 * abre, -0.08, 0.06))
				poses["d"] = {"grip": 1.0 - abre, "default_pose": abre}
				poses["e"] = {"grip": 1.0 - abre, "default_pose": abre}
			"enrolar":
				# D-142: a pipa de costas; a direita segura a rabiola e vai subindo
				# e descendo de um bico ao outro, dando a volta em cada bico; a
				# esquerda segura a pipa pelo lado
				var pt: Vector3 = estado.get("ponto", Vector3(0.05, -0.15, -0.45))
				var pp: Vector3 = estado.get("pipa", Vector3(0.0, -0.15, -0.5))
				alvo["d"] = Transform3D(_rot(35.0, 15.0, -40.0), pt + Vector3(0.025, -0.06, 0.05))
				alvo["e"] = Transform3D(_rot(40.0, -20.0, 50.0), pp + Vector3(-0.2, -0.06, 0.04))
				poses["d"] = {"pinch_tight": 1.0}
				poses["e"] = {"grip": 1.0}
				_sem_linha = true
				_rapido = true
			"recolher":
				# D-205: a pipa vindo: o dedo no furo, girando a carretilha
				# (antes, D-141, mão sobre mão)
				alvo["d"] = Transform3D(_rot(22.0, 9.0, -14.0), Vector3(0.14, -0.17, -0.5))
				alvo["e"] = Transform3D.IDENTITY
				poses["d"] = {"pinch_tight": 1.0}
				poses["e"] = {"grip": 1.0}
				girar = float(estado.get("giro", 3.0))
				dedo_no_furo = true
			"carinho":
				# D-182: a direita desce até a cabeça do cachorro, palma para
				# baixo, e passa para a frente e para trás; a esquerda no joelho
				var r: float = estado.get("r", 0.0)
				var ponto: Vector3 = estado.get("ponto", Vector3(0.1, -0.5, -0.5))
				var repouso_d := Vector3(0.2, -0.3, -0.42)
				alvo["d"] = Transform3D(_rot(lerpf(30.0, 8.0, r), lerpf(12.0, 4.0, r), lerpf(-18.0, -6.0, r)), repouso_d.lerp(ponto, r))
				alvo["e"] = Transform3D(_rot(35.0, -12.0, 18.0), Vector3(-0.22, -0.34 + respira, -0.36))
				poses["d"] = {"default_pose": 1.0}
				poses["e"] = {"default_pose": 0.55, "grip": 0.45}
				_rapido = true
			"volante":
				# D-139: as duas mãos no volante (10 e 2 horas), girando com ele
				var giro: float = estado.get("giro", 0.0)
				var gira := Basis(Vector3.BACK, giro)
				var pd_v: Vector3 = estado.get("d", Vector3(0.15, -0.25, -0.5))
				var pe_v: Vector3 = estado.get("e", Vector3(-0.15, -0.25, -0.5))
				alvo["d"] = Transform3D(gira * _rot(50.0, 25.0, -60.0), pd_v + gira * Vector3(0.03, -0.05, 0.06))
				alvo["e"] = Transform3D(gira * _rot(50.0, -25.0, 60.0), pe_v + gira * Vector3(-0.03, -0.05, 0.06))
				poses["d"] = {"grip": 1.0}
				poses["e"] = {"grip": 1.0}
				_rapido = true
			"no_linha":
				# D-139: dando o nó: a esquerda segura a linha da avoada (que vai
				# para a pipa), a direita leva a lata ao chão, pega a ponta da sua
				# linha, as duas dão as voltas juntas e no fim puxam para apertar
				var t: float = estado.get("t", 0.0)
				var dur: float = estado.get("dur", 4.4)
				_no_tempo = t
				_no_dur = dur
				var lata: Vector3 = estado.get("lata", Vector3(0.12, -0.9, -0.5))
				# D-143: com a cabeça olhando para o chão a lata aparece: a mão vai
				# até ela de verdade; se ainda estiver fora da tela, até a borda
				if lata.z > -0.15:
					lata = Vector3(clampf(lata.x, 0.05, 0.22), -0.34, -0.42)
				elif lata.length() > 0.8:
					lata = lata.normalized() * 0.8   # o braço estica até onde alcança
				# D-220: as mãos mais altas e afastadas (como no vídeo): o nó
				# aparece no meio, entre elas
				var centro := Vector3(0.0, -0.13, -0.4)
				var e_pos := Vector3(-0.1, -0.15, -0.42)
				var d_pos := Vector3(0.16, -0.24, -0.42)
				var pd := {"grip": 1.0}
				var pe := {"pinch_tight": 1.0}
				var lata_mao := lata + Vector3(0.0, 0.1, 0.0)
				if t < 0.8:
					d_pos = d_pos.lerp(lata_mao, smoothstep(0.0, 0.8, t))
				elif t < 1.4:
					d_pos = lata_mao + Vector3(0.0, sin((t - 0.8) / 0.6 * PI) * 0.04, 0.0)
					pd = {"pinch_tight": 1.0}
				elif t < 2.0:
					d_pos = lata_mao.lerp(centro + Vector3(0.11, 0.0, 0.0), smoothstep(1.4, 2.0, t))
					pd = {"pinch_tight": 1.0}
					e_pos = e_pos.lerp(centro + Vector3(-0.11, 0.0, 0.0), smoothstep(1.4, 2.0, t))
				elif t < dur - 0.6:
					# as voltas: a direita gira pequenininho (enrolando a sua
					# linha na da avoada), a esquerda segura firme
					var w := (t - 2.0) * TAU * 1.6
					d_pos = centro + Vector3(0.11 + cos(w) * 0.012, sin(w) * 0.012, 0.0)
					e_pos = centro + Vector3(-0.11, 0.0, 0.0)
					var aperta := 0.5 + 0.5 * sin(w)
					pd = {"pinch_tight": aperta, "pinch_large": 1.0 - aperta}
				else:
					# aperta: as mãos se afastam puxando
					var k := smoothstep(dur - 0.6, dur - 0.2, t)
					d_pos = centro + Vector3(0.11 + 0.04 * k, -0.01 * k, 0.0)
					e_pos = centro + Vector3(-0.11 - 0.04 * k, 0.01 * k, 0.0)
					pd = {"grip": 1.0}
				alvo["d"] = Transform3D(_rot(15.0, 20.0, -35.0), d_pos)
				alvo["e"] = Transform3D(_rot(15.0, -20.0, 35.0), e_pos)
				poses["d"] = pd
				poses["e"] = pe
				_mao_frente = "e"
			"solto":
				# D-137: mãos soltas, sem linha: andando, balançam como os braços
				# de quem anda (uma vai, a outra vem) e sobem e descem com o passo;
				# parado, ficam paradas (só a respiração)
				var vel: float = estado.get("vel", 0.0)
				_fase_passo += delta * (1.1 + 1.0 * vel) * minf(vel * 4.0, 1.0)
				var balanco := sin(_fase_passo * TAU) * vel
				var passo := absf(sin(_fase_passo * TAU)) * vel
				var pulo := 0.04 if bool(estado.get("no_ar", false)) else 0.0
				# D-144: um pouco mais altas, para o pulso (e o relógio) aparecer
				alvo["d"] = Transform3D(_rot(30.0 - 20.0 * balanco, 12.0, -18.0),
					Vector3(0.2, -0.235 + respira - 0.012 * passo + pulo, -0.43 - 0.07 * balanco))
				alvo["e"] = Transform3D(_rot(30.0 + 20.0 * balanco, -12.0, 18.0),
					Vector3(-0.2, -0.245 + respira - 0.012 * passo + pulo, -0.43 + 0.07 * balanco))
				poses["d"] = {"default_pose": 0.55, "grip": 0.45}
				poses["e"] = {"default_pose": 0.55, "grip": 0.45}
			"mao_sobre_mao":
				# D-323: puxando a rabiola (ou a linha) da avoada mão sobre mão:
				# o livre.gd manda onde cada mão está e quanto ela fecha
				var pd_s: Vector3 = estado.get("d", Vector3(0.16, -0.3, -0.3))
				var pe_s: Vector3 = estado.get("e", Vector3(-0.16, -0.3, -0.3))
				var bd_s := _rot(25.0, 12.0, -20.0)
				var be_s := _rot(25.0, -12.0, 20.0)
				alvo["d"] = Transform3D(bd_s, pd_s - bd_s * (_off["d"] as Vector3))
				alvo["e"] = Transform3D(be_s, pe_s - be_s * (_off["e"] as Vector3))
				var gd_s := clampf(float(estado.get("gd", 1.0)), 0.0, 1.0)
				var ge_s := clampf(float(estado.get("ge", 1.0)), 0.0, 1.0)
				poses["d"] = {"grip": gd_s, "default_pose": 1.0 - gd_s}
				poses["e"] = {"grip": ge_s, "default_pose": 1.0 - ge_s}
				_rapido = true
			"marimba":
				# D-320: a esquerda segura a lata da marimba; a direita fica na
				# linha (o ponto "mao_d", que o livre.gd move: girando a pedra,
				# jogando, dando voltas em volta da lata para enrolar)
				var lata_m: Vector3 = estado.get("lata", Vector3(-0.15, -0.26, -0.42))
				var md: Vector3 = estado.get("mao_d", lata_m + Vector3(0.22, 0.05, 0.0))
				var joga := clampf(float(estado.get("joga", 0.0)), 0.0, 1.0)
				alvo["e"] = Transform3D(_rot(20.0, -10.0, 70.0), lata_m + Vector3(-0.045, -0.02, 0.03))
				var bd_m := _rot(30.0 - 50.0 * joga, 15.0, -25.0)
				alvo["d"] = Transform3D(bd_m, md - bd_m * (_off["d"] as Vector3))
				poses["d"] = {"pinch_tight": 1.0 - joga, "default_pose": joga}
				poses["e"] = {"grip": 1.0}
				_rapido = true
			"bambu":
				# D-227: as duas mãos fechadas na vara de bambu: a direita embaixo,
				# a esquerda mais acima (como quem levanta uma vara comprida)
				var base_b: Vector3 = estado.get("base", Vector3(0.13, -0.42, -0.3))
				var dir_b: Vector3 = (estado.get("dir", Vector3.UP) as Vector3).normalized()
				# como a esquerda fecha no cabo da carretilha: o eixo X da mão
				# ao longo da vara e o Z apontando para o cotovelo
				var p_d := base_b + dir_b * 0.06
				var p_e := base_b + dir_b * 0.4
				var zd := Vector3(0.32, -0.45, -0.1) - p_d
				zd = (zd - dir_b * dir_b.dot(zd)).normalized()
				var xd := dir_b * BAMBU_SENTIDO_D
				var bd := Basis(xd, zd.cross(xd), zd)
				var ze := Vector3(-0.3, -0.42, -0.2) - p_e
				ze = (ze - dir_b * dir_b.dot(ze)).normalized()
				var xe := dir_b * BAMBU_SENTIDO_E
				var be := Basis(xe, ze.cross(xe), ze)
				alvo["d"] = Transform3D(bd, p_d - bd * (_off["d"] as Vector3))
				alvo["e"] = Transform3D(be, p_e - be * (_off["e"] as Vector3) + BAMBU_AJUSTE_E)
				poses["d"] = {"grip": 1.0}
				poses["e"] = {"grip": 1.0}
			_:
				# pipa ainda na mão, escolhendo: mãos baixas e soltas
				alvo["d"] = Transform3D(_rot(10.0, 10.0, -10.0), Vector3(0.17, -0.21 + respira, -0.4))
				alvo["e"] = Transform3D(_rot(10.0, -10.0, 10.0), Vector3(-0.17, -0.23 + respira, -0.38))
				poses["d"] = {"hold": 1.0}
				poses["e"] = {"hold": 1.0}
	if segura_carretilha:
		_carretilha_nas_maos(alvo, poses, girar, dedo_no_furo, respira, delta)
	else:
		_na_carr = 0.0
	var k_pos := 1.0 - exp(-(45.0 if _rapido else 16.0) * delta)
	var k_ded := 1.0 - exp(-(40.0 if _rapido else 14.0) * delta)
	for lado in ["d", "e"]:
		_atual[lado] = (_atual[lado] as Transform3D).interpolate_with(alvo[lado], k_pos)
		if lado == "d" and _na_carr > 0.99:
			_atual[lado] = alvo[lado]   # D-205: o dedo acompanha o furo sem atraso
		if not _finito(_atual[lado]):
			# D-225: um número inválido (NaN) não pode sumir com as mãos para sempre
			_atual[lado] = alvo[lado] if _finito(alvo[lado]) else Transform3D(Basis(), Vector3(0.2 if lado == "d" else -0.2, -0.25, -0.42))
		var t: Transform3D = _atual[lado]
		if lado == "d" and flick > 0.0:
			# o estalo vai por cima da suavização (é rápido)
			t.basis = t.basis * _rot(-38.0 * flick, 0.0, 22.0 * flick * lado_toque)
			t.origin += Vector3(0.012 * lado_toque, 0.01, 0.045) * flick
		elif lado == "e" and flick > 0.0 and not segura_carretilha:
			t.origin += Vector3(0.0, 0.0, 0.015) * flick   # D-206: com a carretilha, a esquerda fica parada
		if _finito(t):
			(_mao[lado]["raiz"] as Node3D).transform = t
		_rumo_pesos(lado, poses[lado], k_ded)
		_aplicar_pesos(lado)
	_desenhar_linha()


## D-337: um ponto do espaço da câmera para o espaço das mãos (que é
## desenhado com xy × escala_vm): o ponto aparece no mesmo lugar da tela.
func _na_tela_das_maos(p: Vector3) -> Vector3:
	if _escala <= 0.0 or is_equal_approx(_escala, 1.0):
		return p
	return Vector3(p.x / _escala, p.y / _escala, p.z)


## D-227: pegada no bambu (ajustada vendo as capturas)
const BAMBU_SENTIDO_D := 1.0
const BAMBU_SENTIDO_E := 1.0
const BAMBU_AJUSTE_E := Vector3(0.085, -0.01, 0.0)   ## a mão de cima fecha em volta da vara


## D-205: onde fica a carretilha (no referencial da câmera, sem a escala_vm):
## eixo local X = o eixo da carretilha (a lateral estampada virada para você).
func carretilha_t() -> Transform3D:
	var a := CARR_EIXO.normalized()
	var y := (Vector3.UP - a * a.y).normalized()
	# D-342: andando com a pipa na mão, a carretilha fica mais perto do corpo
	# (o braço esquerdo dobrado, aparece menos)
	var t := Transform3D(Basis(a, y, a.cross(y)), CARR_CENTRO + CARR_ANDANDO * _carr_andando + Vector3(0.0, _carr_resp, 0.0))
	if carr_mostra > 0.0:
		# D-339: inspecionando: a carretilha vem para a frente, de frente para
		# você (o eixo apontando para os olhos), e vira de um lado e do outro
		var ai := Basis(Vector3.UP, carr_giro) * Vector3(0.0, 0.0, 1.0)
		var mostra := Transform3D(Basis(ai, Vector3.UP, ai.cross(Vector3.UP)), CARR_MOSTRA)
		t = t.interpolate_with(mostra, carr_mostra)
	return t


## A carretilha no mundo, com a mesma escala das mãos (campo de visão próprio).
func carretilha_no_mundo(cam: Camera3D) -> Transform3D:
	return cam.global_transform * Transform3D(Basis.from_scale(Vector3(_escala, _escala, 1.0)), Vector3.ZERO) * carretilha_t()


func _furo_pos(k: int) -> Vector3:
	var th := deg_to_rad(22.5 + 45.0 * k)
	var r := Carretilha3D.RAIO * 0.62
	var p := Basis(Vector3.RIGHT, giro_carretilha) * Vector3(Carretilha3D.LARGURA * 0.5 + 0.004, r * sin(th), r * cos(th))
	return carretilha_t() * p


## Por onde a linha sai da carretilha (em cima do carretel).
## D-209: a linha sai por cima da borda da lateral da frente (não atravessa a
## madeira), do lado para onde ela vai (a mão direita, ou a pipa girando).
func ponto_carretel() -> Vector3:
	return _carretel_pontos()[0]


func _carretel_pontos() -> Array[Vector3]:
	var ct := carretilha_t()
	var a := ct.basis.x
	var alvo := ponto_mao("d") if _na_carr <= 0.5 else ct.origin + Vector3(0.15, 0.4, -1.0)
	var dir := alvo - ct.origin
	dir = dir - a * a.dot(dir)
	if dir.length() < 1e-4:
		dir = ct.basis.y
	dir = dir.normalized()
	var borda := ct.origin + a * (Carretilha3D.LARGURA * 0.5 + 0.006) + dir * (Carretilha3D.RAIO + 0.006)
	var carretel := ct.origin + dir * Carretilha3D.RAIO_LINHA
	return [borda, carretel]


func _carretilha_nas_maos(alvo: Dictionary, poses: Dictionary, girar: float, dedo: bool, respira: float, delta: float) -> void:
	_carr_resp = respira
	# D-206: enrolando gira para a frente (horário, olhando a lateral);
	# soltando linha, anti-horário. O eixo X aponta para você: horário = negativo
	giro_carretilha = fmod(giro_carretilha - girar * TAU * delta, TAU * 64.0)
	var ct := carretilha_t()
	var a := ct.basis.x
	var cima := ct.basis.y
	# esquerda (D-207/D-210): a mão vai por trás da carretilha e fecha no
	# cabo (o eixo que sai da lateral de trás); da câmera não se vê a mão nem
	# os dedos, só o braço chegando por baixo, à esquerda
	var cabo := ct * Vector3(-(Carretilha3D.LARGURA * 0.5 + Carretilha3D.CABO * 0.55), 0.0, 0.0)
	var cotovelo := Vector3(-0.32, -0.42, -0.2)
	var ze := cotovelo - cabo
	ze = (ze - a * a.dot(ze)).normalized()
	var be := Basis(a, ze.cross(a), ze)
	alvo["e"] = Transform3D(be, cabo - be * (_off["e"] as Vector3))
	poses["e"] = {"grip": 1.0}
	# direita: o dedo no furo (entra pela frente, a ponta para dentro da lateral)
	var antes := _na_carr
	_na_carr = move_toward(_na_carr, 1.0 if dedo else 0.0, delta / 0.15)
	if _na_carr <= 0.0:
		return
	if antes <= 0.0:
		var melhor := INF
		var pm := ponto_mao("d")
		for k in 8:
			var dd := _furo_pos(k).distance_to(pm)
			if dd < melhor:
				melhor = dd
				_furo = k
	var furo := _furo_pos(_furo)
	var z := a
	var y := (cima - z * z.dot(cima)).normalized()
	var bd := Basis(y.cross(z), y, z) * _rot(-20.0, 0.0, 0.0)
	var t_furo := Transform3D(bd, furo - bd * (_off["d"] as Vector3))
	var t_linha: Transform3D = alvo["d"]
	var w := smoothstep(0.0, 1.0, _na_carr)
	alvo["d"] = Transform3D(t_linha.basis.slerp(bd, w).orthonormalized(), t_linha.origin.lerp(t_furo.origin, w))
	poses["d"] = {"pinch_tight": 1.0}
	if _na_carr > 0.99:
		alvo["d"] = t_furo


## Onde a linha passa na mão (entre o polegar e o indicador), em coordenadas da câmera.
func ponto_mao(lado := "d") -> Vector3:
	return _ponto_mao_modelo(lado)


## D-340: o ponto da mão (dentro do punho fechado) no mundo, onde ele aparece
## na tela (com a escala das mãos).
func ponto_mao_no_mundo(cam: Camera3D, lado := "d") -> Vector3:
	var p := ponto_mao(lado)
	return cam.global_transform * Vector3(p.x * _escala, p.y * _escala, p.z)


## D-205: o ponto da mão no modelo de mão desta vista (sem os braços do
## personagem): base para levar o dedo ao furo e a mão ao cabo.
func _ponto_mao_modelo(lado := "d") -> Vector3:
	if not pronto:
		return Vector3(0.15, -0.15, -0.4)
	var m: Dictionary = _mao[lado]
	var esq: Skeleton3D = m["esqueleto"]
	var raiz: Node3D = m["raiz"]
	if esq == null:
		return raiz.position
	var a := int(m["ossos"].get("Thumb_Tip", -1))
	var b := int(m["ossos"].get("Index_Intermediate", -1))
	if a < 0 or b < 0:
		return raiz.position
	var pa := esq.global_transform * esq.get_bone_global_pose(a).origin
	var pb := esq.global_transform * esq.get_bone_global_pose(b).origin
	return to_local(pa.lerp(pb, 0.5))


## Ponto do mundo que aparece na tela exatamente onde a linha sai da mão da
## frente: daí a linha da física segue até a pipa.
## Por onde a linha da pipa sai das mãos. Na braçada, da mão que está mais à
## frente, passando de uma para a outra aos poucos quando elas se cruzam (antes
## pulava de mão: a linha parecia dar trancos).
## D-149: o meio da palma (por onde a linha passa com a mão fechada).
func ponto_palma(lado := "d") -> Vector3:
	return ponto_mao(lado)


func ponto_saida() -> Vector3:
	if segura_carretilha and _na_carr > 0.5:
		return ponto_carretel()   # D-205: girando a carretilha, a linha sai dela
	if _mao_frente == "e" and not _bracada:
		return ponto_mao("e")
	var pd := ponto_mao("d")
	if not _bracada:
		return pd
	var pe := ponto_mao("e")
	var w := smoothstep(-0.05, 0.05, pd.z - pe.z)   # 0 = direita na frente, 1 = esquerda
	return pd.lerp(pe, w)


func ponto_linha_no_mundo(cam: Camera3D, profundidade := 1.5) -> Vector3:
	var p := ponto_saida()
	var q := Vector3(p.x * _escala, p.y * _escala, p.z)
	if q.z > -0.01:
		return cam.global_transform * q
	return cam.global_transform * (q * (profundidade / -q.z))


func _desenhar_linha() -> void:
	_linha_malha.clear_surfaces()
	if _sem_linha:
		return
	if segura_carretilha:
		# D-205: da mão direita até o carretel (girando, a linha sai direto
		# dele); D-209: passando por cima da borda da lateral
		var cp := _carretel_pontos()
		var pts: Array[Vector3] = []
		if _na_carr <= 0.5:
			var m := ponto_mao("d")
			for i in 9:
				var u := i / 8.0
				pts.append(m.lerp(cp[0], u) + Vector3(0.0, -4.0 * u * (1.0 - u) * folga_linha, 0.0))
		else:
			pts.append(cp[0])
		pts.append(cp[1])
		_linha_reta(pts)
		return
	# da saída (mão da frente) até a outra mão
	var d := ponto_saida()
	var e := ponto_mao("e")
	if _bracada and ponto_mao("e").z < ponto_mao("d").z:
		e = ponto_mao("d")
	if _no_linha:
		_desenhar_no()
		return
	var pts: Array[Vector3] = []
	# D-149: mão fechada (puxando/desbicando): a linha sai por cima do
	# indicador mas passa por dentro da palma antes de ir para a outra mão
	var fechada := clampf(float(jeito.get("d", 0.0)), 0.0, 1.0)
	if fechada > 0.3 and not _bracada and not _no_linha and _mao_frente == "d":
		pts.append(d)
		d = ponto_palma("d")
	# da mão da frente até a de trás, com barriga
	for i in 9:
		var s := i / 8.0
		pts.append(d.lerp(e, s) + Vector3(0.0, -4.0 * s * (1.0 - s) * folga_linha, 0.0))
	# da mão de trás para baixo (o resto da linha, no chão da laje)
	pts.append(e + Vector3(0.03, -0.25, 0.12))
	pts.append(e + Vector3(0.05, -0.6, 0.3))
	_linha_reta(pts)


## D-220: o nó como no vídeo que o Lucas mandou: a esquerda segura a linha da
## avoada (na cor dela, subindo para a pipa), a direita a sua (descendo para a
## carretilha no chão); as pontas se cruzam entre as mãos e a sua linha vai
## dando voltas em volta da da avoada (as voltas aparecem uma a uma) e no fim
## o nó aperta (as voltas se juntam).
func _desenhar_no() -> void:
	var t := _no_tempo
	var e := ponto_mao("e")
	var d := ponto_mao("d")
	var cor_sua := cor_linha
	var cores_sua := cores_linha
	# a linha da avoada: da mão esquerda para cima (a pipa); a física desenha o resto
	var sobe: Array[Vector3] = [e + Vector3(-0.02, 0.35, -0.6), e]
	var pega := t >= 1.4   # a direita já pegou a ponta da sua linha na carretilha
	if not pega:
		# a ponta da linha da avoada fica pendurada da mão
		sobe.append(e + Vector3(0.04, -0.05, 0.0))
		sobe.append(e + Vector3(0.05, -0.12, 0.02))
		cor_linha = cor_avoada
		cores_linha = []
		_linha_reta(sobe)
		cor_linha = cor_sua
		cores_linha = cores_sua
		return
	# o ponto do nó: entre as mãos, um pouco abaixo (a linha pesa)
	var k := e.lerp(d, 0.5) + Vector3(0.0, -0.008, 0.0)
	_largura_linha = 0.0015   # de perto, no meio da tela: a linha mais visível
	var eixo := (e - d).normalized()
	# a ponta da avoada passa do nó (sobra um rabinho)
	sobe.append(k)
	sobe.append(k - eixo * 0.025 + Vector3(0.0, -0.008, 0.0))
	cor_linha = cor_avoada
	cores_linha = []
	_linha_reta(sobe)
	cor_linha = cor_sua
	cores_linha = cores_sua
	# a sua: do chão (a carretilha) até a mão direita e até o nó
	var minha: Array[Vector3] = [d + Vector3(0.05, -0.6, 0.3), d + Vector3(0.03, -0.25, 0.12), d]
	for i in range(1, 5):
		var u := i / 4.0
		minha.append(d.lerp(k, u) + Vector3(0.0, -0.006 * sin(u * PI), 0.0))
	# as voltas: começam em t = 2 s e vão até dur - 0.6; depois aperta
	var voltas := clampf((t - 2.0) / maxf(_no_dur - 2.6, 0.1), 0.0, 1.0) * 6.0
	var aperta := smoothstep(_no_dur - 0.6, _no_dur - 0.2, t)
	var comp := lerpf(0.05, 0.022, aperta)
	var raio := lerpf(0.006, 0.0035, aperta)
	if voltas > 0.0:
		var lado := eixo.cross(Vector3.UP).normalized()
		if lado.length() < 0.1:
			lado = Vector3.FORWARD
		var cima := lado.cross(eixo).normalized()
		var n := int(ceil(voltas * 10.0))
		for j in n + 1:
			var a := (float(j) / 10.0) * TAU
			var ao_longo := (float(j) / 10.0) / 6.0 * comp
			minha.append(k + eixo * ao_longo + (lado * cos(a) + cima * sin(a)) * raio)
	_linha_reta(minha)
	_largura_linha = 0.0009


var _largura_linha := 0.0009


func _linha_reta(pts: Array[Vector3]) -> void:
	if pts.size() == 2:
		# D-205: da mão ao carretel, com uma barriguinha
		var a0: Vector3 = pts[0]
		var b0: Vector3 = pts[1]
		pts = [] as Array[Vector3]
		for i in 9:
			var s := i / 8.0
			pts.append(a0.lerp(b0, s) + Vector3(0.0, -4.0 * s * (1.0 - s) * folga_linha, 0.0))
	_linha_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_linha_malha.surface_set_color(cor_linha)
	var largura := _largura_linha
	var acum := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		if cores_linha.size() > 1:
			# D-151: as cores trocam a cada ~10 cm (de perto, na mão), como a linha no céu
			_linha_malha.surface_set_color(cores_linha[int(acum / 0.1) % cores_linha.size()])
			acum += a.distance_to(b)
		var dir := (b - a).normalized()
		var lado := dir.cross((a + b) * -0.5).normalized() * largura
		_linha_malha.surface_add_vertex(a - lado)
		_linha_malha.surface_add_vertex(a + lado)
		_linha_malha.surface_add_vertex(b + lado)
		_linha_malha.surface_add_vertex(a - lado)
		_linha_malha.surface_add_vertex(b + lado)
		_linha_malha.surface_add_vertex(b - lado)
	_linha_malha.surface_end()
