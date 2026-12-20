extends "res://game/views/maos_view.gd"
## Braços do próprio pipeiro em primeira pessoa (D-116). Os movimentos (onde
## cada mão fica e quanto os dedos fecham em cada comando: puxar, mandar,
## desbicar, tentear, largada, guardar) continuam sendo calculados pela
## MaosView; aqui eles vão para o esqueleto do personagem Rocketbox: o braço
## chega no pulso com IK de dois ossos, a mão vira para o lado certo e os
## dedos fecham pelo peso das poses. O personagem é o mesmo do corpo em
## terceira pessoa (mesma pele, mesma manga). A cabeça fica escondida.

const Pessoa := preload("res://game/world/pessoa.gd")
const SHADER_VM := preload("res://game/views/shaders/braco_vm.gdshader")
const Camisas := preload("res://game/world/camisas.gd")
const Anime := preload("res://game/world/anime.gd")
const SHADER_VM_ANIME := preload("res://game/views/shaders/anime_braco_vm.gdshader")   ## D-286
var _anime := {}
## quanto cada pose fecha os dedos (rad por junta)
## (D-117: mão aberta nunca fica espalmada — dedos sempre um pouco dobrados,
## como na mão relaxada de verdade)
const DOBRA := {"grip": 1.3, "grip_3": 1.15, "pinch_tight": 1.0, "hold": 0.85, "cup": 0.75,
	"pinch_large": 0.6, "pinch_flat": 0.5, "default_pose": 0.4}

var _corpo: Node3D
var _eb: Skeleton3D           ## esqueleto do personagem
var _ob := {}                 ## nome curto -> osso
var _jeito_s := {}            ## D-149: jeito da mão suavizado ("r"/"l")
var _rep := {}                ## osso -> rotação de repouso
var _dedos_b := {}            ## "r"/"l" -> [cadeias, eixo, sinal]
var _quadro_mao := {}         ## "r"/"l" -> [frente local, palma local]
var _mats_vm: Array = []
var modelo := 0


func preparar(tom := 0.45) -> void:
	super.preparar(tom)
	for lado in ["d", "e"]:
		(_mao[lado]["raiz"] as Node3D).visible = false   # só calculam o movimento
	usar_personagem(modelo)


## D-280: a cor da manga do agasalho (alfa 0: a roupa do próprio boneco).
var _manga := Color(0, 0, 0, 0)


func usar_manga(c: Color) -> void:
	_manga = c
	for sm in _mats_vm:
		(sm as ShaderMaterial).set_shader_parameter("manga", c)
		(sm as ShaderMaterial).set_shader_parameter("manga_vm", c)


## D-286: a roupa do corpo anime (camisa, mangas) também nos braços da 1ª pessoa
const PARAMS_ROUPA := ["camisa", "camisa2", "camisa3", "estilo", "listras", "n_cores", "manga", "regata", "faixas", "pele",
	"casaco", "detalhe", "forro", "luva", "gola_alta",   # D-287: as mangas do sobretudo
	"quimono", "estampa", "padrao", "enfaixe", "faixa_braco", "peito_nu"]   # D-288: samurai


func copiar_roupa(corpo: Node) -> void:
	if _anime.is_empty() or corpo == null:
		return
	var e: Variant = corpo.get("_anime")
	if not (e is Dictionary) or (e as Dictionary).is_empty():
		return
	var origem := (e as Dictionary)["mat_corpo"] as ShaderMaterial
	for sm in _mats_vm:
		if (sm as ShaderMaterial).shader == SHADER_VM_ANIME:
			for k in PARAMS_ROUPA:
				(sm as ShaderMaterial).set_shader_parameter(k, origem.get_shader_parameter(k))


## D-226: a pele dos braços no tom escolhido (orig: a pele do personagem).
var _tom_mul := Vector3.ONE
var _pele_anime := Color(0.76, 0.54, 0.4)   ## D-286


func usar_tom(alvo: Color, orig: Color) -> void:
	var a := alvo.srgb_to_linear()
	var o := orig.srgb_to_linear()
	_tom_mul = Vector3(a.r / maxf(o.r, 0.001), a.g / maxf(o.g, 0.001), a.b / maxf(o.b, 0.001))
	# D-246: no máximo 1,5× mais claro (o tom "Clara" sobre um boneco moreno
	# multiplicava por mais de 2 e o braço estourava para branco)
	_tom_mul = _tom_mul.clamp(Vector3.ONE * 0.35, Vector3.ONE * 1.5)
	_pele_anime = alvo
	for sm in _mats_vm:
		(sm as ShaderMaterial).set_shader_parameter("tom_mul", _tom_mul)
		(sm as ShaderMaterial).set_shader_parameter("pele", alvo)


## Troca o personagem (o mesmo do corpo do jogador).
func usar_personagem(i: int) -> void:
	modelo = i
	usar_modelo(Pessoa.MODELOS[i % Pessoa.MODELOS.size()] if arquivo == "" else arquivo)


## D-277: o boneco escolhido no Perfil (pelo nome do arquivo).
var arquivo := ""


func usar_modelo(arq: String) -> void:
	arquivo = arq
	if _corpo != null:
		_corpo.queue_free()
		_corpo = null
		_eb = null
	if not Pessoa.disponivel():
		for lado in ["d", "e"]:
			(_mao[lado]["raiz"] as Node3D).visible = true   # sem o personagem: as mãos antigas
		return
	var cena := load(Pessoa.PASTA + arq + ".glb") as PackedScene
	_corpo = cena.instantiate() as Node3D
	_corpo.rotation.y = PI   # o glTF olha para +Z; a câmera olha para -Z
	add_child(_corpo)
	var achados := _corpo.find_children("*", "Skeleton3D", true, false)
	if achados.is_empty():
		return
	_eb = achados[0]
	var nomes := {"ombro_r": "r upperarm", "cot_r": "r forearm", "mao_r": "r hand",
		"ombro_l": "l upperarm", "cot_l": "l forearm", "mao_l": "l hand", "cabeca": "head",
		"med_r": "r finger2", "ind_r": "r finger1", "min_r": "r finger4", "pol_r": "r finger02", "ind1_r": "r finger11",
		"med_l": "l finger2", "ind_l": "l finger1", "min_l": "l finger4", "pol_l": "l finger02", "ind1_l": "l finger11"}
	for k in nomes:
		_ob[k] = _achar(String(nomes[k]))
	for b in _eb.get_bone_count():
		_rep[b] = _eb.get_bone_pose_rotation(b)
	# a cabeça do personagem fica logo atrás e abaixo dos olhos (câmera)
	var cab := _eb.global_transform * _glob(int(_ob["cabeca"])).origin
	_corpo.position += to_local(global_position) - to_local(cab) + Vector3(0.0, -0.12, 0.0)
	# materiais no modelo de visão; cabeça e cabelo escondidos
	_mats_vm.clear()
	_anime = {}
	if Pessoa.ANIME:
		# D-286: os braços do pipeiro anime (a mesma malha do corpo)
		_anime = Anime.montar(_corpo, _eb, arq, Color(0.76, 0.54, 0.4))
		var vm := ShaderMaterial.new()
		vm.shader = SHADER_VM_ANIME
		vm.set_shader_parameter("pele", _pele_anime)
		vm.set_shader_parameter("manga_vm", _manga)
		vm.set_shader_parameter("camisa", Color(0.93, 0.93, 0.9))
		for k in ["corpo", "cabeca", "cabelo"]:
			var mi_a := _anime[k] as MeshInstance3D
			mi_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi_a.extra_cull_margin = 4.0
			mi_a.material_override = vm if k == "corpo" else _invisivel()
		_mats_vm.append(vm)
		for no in _corpo.find_children("bone_cap*", "MeshInstance3D", true, false):
			(no as MeshInstance3D).visible = false
	for no in _corpo.find_children("*", "MeshInstance3D", true, false):
		if not _anime.is_empty():
			break
		var mi := no as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
		for s in mi.mesh.get_surface_count():
			# D-246: o material da própria malha (a foto do Rocketbox). Antes era
			# o material ativo: se a camisa de time (ShaderMaterial, D-224) já
			# estava aplicada no boneco, o braço ficava sem foto e saía BRANCO.
			var orig: Material = mi.mesh.surface_get_material(s)
			if orig == null:
				orig = mi.get_active_material(s)
			# pelo nome do MATERIAL (a malha do corpo inteiro se chama
			# "..._opacity" no Rocketbox e escondia tudo)
			var nome := (orig.resource_name if orig != null else "").to_lower()
			if mi.name.to_lower().begins_with("bone_cap"):
				nome = "bone_cap"
			if nome.contains("head") or nome.contains("hair") or nome.contains("eye") or nome.contains("lash") \
					or nome.contains("teeth") or nome.contains("tongue") or nome.contains("opacity") or nome.contains("bone_cap"):
				mi.set_surface_override_material(s, _invisivel())
				continue
			var sm := ShaderMaterial.new()
			sm.shader = SHADER_VM
			if orig is BaseMaterial3D:
				var bm := orig as BaseMaterial3D
				sm.set_shader_parameter("foto", bm.albedo_texture)
				sm.set_shader_parameter("cor", bm.albedo_color)
				if bm.normal_enabled and bm.normal_texture != null:
					sm.set_shader_parameter("relevo", bm.normal_texture)
					sm.set_shader_parameter("tem_relevo", true)
				if bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
					sm.set_shader_parameter("recorte", bm.alpha_scissor_threshold)
			elif orig is ShaderMaterial:
				# D-246: camisa (roupa_time: "corpo") ou rosto (pele_tom: "foto")
				var so := orig as ShaderMaterial
				var t: Variant = so.get_shader_parameter("corpo")
				if t == null:
					t = so.get_shader_parameter("foto")
				sm.set_shader_parameter("foto", t)
			sm.set_shader_parameter("tom_mul", _tom_mul)
			# D-280: as partes do corpo pelos ossos (a manga do agasalho)
			if mi.skin != null:
				var arr := PackedInt32Array()
				arr.resize(128)
				arr.fill(5)
				for b in mini(mi.skin.get_bind_count(), 128):
					arr[b] = Camisas.parte_do_osso(String(mi.skin.get_bind_name(b)))
				sm.set_shader_parameter("partes", arr)
			sm.set_shader_parameter("manga", _manga)
			mi.set_surface_override_material(s, sm)
			_mats_vm.append(sm)
	_preparar_maos()
	if MANGAS:
		_criar_mangas()
	if _anime.is_empty():
		_criar_fitas_nos_dedos()   # D-286: o punho anime não tem dedos soltos
	# D-144: o relógio de prata vai no pulso esquerdo do personagem (antes ele
	# foi posto nas mãos antigas, que ficam escondidas: por isso não aparecia)
	if _pulso == null:
		_pulso = Node3D.new()
		_pulso.name = "PulsoEsquerdo"
		add_child(_pulso)
		_relogio(_pulso, Vector3.ZERO, Basis.IDENTITY)


var _pulso: Node3D   ## D-144: segue o pulso esquerdo (o relógio é filho dele)


## D-144: põe o relógio no pulso esquerdo: eixo Y do antebraço (do pulso para
## o cotovelo), a caixa (-Z) para as costas da mão.
func _seguir_pulso() -> void:
	if _pulso == null or _eb == null:
		return
	var m := int(_ob.get("mao_l", -1))
	var c := int(_ob.get("cot_l", -1))
	if m < 0 or c < 0 or not _quadro_mao.has("l"):
		_pulso.visible = false
		return
	var para_mim := global_transform.affine_inverse() * _eb.global_transform
	var gm := _glob(m)
	var mao := para_mim * gm.origin
	var cot := para_mim * _glob(c).origin
	var y := (cot - mao).normalized()
	var palma: Vector3 = (para_mim.basis * gm.basis.orthonormalized() * (_quadro_mao["l"][1] as Vector3)).normalized()
	# D-146: a caixa (-Z) vai para as costas da mão: -Z = contra a palma (antes
	# estava do lado da palma, por baixo do pulso)
	var z := (palma - y * palma.dot(y)).normalized() * -1.0
	var x := y.cross(z).normalized()
	# o antebraço do personagem é mais grosso que o das mãos antigas: o
	# relógio fica 30% maior (a pulseira por fora do braço)
	_pulso.transform = Transform3D(Basis(x, y, z).scaled(Vector3.ONE * 1.12), mao - y * 0.06)   # a pulseira logo atrás da mão
	_pulso.visible = true


## D-206: mangas compridas de moletom azul-marinho (como na foto que o Lucas
## mandou): um tubo do ombro ao cotovelo e outro do cotovelo até perto do
## pulso, nos dois braços, seguindo os ossos (o pulso e a mão aparecem).
const COR_MANGA := Color(0.15, 0.19, 0.3)
const MANGAS := false   ## D-208: o Lucas não gostou do casaco; braços sem manga
var _mangas: Array = []   ## [MeshInstance3D, osso de cima, osso de baixo, até onde (0..1), raio de cima, raio de baixo]
var _mat_manga: ShaderMaterial


func _criar_mangas() -> void:
	for m in _mangas:
		(m[0] as Node).queue_free()
	_mangas.clear()
	_mat_manga = ShaderMaterial.new()
	_mat_manga.shader = SHADER_VM
	var branco := Image.create(2, 2, false, Image.FORMAT_RGB8)
	branco.fill(Color(1, 1, 1))
	_mat_manga.set_shader_parameter("foto", ImageTexture.create_from_image(branco))
	_mat_manga.set_shader_parameter("cor", COR_MANGA)
	_mats_vm.append(_mat_manga)
	for l in ["l", "r"]:
		# D-207: mais largas (o braço passava por fora da manga) e com uma
		# junta redonda no cotovelo
		for parte in [["ombro_", "cot_", 1.15, 0.072, 0.064], ["cot_", "mao_", 0.6, 0.066, 0.054]]:
			var mi := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = parte[3]      # em cima (ombro/cotovelo)
			c.bottom_radius = parte[4]   # embaixo (perto da mão)
			c.height = 1.0
			c.radial_segments = 14
			c.rings = 1
			mi.mesh = c
			mi.material_override = _mat_manga
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 4.0
			add_child(mi)
			_mangas.append([mi, int(_ob.get(String(parte[0]) + l, -1)), int(_ob.get(String(parte[1]) + l, -1)), parte[2]])
		var junta := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.068
		esf.height = 0.136
		esf.radial_segments = 14
		esf.rings = 7
		junta.mesh = esf
		junta.material_override = _mat_manga
		junta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		junta.extra_cull_margin = 4.0
		add_child(junta)
		var oc := int(_ob.get("cot_" + l, -1))
		_mangas.append([junta, oc, oc, 0.0])


## D-215: fita protetora verde-escura (atadura elástica) no indicador e no
## médio da mão direita, como na foto do Lucas: um tubo do meio do dedo até
## perto da ponta (a pontinha fica de fora), seguindo os ossos do dedo.
const COR_FITA := Color(0.07, 0.2, 0.13)


func _criar_fitas_nos_dedos() -> void:
	if _eb == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_VM
	# trama da atadura: quadradinhos em diagonal, claro/escuro
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var a := absf(sin((x + y) * 0.7)) * absf(sin((x - y) * 0.7))
			var v := 0.75 + 0.35 * a + randf() * 0.08
			im.set_pixel(x, y, Color(v, v, v))
	var tex := ImageTexture.create_from_image(im)
	mat.set_shader_parameter("foto", tex)
	mat.set_shader_parameter("cor", COR_FITA)
	_mats_vm.append(mat)
	for par in [["r finger11", "r finger12"], ["r finger21", "r finger22"]]:
		var a := _achar(String(par[0]))
		var b := _achar(String(par[1]))
		if a < 0 or b < 0:
			continue
		# dois tubos: a falange do meio (a→b) e a da ponta (de b para a frente,
		# 70% do tamanho da do meio: a pontinha do dedo fica de fora)
		for k in 2:
			var mi := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 1.0
			c.bottom_radius = 0.95
			c.height = 1.0
			c.radial_segments = 12
			c.rings = 1
			mi.mesh = c
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.extra_cull_margin = 4.0
			mi.name = "FitaDedo"
			add_child(mi)
			_fitas.append([mi, a, b, k])


var _fitas: Array = []   ## D-215: [malha, osso do meio, osso da ponta, 0 = meio / 1 = ponta]


func _seguir_fitas() -> void:
	if _eb == null:
		return
	var para_mim := global_transform.affine_inverse() * _eb.global_transform
	for f in _fitas:
		var mi: MeshInstance3D = f[0]
		var ta := para_mim * _glob(int(f[1]))
		var tb := para_mim * _glob(int(f[2]))
		var meio := tb.origin - ta.origin
		var comp := meio.length()
		if comp < 1e-4:
			mi.visible = false
			continue
		var ini: Vector3
		var fim: Vector3
		if int(f[3]) == 0:
			ini = ta.origin.lerp(tb.origin, -0.1)
			fim = tb.origin
		else:
			# a ponta segue o eixo do osso da ponta (o mesmo jeito do meio)
			var eixo := tb.basis.x.normalized()
			if eixo.dot(meio) < 0.0:
				eixo = -eixo
			ini = tb.origin
			fim = tb.origin + eixo * comp * 0.7
		var y := fim - ini
		var l := y.length()
		y /= l
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var r := comp * 0.27   # o dedo tem ~0,55 do tamanho da falange de grossura
		mi.transform = Transform3D(Basis(x * r, -y * l, z * r), (ini + fim) * 0.5)
		mi.visible = true


func _seguir_mangas() -> void:
	if _eb == null:
		return
	var para_mim := global_transform.affine_inverse() * _eb.global_transform
	for m in _mangas:
		var mi: MeshInstance3D = m[0]
		if int(m[1]) < 0 or int(m[2]) < 0:
			mi.visible = false
			continue
		var a := para_mim * _glob(int(m[1])).origin
		var b := para_mim * _glob(int(m[2])).origin
		if int(m[1]) == int(m[2]):
			mi.transform = Transform3D(Basis.IDENTITY, a)   # a junta do cotovelo
			mi.visible = true
			continue
		var fim := a.lerp(b, float(m[3]))
		var y := fim - a
		var comp := y.length()
		if comp < 0.01:
			mi.visible = false
			continue
		y /= comp
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		# o cilindro vai de -0,5 a 0,5 em Y: +0,5 (top) fica em cima (a)
		mi.transform = Transform3D(Basis(-x, -y * comp, z), (a + fim) * 0.5)
		mi.visible = true


func _invisivel() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0, 0, 0, 0)
	return m


func _achar(parte: String) -> int:
	for b in _eb.get_bone_count():
		var n := _eb.get_bone_name(b).to_lower()
		if n.ends_with(parte) and not n.contains("nub"):
			return b
	return -1


func _glob(b: int) -> Transform3D:
	var t := _eb.get_bone_pose(b)
	var p := _eb.get_bone_parent(b)
	while p >= 0:
		t = _eb.get_bone_pose(p) * t
		p = _eb.get_bone_parent(p)
	return t


func _girar_b(b: int, q: Quaternion) -> void:
	var g := _glob(b)
	var nova := Basis(q) * g.basis.orthonormalized()
	var p := _eb.get_bone_parent(b)
	var pai := _glob(p).basis.orthonormalized() if p >= 0 else Basis.IDENTITY
	_eb.set_bone_pose_rotation(b, (pai.inverse() * nova).get_rotation_quaternion())


## Base ortonormal com x = frente e y = palma (ajustada para ser perpendicular).
static func _quadro(frente: Vector3, palma: Vector3) -> Basis:
	var x := frente.normalized()
	var z := x.cross(palma).normalized()
	var y := z.cross(x)
	return Basis(x, y, z)


static func _de_para(a: Vector3, b: Vector3) -> Quaternion:
	if a.length_squared() < 1e-10 or b.length_squared() < 1e-10:
		return Quaternion.IDENTITY
	return Quaternion(a.normalized(), b.normalized())


func _ik(ombro: int, cot: int, mao: int, alvo: Vector3, polo: Vector3) -> void:
	var a := _glob(ombro).origin
	var b := _glob(cot).origin
	var c := _glob(mao).origin
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var para := alvo - a
	var d0 := para.length()
	if d0 < 1e-4:
		return
	var dir := para / d0
	var d := clampf(d0, absf(l1 - l2) + 1e-3, l1 + l2 - 1e-3)
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var lado := (polo - a) - dir * (polo - a).dot(dir)
	if lado.length_squared() < 1e-8:
		lado = dir.cross(Vector3.UP)
	var cotovelo := a + dir * x + lado.normalized() * h
	_girar_b(ombro, _de_para(b - a, cotovelo - a))
	var b2 := _glob(cot).origin
	var c2 := _glob(mao).origin
	_girar_b(cot, _de_para(c2 - b2, a + dir * d - b2))


## Mede, no repouso, para onde a mão aponta (pulso -> dedo médio) e para onde a
## palma olha, no referencial do osso da mão; e o eixo da dobra dos dedos.
## D-117: o quadro (frente = pulso -> dedo médio, palma) da mão XR em
## repouso, no referencial da raiz da mão — medido do MESMO jeito que no
## Rocketbox, para alinhar uma mão na outra sem adivinhar eixos.
var _quadro_xr := {}


func _medir_xr() -> void:
	for par in [["d", "R", 1.0], ["e", "L", -1.0]]:
		var m: Dictionary = _mao[par[0]]
		var esq: Skeleton3D = m["esqueleto"]
		if esq == null:
			continue
		var raiz: Node3D = m["raiz"]
		var para_raiz := raiz.global_transform.affine_inverse() * esq.global_transform
		var ponto := func(nome: String) -> Vector3:
			var b := esq.find_bone("%s_%s" % [nome, par[1]])
			return para_raiz * esq.get_bone_global_rest(b).origin if b >= 0 else Vector3.ZERO
		var pulso: Vector3 = ponto.call("Wrist")
		var frente: Vector3 = ponto.call("Middle_Proximal") - pulso
		var lateral: Vector3 = ponto.call("Index_Proximal") - ponto.call("Little_Proximal")
		var palma := (frente.cross(lateral) * float(par[2])).normalized()
		if frente.length() > 1e-4 and palma.length() > 0.5:
			_quadro_xr[par[0]] = [frente.normalized(), palma]


func _preparar_maos() -> void:
	_medir_xr()
	for lado in ["r", "l"]:
		var m := int(_ob["mao_" + lado])
		var med := int(_ob["med_" + lado])
		var ind := int(_ob["ind_" + lado])
		var mn := int(_ob["min_" + lado])
		if m < 0 or med < 0 or ind < 0 or mn < 0:
			continue
		var g := _glob(m)
		var frente := _glob(med).origin - g.origin
		var lateral := _glob(ind).origin - _glob(mn).origin
		var sinal := 1.0 if lado == "r" else -1.0
		var palma := (frente.cross(lateral) * sinal).normalized()
		var inv := g.basis.orthonormalized().inverse()
		_quadro_mao[lado] = [inv * frente.normalized(), inv * palma]
		# dedos (como no Pessoa): 5 dedos × 3 juntas, eixo e sinal medidos
		var cadeias: Array = []
		for f in 5:
			var cad: Array = []
			for suf in ["", "1", "2"]:
				var b := _achar("%s finger%d%s" % [lado, f, suf])
				if b >= 0:
					cad.append(b)
			if not cad.is_empty():
				cadeias.append(cad)
		if cadeias.size() < 3:
			continue
		var indic: Array = cadeias[1]
		var polegar := _glob(int((cadeias[0] as Array)[0])).origin
		var melhor := INF
		var eixo := Vector3(0, 0, 1)
		var sg_m := 1.0
		for e in [Vector3(0, 0, 1), Vector3(0, 1, 0)]:
			for sg in [1.0, -1.0]:
				for b in indic:
					_eb.set_bone_pose_rotation(b, _rep[b] * Quaternion(e, sg * 0.9))
				var dd := _glob(int(indic[indic.size() - 1])).origin.distance_to(polegar)
				if dd < melhor:
					melhor = dd
					eixo = e
					sg_m = sg
				for b in indic:
					_eb.set_bone_pose_rotation(b, _rep[b])
		_dedos_b[lado] = [cadeias, eixo, sg_m]


func atualizar(cam: Camera3D, estado: Dictionary, delta: float) -> void:
	super.atualizar(cam, estado, delta)
	if _eb == null:
		return
	for sm in _mats_vm:
		(sm as ShaderMaterial).set_shader_parameter("escala_vm", _escala)
	for b in _rep:
		_eb.set_bone_pose_rotation(b, _rep[b])
	var para_esq := _eb.global_transform.affine_inverse() * global_transform
	for par in [["d", "r", 1.0], ["e", "l", -1.0]]:
		var lado_x: String = par[0]
		var l: String = par[1]
		var sx: float = par[2]
		var t: Transform3D = (_mao[lado_x]["raiz"] as Node3D).transform   # pulso, no referencial da câmera
		var alvo := para_esq * t
		var ombro := int(_ob["ombro_" + l])
		if ombro < 0:
			continue
		# cotovelo para baixo e para fora
		var polo := para_esq * (Vector3(0.18 * sx, -0.25, 0.05) + Vector3(0.35 * sx, -0.5, 0.15))
		_ik(ombro, int(_ob["cot_" + l]), int(_ob["mao_" + l]), alvo.origin, polo)
		# a mão aponta como a da MaosView: dedos para -Z, palma para -Y
		if _quadro_mao.has(l):
			var m := int(_ob["mao_" + l])
			var gb := _glob(m).basis.orthonormalized()
			var q: Array = _quadro_mao[l]
			var f1: Vector3 = gb * (q[0] as Vector3)
			var p1: Vector3 = gb * (q[1] as Vector3)
			var qx: Array = _quadro_xr.get(lado_x, [Vector3(0, 0, -1), Vector3(0, -1, 0)])
			var f2 := (alvo.basis * (qx[0] as Vector3)).normalized()
			var p2 := (alvo.basis * (qx[1] as Vector3)).normalized()
			var giro := (_quadro(f2, p2) * _quadro(f1, p1).inverse()).orthonormalized().get_rotation_quaternion()
			# D-117: metade da torção vai para o antebraço (o pulso não dá
			# meia-volta sozinho, o "braço de exorcista")
			var cot := int(_ob["cot_" + l])
			var eixo := (_glob(m).origin - _glob(cot).origin).normalized()
			var tw := Vector3(giro.x, giro.y, giro.z).dot(eixo) * eixo
			var torcao := Quaternion(tw.x, tw.y, tw.z, giro.w).normalized()
			if torcao.w < 0.0:
				torcao = -torcao
			_girar_b(cot, Quaternion.IDENTITY.slerp(torcao, 0.6))
			var gb2 := _glob(m).basis.orthonormalized()
			var f1b: Vector3 = gb2 * (q[0] as Vector3)
			var p1b: Vector3 = gb2 * (q[1] as Vector3)
			_girar_b(m, (_quadro(f2, p2) * _quadro(f1b, p1b).inverse()).orthonormalized().get_rotation_quaternion())
		# dedos pelo peso das poses
		if _dedos_b.has(l):
			var pesos: Dictionary = _pesos[lado_x]
			var soma := 0.0
			var dobra := 0.0
			for p in pesos:
				var w: float = pesos[p]
				soma += w
				dobra += w * float(DOBRA.get(p, 0.5))
			dobra = dobra / soma if soma > 0.001 else 0.5
			var d: Array = _dedos_b[l]
			# D-149: puxando/desbicando a mão fecha (o indicador fica um pouco
			# menos dobrado: a linha passa por cima dele); mandando, abre
			var jt: float = jeito.get(lado_x, 0.0)
			var js: float = _jeito_s.get(l, 0.0)
			js = lerpf(js, jt, 1.0 - exp(-14.0 * delta))
			_jeito_s[l] = js
			for i in (d[0] as Array).size():
				var ang := dobra * (0.4 if i == 0 else 1.0)
				if js > 0.0:
					var fechado: float = [0.55, 0.85, 1.4, 1.45, 1.45][mini(i, 4)]
					ang = lerpf(ang, fechado, js)
				elif js < 0.0:
					var aberto: float = [0.05, 0.12, 0.14, 0.16, 0.18][mini(i, 4)]
					ang = lerpf(ang, aberto, -js)
				for b in d[0][i]:
					_eb.set_bone_pose_rotation(b, _rep[b] * Quaternion(d[1], float(d[2]) * ang))
	_seguir_pulso()
	_seguir_mangas()
	_seguir_fitas()
	_desenhar_linha()


## D-149: o meio da palma (entre o pulso e a base do dedo do meio, um pouco
## para dentro da mão), no referencial da câmera.
func ponto_palma(lado := "d") -> Vector3:
	if _eb == null:
		return super.ponto_palma(lado)
	var l := "r" if lado == "d" else "l"
	var m := int(_ob["mao_" + l])
	var med := int(_ob["med_" + l])
	if m < 0 or med < 0 or not _quadro_mao.has(l):
		return ponto_mao(lado)
	var gm := _glob(m)
	var centro := gm.origin.lerp(_glob(med).origin, 0.55)
	var palma: Vector3 = gm.basis.orthonormalized() * (_quadro_mao[l][1] as Vector3)
	return to_local(_eb.global_transform * (centro - palma.normalized() * 0.02))   # (o vetor "palma" do quadro aponta para as costas: D-146)


## Onde a linha passa na mão (entre o polegar e o indicador), no referencial da câmera.
func ponto_mao(lado := "d") -> Vector3:
	if _eb == null:
		return super.ponto_mao(lado)
	var l := "r" if lado == "d" else "l"
	var a := int(_ob["pol_" + l])
	var b := int(_ob["ind1_" + l])
	if a < 0 or b < 0:
		return super.ponto_mao(lado)
	var pa := _eb.global_transform * _glob(a).origin
	var pb := _eb.global_transform * _glob(b).origin
	# D-149: mão fechada, a linha sai por cima do indicador
	return to_local(pa.lerp(pb, 0.5 + 0.5 * clampf(float(_jeito_s.get(l, 0.0)), 0.0, 1.0)))
