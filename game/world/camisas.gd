extends RefCounted
## D-224: camisas de time para o pipeiro e os bots — a seleção e os 20 clubes
## da Série A do Brasileirão 2026. Só as cores e o desenho de cada clube
## (listras, faixa), sem escudo, patrocínio ou marca de fornecedor (são marcas
## registradas). Com short preto liso e chinelo preto (shader roupa_time).

const SHADER := preload("res://game/world/shaders/roupa_time.gdshader")
const SHADER_AGASALHO := preload("res://game/world/shaders/roupa_agasalho.gdshader")   ## D-280

const LISA := 0
const LISTRAS_EM_PE := 1
const LISTRAS_DEITADAS := 2
const FAIXA_NO_PEITO := 3
const FAIXA_DIAGONAL := 4

const BRANCO := Color(0.95, 0.95, 0.93)
const PRETO := Color(0.05, 0.05, 0.06)
const VERMELHO := Color(0.8, 0.06, 0.08)
const VERDE := Color(0.0, 0.45, 0.22)
const AZUL := Color(0.06, 0.22, 0.62)

## nome: como aparece no jogo; c1/c2/c3: cores; n: número de cores das listras
const TIMES := [
	{"nome": "Brasil", "estilo": LISA, "c1": Color(1.0, 0.84, 0.05), "c2": Color(0.0, 0.55, 0.25), "c3": Color(0.0, 0.55, 0.25)},
	{"nome": "Athletico-PR", "estilo": LISTRAS_EM_PE, "c1": VERMELHO, "c2": PRETO, "c3": PRETO, "listras": 8.0},
	{"nome": "Atlético-MG", "estilo": LISTRAS_EM_PE, "c1": PRETO, "c2": BRANCO, "c3": BRANCO, "listras": 10.0},
	{"nome": "Bahia", "estilo": FAIXA_NO_PEITO, "c1": BRANCO, "c2": AZUL, "c3": VERMELHO},
	{"nome": "Botafogo", "estilo": LISTRAS_EM_PE, "c1": BRANCO, "c2": PRETO, "c3": PRETO, "listras": 8.0},
	{"nome": "Bragantino", "estilo": LISA, "c1": BRANCO, "c2": VERMELHO, "c3": VERMELHO},
	{"nome": "Chapecoense", "estilo": LISA, "c1": Color(0.0, 0.5, 0.25), "c2": BRANCO, "c3": BRANCO},
	{"nome": "Corinthians", "estilo": LISA, "c1": BRANCO, "c2": PRETO, "c3": PRETO},
	{"nome": "Coritiba", "estilo": FAIXA_NO_PEITO, "c1": BRANCO, "c2": VERDE, "c3": VERDE},
	{"nome": "Cruzeiro", "estilo": LISA, "c1": Color(0.05, 0.2, 0.66), "c2": BRANCO, "c3": BRANCO},
	{"nome": "Flamengo", "estilo": LISTRAS_DEITADAS, "c1": VERMELHO, "c2": PRETO, "c3": PRETO, "listras": 9.0},
	{"nome": "Fluminense", "estilo": LISTRAS_EM_PE, "c1": Color(0.5, 0.05, 0.13), "c2": Color(0.0, 0.42, 0.22), "c3": BRANCO, "n": 3, "listras": 9.0},
	{"nome": "Grêmio", "estilo": LISTRAS_EM_PE, "c1": Color(0.1, 0.48, 0.85), "c2": PRETO, "c3": BRANCO, "n": 3, "listras": 9.0},
	{"nome": "Internacional", "estilo": LISA, "c1": Color(0.82, 0.05, 0.07), "c2": BRANCO, "c3": BRANCO},
	{"nome": "Mirassol", "estilo": LISA, "c1": Color(1.0, 0.82, 0.1), "c2": Color(0.0, 0.5, 0.22), "c3": Color(0.0, 0.5, 0.22)},
	{"nome": "Palmeiras", "estilo": LISA, "c1": Color(0.0, 0.42, 0.2), "c2": BRANCO, "c3": BRANCO},
	{"nome": "Remo", "estilo": LISA, "c1": Color(0.05, 0.08, 0.3), "c2": BRANCO, "c3": BRANCO},
	{"nome": "Santos", "estilo": LISA, "c1": BRANCO, "c2": BRANCO, "c3": PRETO},
	{"nome": "São Paulo", "estilo": FAIXA_NO_PEITO, "c1": BRANCO, "c2": VERMELHO, "c3": PRETO},
	{"nome": "Vasco", "estilo": FAIXA_DIAGONAL, "c1": BRANCO, "c2": PRETO, "c3": PRETO},
	{"nome": "Vitória", "estilo": LISTRAS_DEITADAS, "c1": VERMELHO, "c2": PRETO, "c3": PRETO, "listras": 7.0},
]

## Personagens com o mapa de roupa que o shader conhece, e a cor da pele de
## cada um (medida no braço da textura).
const PELES := {
	"Male_Adult_01": Color(0.729, 0.518, 0.416), "Male_Adult_09": Color(0.812, 0.624, 0.494),
	"Male_Adult_11": Color(0.878, 0.624, 0.498), "Male_Adult_16": Color(0.816, 0.624, 0.494),
	"Male_Adult_20": Color(0.639, 0.431, 0.341),
	# D-280: as pipeiras (medido nas mãos: tools/_medir_peles.gd). Só para o
	# tom de pele e o agasalho: a camisa de time não serve no mapa delas.
	"Female_Adult_01": Color(0.859, 0.647, 0.569), "Female_Adult_02": Color(0.882, 0.647, 0.506),
	"Female_Adult_03": Color(0.839, 0.604, 0.518), "Female_Adult_04": Color(0.808, 0.604, 0.482),
	"Female_Adult_05": Color(0.808, 0.580, 0.549),
}


static func nome(i: int) -> String:
	return String(TIMES[posmod(i, TIMES.size())]["nome"])


## Material do corpo (a superfície com o mapa de roupa) vestindo o time i.
## pe_y/cabeca_y: alturas dos ossos do pé e da cabeça no espaço do esqueleto
## (o shader separa o pé da mão pela altura).
static func material(base: Material, i: int, modelo: String, pe_y := -79.36, cabeca_y := 69.19) -> ShaderMaterial:
	var t: Dictionary = TIMES[posmod(i, TIMES.size())]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	if base is StandardMaterial3D:
		var b := base as StandardMaterial3D
		m.set_shader_parameter("corpo", b.albedo_texture)
		if b.normal_enabled and b.normal_texture != null:
			m.set_shader_parameter("relevo", b.normal_texture)
			m.set_shader_parameter("tem_relevo", 1.0)
	m.set_shader_parameter("c1", t["c1"])
	m.set_shader_parameter("c2", t["c2"])
	m.set_shader_parameter("c3", t["c3"])
	m.set_shader_parameter("estilo", int(t["estilo"]))
	m.set_shader_parameter("n_cores", int(t.get("n", 2)))
	m.set_shader_parameter("listras", float(t.get("listras", 7.0)))
	m.set_shader_parameter("pele", PELES.get(modelo, Color(0.8, 0.6, 0.48)))
	m.set_shader_parameter("alvo", PELES.get(modelo, Color(0.8, 0.6, 0.48)))
	var u := absf(cabeca_y - pe_y) / 1.49   # unidades do esqueleto por metro
	m.set_shader_parameter("pe_ate", pe_y + 0.02 * u)
	m.set_shader_parameter("sola_ate", pe_y - 0.075 * u)
	m.set_shader_parameter("tira", Vector2(pe_y - 0.055 * u, pe_y - 0.04 * u))
	m.set_shader_parameter("tronco_de", pe_y + 0.6 * u)
	return m


## D-280: a parte do corpo de cada osso (pelo nome): 0 tronco, 1 braço,
## 2 mão, 3 quadril e perna, 4 pé, 5 cabeça, pescoço, cabelo e o resto.
static func parte_do_osso(nome: String) -> int:
	var n := nome.to_lower()
	if n.contains("finger") or n.ends_with("hand"):
		return 2
	if n.contains("upperarm") or n.contains("forearm"):
		return 1
	if n.contains("foot") or n.contains("toe"):
		return 4
	if n.contains("thigh") or n.contains("calf") or n.contains("pelvis") or n == "bip01" or n.ends_with("bip01"):
		return 3
	if n.contains("spine") or n.contains("clavicle"):
		return 0
	return 5


## D-280: o agasalho preto (casaco e calça de moletom, tênis) num corpo.
static func material_agasalho(base: Material, modelo: String, partes: PackedInt32Array, pe_y := -79.36, cabeca_y := 69.19) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_AGASALHO
	if base is StandardMaterial3D:
		m.set_shader_parameter("corpo", (base as StandardMaterial3D).albedo_texture)
	m.set_shader_parameter("pele", PELES.get(modelo, Color(0.8, 0.6, 0.48)))
	m.set_shader_parameter("alvo", PELES.get(modelo, Color(0.8, 0.6, 0.48)))
	var u := absf(cabeca_y - pe_y) / 1.49
	m.set_shader_parameter("u", u)
	m.set_shader_parameter("sola_ate", pe_y - 0.06 * u)
	var arr := PackedInt32Array()
	arr.resize(128)
	arr.fill(5)
	for i in mini(partes.size(), 128):
		arr[i] = partes[i]
	m.set_shader_parameter("partes", arr)
	return m
