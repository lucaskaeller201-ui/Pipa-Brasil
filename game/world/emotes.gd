class_name Emotes
extends RefCounted
## D-354: os emotes (pedido do Lucas, como a roda de emotes dos jogos de
## ação, mas com nomes, poses e efeitos nossos; alguns de pipa).
##
## Cada emote é uma sequência de poses-chave do corpo, no espaço do boneco
## (x para a direita dele, y para cima a partir do pé, z para trás: a frente
## é −z), tocada pelo `Pessoa` em cima do que ele já faz:
##   md, me  onde ficam as mãos direita e esquerda (o braço vai por IK)
##   pd, pe  para onde apontam os cotovelos (polo do IK: sempre para fora e
##           para trás, assim o braço nunca entra no corpo nem gira ao contrário)
##   col     debruçar para a frente (rad); tor: girar o tronco; lat: de lado
##   cab     Vector2(guinada, inclinação) da cabeça (rad), relativo ao corpo
##   ag      agachar (0..1, os pés ficam no chão); pulo: sobe o corpo (m)
##   giro    o corpo todo gira no lugar (rad); lado: o quadril vai de lado (m)
##   dd, de  fechar os dedos (0 aberta .. 1,15 punho)
## As poses são feitas para não passar mão por dentro do corpo: mão na
## frente do peito sempre a mais de 22 cm para a frente, cotovelos para fora.
## Entre as chaves a curva é suave (Catmull-Rom); entrar e sair do emote
## mistura com a pose normal em 0,25 s.

enum Raridade { COMUM, RARO, EPICO, LENDARIO }
const NOMES_RARIDADE := ["Comum", "Raro", "Épico", "Lendário"]
const CORES_RARIDADE := [Color(0.78, 0.8, 0.84), Color(0.3, 0.62, 1.0), Color(0.72, 0.38, 1.0), Color(1.0, 0.75, 0.2)]

const NEUTRO := {
	"md": Vector3(0.22, 0.87, -0.03), "pd": Vector3(0.55, 0.95, 0.3),
	"me": Vector3(-0.22, 0.87, -0.03), "pe": Vector3(-0.55, 0.95, 0.3),
	"col": 0.0, "tor": 0.0, "lat": 0.0, "cab": Vector2(0.0, 0.05),
	"ag": 0.0, "pulo": 0.0, "giro": 0.0, "lado": 0.0, "dd": 0.35, "de": 0.35,
}

## Mão no quadril (cotovelo bem para fora), usada em vários.
const QUADRIL_D := Vector3(0.27, 1.0, -0.03)
const QUADRIL_E := Vector3(-0.27, 1.0, -0.03)
const POLO_QUADRIL_D := Vector3(0.68, 1.12, 0.18)
const POLO_QUADRIL_E := Vector3(-0.68, 1.12, 0.18)

## id -> {nome, raridade, dur, loop, fx, desc, k: [[t, {canais}], ...]}
static var LISTA: Array = []
static var _por_id := {}


static func todos() -> Array:
	_montar()
	return LISTA


static func pegar(id: String) -> Dictionary:
	_montar()
	return _por_id.get(id, {})


static func _montar() -> void:
	if not LISTA.is_empty():
		return
	var L: Array = []
	# ---------------- comuns ----------------
	L.append({"id": "tchau", "nome": "Tchauzinho", "raridade": Raridade.COMUM, "dur": 1.2, "loop": true,
		"desc": "Acena para a galera da laje.", "k": [
		[0.0, {"md": Vector3(0.30, 1.76, -0.12), "pd": Vector3(0.85, 1.22, 0.15), "dd": 0.0, "cab": Vector2(0.15, 0.05), "lat": 0.05}],
		[0.3, {"md": Vector3(0.47, 1.66, -0.08), "lat": 0.03}],
		[0.6, {"md": Vector3(0.30, 1.76, -0.12), "lat": 0.05}],
		[0.9, {"md": Vector3(0.47, 1.66, -0.08), "lat": 0.03}]]})
	L.append({"id": "joinha", "nome": "Joinha", "raridade": Raridade.COMUM, "dur": 2.2, "loop": false,
		"desc": "Tudo certo por aqui.", "k": [
		[0.0, {"md": Vector3(0.2, 1.28, -0.42), "pd": Vector3(0.5, 1.0, 0.25), "dd": 1.1, "col": 0.03}],
		[0.45, {"md": Vector3(0.22, 1.33, -0.46), "cab": Vector2(0.05, -0.12)}],
		[0.8, {"cab": Vector2(0.05, 0.08)}],
		[2.2, {"md": Vector3(0.22, 1.33, -0.46)}]]})
	L.append({"id": "palmas", "nome": "Palmas", "raridade": Raridade.COMUM, "dur": 0.5, "loop": true,
		"desc": "Aplaude a aparada bonita.", "k": [
		[0.0, {"md": Vector3(0.05, 1.22, -0.36), "me": Vector3(-0.05, 1.22, -0.36), "pd": Vector3(0.5, 0.95, 0.05), "pe": Vector3(-0.5, 0.95, 0.05), "dd": 0.15, "de": 0.15, "col": 0.05, "ag": 0.04}],
		[0.25, {"md": Vector3(0.2, 1.28, -0.33), "me": Vector3(-0.2, 1.28, -0.33), "col": 0.02, "ag": 0.0}]]})
	L.append({"id": "e_nois", "nome": "É Nóis!", "raridade": Raridade.COMUM, "dur": 1.4, "loop": true,
		"desc": "Soco no ar e pulinho de comemoração.", "k": [
		[0.0, {"md": Vector3(0.26, 1.18, -0.24), "me": Vector3(-0.26, 1.05, -0.16), "dd": 1.1, "de": 1.1, "ag": 0.12}],
		[0.35, {"md": Vector3(0.24, 2.0, -0.1), "pd": Vector3(0.7, 1.4, 0.2), "pulo": 0.16, "ag": 0.0, "cab": Vector2(0.0, 0.3)}],
		[0.7, {"md": Vector3(0.26, 1.18, -0.24), "pd": Vector3(0.55, 0.95, 0.3), "pulo": 0.0, "ag": 0.12, "cab": Vector2(0.0, 0.05)}],
		[1.05, {"md": Vector3(0.24, 2.0, -0.1), "pd": Vector3(0.7, 1.4, 0.2), "pulo": 0.14, "ag": 0.0, "cab": Vector2(0.0, 0.3)}]]})
	L.append({"id": "risada", "nome": "Risada", "raridade": Raridade.COMUM, "dur": 0.9, "loop": true,
		"desc": "Morre de rir da pipa que foi pro mato.", "k": [
		[0.0, {"md": Vector3(0.1, 1.02, -0.25), "me": Vector3(-0.1, 1.02, -0.25), "pd": Vector3(0.5, 1.0, 0.15), "pe": Vector3(-0.5, 1.0, 0.15), "col": 0.2, "cab": Vector2(0.0, -0.15), "dd": 0.6, "de": 0.6}],
		[0.22, {"col": 0.06, "cab": Vector2(0.0, 0.22), "pulo": 0.02, "lat": 0.04, "tor": 0.06}],
		[0.45, {"col": 0.2, "cab": Vector2(0.0, -0.1), "pulo": 0.0, "lat": -0.03, "tor": -0.04}],
		[0.67, {"col": 0.06, "cab": Vector2(0.0, 0.22), "pulo": 0.02, "lat": 0.04, "tor": 0.06}]]})
	L.append({"id": "mandando_linha", "nome": "Mandando Linha", "raridade": Raridade.COMUM, "dur": 1.0, "loop": true,
		"desc": "Mão sobre mão, olhando a pipa lá em cima.", "k": [
		[0.0, {"md": Vector3(0.12, 1.3, -0.3), "me": Vector3(-0.12, 1.42, -0.44), "pd": Vector3(0.5, 1.0, 0.3), "pe": Vector3(-0.5, 1.0, 0.3), "dd": 1.0, "de": 1.0, "cab": Vector2(0.0, 0.6), "col": -0.03}],
		[0.5, {"md": Vector3(0.12, 1.42, -0.44), "me": Vector3(-0.12, 1.3, -0.3), "tor": -0.08}]]})
	# ---------------- raros ----------------
	L.append({"id": "coracao", "nome": "Coração", "raridade": Raridade.RARO, "dur": 3.0, "loop": false, "fx": "coracoes",
		"desc": "Coração com as mãos e coraçõezinhos subindo.", "k": [
		[0.0, {"md": Vector3(0.07, 1.38, -0.37), "me": Vector3(-0.07, 1.38, -0.37), "pd": Vector3(0.5, 1.15, 0.05), "pe": Vector3(-0.5, 1.15, 0.05), "dd": 0.5, "de": 0.5, "cab": Vector2(0.1, 0.05), "lat": 0.06}],
		[1.5, {"lat": -0.04, "cab": Vector2(-0.1, 0.05)}],
		[3.0, {"lat": 0.05, "cab": Vector2(0.1, 0.05)}]]})
	L.append({"id": "passinho", "nome": "Passinho da Laje", "raridade": Raridade.RARO, "dur": 0.8, "loop": true,
		"desc": "O passinho de um lado para o outro.", "k": [
		[0.0, {"lado": -0.07, "giro": 0.18, "tor": 0.15, "md": Vector3(0.3, 1.18, -0.26), "me": Vector3(-0.26, 1.0, -0.14), "pd": Vector3(0.6, 1.0, 0.3), "pe": Vector3(-0.6, 0.9, 0.3), "ag": 0.12, "dd": 0.9, "de": 0.9, "cab": Vector2(-0.12, 0.0)}],
		[0.2, {"pulo": 0.05, "ag": 0.0, "lado": 0.0}],
		[0.4, {"lado": 0.07, "giro": -0.18, "tor": -0.15, "md": Vector3(0.26, 1.0, -0.14), "me": Vector3(-0.3, 1.18, -0.26), "ag": 0.12, "pulo": 0.0, "cab": Vector2(0.12, 0.0)}],
		[0.6, {"pulo": 0.05, "ag": 0.0, "lado": 0.0}]]})
	L.append({"id": "apontar_ceu", "nome": "Olha Lá Em Cima", "raridade": Raridade.RARO, "dur": 3.0, "loop": false, "fx": "brilho_dedo",
		"desc": "Aponta a pipa no céu, mão na cintura.", "k": [
		[0.0, {"md": Vector3(0.28, 2.0, -0.3), "pd": Vector3(0.7, 1.5, 0.1), "dd": 0.85, "me": QUADRIL_E, "pe": POLO_QUADRIL_E, "de": 0.4, "cab": Vector2(0.1, 0.65), "col": -0.05}],
		[1.5, {"md": Vector3(0.31, 2.02, -0.34)}],
		[3.0, {"md": Vector3(0.28, 2.0, -0.3)}]]})
	# ---------------- épicos ----------------
	L.append({"id": "rabiola", "nome": "Rabiola no Ar", "raridade": Raridade.EPICO, "dur": 1.0, "loop": true, "fx": "rabiola",
		"desc": "Gira uma rabiola colorida em cima da cabeça.", "k": [
		[0.0, {"md": Vector3(0.27, 1.95, -0.1), "pd": Vector3(0.75, 1.4, 0.15), "dd": 1.1, "me": QUADRIL_E, "pe": POLO_QUADRIL_E, "cab": Vector2(0.0, 0.45)}],
		[0.25, {"md": Vector3(0.22, 1.95, -0.15)}],
		[0.5, {"md": Vector3(0.17, 1.95, -0.1)}],
		[0.75, {"md": Vector3(0.22, 1.95, -0.05)}]]})
	L.append({"id": "carretilha", "nome": "Carretilha Turbo", "raridade": Raridade.EPICO, "dur": 3.4, "loop": false, "fx": "carretilha",
		"desc": "Gira a carretilha até soltar faísca e levanta.", "k": [
		[0.0, {"md": Vector3(0.12, 1.15, -0.37), "me": Vector3(-0.12, 1.15, -0.37), "pd": Vector3(0.5, 0.95, 0.1), "pe": Vector3(-0.5, 0.95, 0.1), "dd": 1.0, "de": 1.0, "cab": Vector2(0.0, -0.25), "col": 0.08}],
		[1.6, {"col": 0.1}],
		[2.1, {"md": Vector3(0.13, 1.98, -0.12), "me": Vector3(-0.13, 1.98, -0.12), "pd": Vector3(0.7, 1.5, 0.2), "pe": Vector3(-0.7, 1.5, 0.2), "pulo": 0.15, "cab": Vector2(0.0, 0.5), "col": -0.05}],
		[2.6, {"pulo": 0.0}],
		[3.4, {}]]})
	L.append({"id": "chuva_pipas", "nome": "Chuva de Pipas", "raridade": Raridade.EPICO, "dur": 4.0, "loop": false, "fx": "pipinhas",
		"desc": "Abre os braços e chovem pipinhas de papel.", "k": [
		[0.0, {"md": Vector3(0.46, 1.92, -0.12), "me": Vector3(-0.46, 1.92, -0.12), "pd": Vector3(0.85, 1.4, 0.2), "pe": Vector3(-0.85, 1.4, 0.2), "dd": 0.0, "de": 0.0, "cab": Vector2(0.0, 0.6)}],
		[2.0, {"md": Vector3(0.5, 1.86, -0.1), "me": Vector3(-0.5, 1.86, -0.1), "cab": Vector2(0.2, 0.55)}],
		[4.0, {"cab": Vector2(-0.2, 0.55)}]]})
	# ---------------- lendários ----------------
	L.append({"id": "rei_da_laje", "nome": "Rei da Laje", "raridade": Raridade.LENDARIO, "dur": 4.2, "loop": false, "fx": "coroa",
		"desc": "A coroa desce do céu numa luz dourada.", "k": [
		[0.0, {"md": QUADRIL_D, "pd": POLO_QUADRIL_D, "me": QUADRIL_E, "pe": POLO_QUADRIL_E, "dd": 0.9, "de": 0.9, "ag": 0.18, "cab": Vector2(0.0, -0.1)}],
		[0.6, {"ag": 0.0, "pulo": 0.04, "col": -0.07, "cab": Vector2(0.0, 0.18)}],
		[0.9, {"pulo": 0.0}],
		[4.2, {"cab": Vector2(0.0, 0.15)}]]})
	L.append({"id": "pipa_voadora", "nome": "Pipa Voadora", "raridade": Raridade.LENDARIO, "dur": 4.6, "loop": false, "fx": "pipa_voadora",
		"desc": "Joga uma pipinha que dá a volta nele e volta para a mão.", "k": [
		[0.0, {"md": Vector3(0.28, 1.62, -0.33), "pd": Vector3(0.7, 1.2, 0.1), "dd": 0.9, "me": Vector3(-0.2, 1.3, -0.3), "de": 1.0, "cab": Vector2(0.0, 0.3)}],
		[0.45, {"md": Vector3(0.25, 2.02, -0.36), "pd": Vector3(0.75, 1.5, 0.15)}],
		[0.85, {"md": Vector3(0.2, 1.35, -0.36), "pd": Vector3(0.55, 1.0, 0.25), "me": Vector3(-0.17, 1.4, -0.36)}],
		[2.2, {"me": Vector3(-0.17, 1.47, -0.39)}],
		[3.6, {"me": Vector3(-0.17, 1.4, -0.36)}],
		[4.0, {"md": Vector3(0.28, 1.62, -0.33), "pd": Vector3(0.7, 1.2, 0.1)}],
		[4.6, {}]]})
	L.append({"id": "trovao", "nome": "Trovão do Céu", "raridade": Raridade.LENDARIO, "dur": 3.0, "loop": false, "fx": "trovao",
		"desc": "Junta energia e chama um raio no punho.", "k": [
		[0.0, {"ag": 0.3, "md": Vector3(0.25, 1.05, -0.26), "me": Vector3(-0.25, 1.05, -0.26), "pd": Vector3(0.62, 0.9, 0.2), "pe": Vector3(-0.62, 0.9, 0.2), "dd": 1.1, "de": 1.1, "cab": Vector2(0.0, -0.15), "col": 0.15}],
		[0.8, {"ag": 0.32}],
		[1.0, {"ag": 0.0, "pulo": 0.2, "md": Vector3(0.22, 2.05, -0.05), "pd": Vector3(0.75, 1.5, 0.2), "me": Vector3(-0.3, 1.0, -0.08), "pe": POLO_QUADRIL_E, "cab": Vector2(0.0, 0.5), "col": -0.08}],
		[1.4, {"pulo": 0.0}],
		[3.0, {}]]})
	L.append({"id": "danca_vento", "nome": "Dança do Vento", "raridade": Raridade.LENDARIO, "dur": 3.2, "loop": true, "fx": "vento",
		"desc": "Gira de braços abertos dentro de um redemoinho.", "k": [
		[0.0, {"md": Vector3(0.72, 1.45, -0.08), "me": Vector3(-0.72, 1.45, -0.08), "pd": Vector3(0.8, 1.6, 0.3), "pe": Vector3(-0.8, 1.6, 0.3), "dd": 0.0, "de": 0.0, "giro": 0.0, "cab": Vector2(0.0, 0.15)}],
		[0.8, {"giro": PI, "pulo": 0.05, "md": Vector3(0.7, 1.6, -0.1), "me": Vector3(-0.7, 1.32, -0.1)}],
		[1.6, {"giro": TAU, "pulo": 0.0, "md": Vector3(0.72, 1.45, -0.08), "me": Vector3(-0.72, 1.45, -0.08)}],
		[2.4, {"giro": PI, "pulo": 0.05, "md": Vector3(0.7, 1.32, -0.1), "me": Vector3(-0.7, 1.6, -0.1)}]]})
	# completa as chaves (cada chave herda o que não disse da anterior)
	for e in L:
		var antes: Dictionary = NEUTRO.duplicate()
		var ks: Array = []
		for k in e["k"]:
			var c: Dictionary = antes.duplicate()
			for nome in k[1]:
				c[nome] = k[1][nome]
			ks.append([float(k[0]), c])
			antes = c
		if bool(e["loop"]):
			ks.append([float(e["dur"]), (ks[0][1] as Dictionary).duplicate()])
		e["k"] = ks
		_por_id[e["id"]] = e
	LISTA = L


## A pose do emote no tempo t (s).
static func amostrar(id: String, t: float) -> Dictionary:
	var e := pegar(id)
	if e.is_empty():
		return NEUTRO
	var ks: Array = e["k"]
	var dur := float(e["dur"])
	var loop := bool(e["loop"])
	if loop:
		t = fposmod(t, dur)
	else:
		t = clampf(t, 0.0, float(ks[-1][0]))
	var n := ks.size()
	if n == 1:
		return ks[0][1]
	var i := 0
	while i < n - 2 and t >= float(ks[i + 1][0]):
		i += 1
	var t0 := float(ks[i][0])
	var t1 := float(ks[i + 1][0])
	var u := clampf((t - t0) / maxf(t1 - t0, 1e-4), 0.0, 1.0)
	var a: Dictionary = ks[i][1]
	var b: Dictionary = ks[i + 1][1]
	# vizinhos para a curva suave (no laço, dão a volta)
	var ia := i - 1
	var ib := i + 2
	if loop:
		ia = posmod(ia, n - 1)
		ib = ib if ib < n else 1
	else:
		ia = maxi(ia, 0)
		ib = mini(ib, n - 1)
	var p0: Dictionary = ks[ia][1]
	var p3: Dictionary = ks[ib][1]
	var out := {}
	for c in NEUTRO:
		out[c] = _catmull(p0[c], a[c], b[c], p3[c], u)
	# o giro do laço volta a zero sem dar a volta inteira para trás
	return out


static func _catmull(p0: Variant, p1: Variant, p2: Variant, p3: Variant, u: float) -> Variant:
	# Catmull-Rom com tensão menor (não passa do ponto: sem tranco de "mola")
	var u2 := u * u
	var u3 := u2 * u
	var m1: Variant = (p2 - p0) * 0.35
	var m2: Variant = (p3 - p1) * 0.35
	return p1 * (2.0 * u3 - 3.0 * u2 + 1.0) + m1 * (u3 - 2.0 * u2 + u) + p2 * (-2.0 * u3 + 3.0 * u2) + m2 * (u3 - u2)
