extends RefCounted
## Modelos e desenhos das pipas (D-043, D-045, D-064).
##
## Formatos com as medidas de pipeiros (em cm): vareta central, vareta de cima
## (superior), vareta de baixo (inferior), bico (da ponta até a vareta de
## cima), caixa (entre as varetas) e rabeta (da vareta de baixo até o fim).
## Fontes: tabelas da Voar Pipas e da Escola de Pipeiros (escoladepipeiros.
## blogspot.com, "Pipas e medidas"), enviadas pelo Lucas.
## Estampas inspiradas nos moldes; cores: [fundo, cor 2, cor 3, topo].

const PRETO := Color(0.07, 0.07, 0.08)
const BRANCO := Color(0.97, 0.97, 0.97)
const VERMELHO := Color(0.9, 0.1, 0.12)
const AMARELO := Color(1.0, 0.86, 0.1)
const AZUL := Color(0.45, 0.75, 1.0)
const VERDE := Color(0.55, 0.95, 0.2)
const ROXO := Color(0.55, 0.1, 0.85)
const ROSA := Color(1.0, 0.1, 0.55)
const LILAS := Color(1.0, 0.6, 1.0)

## Catálogo (D-064): desenhos originais nossos, inspirados nos TIPOS de pipa;
## velocidade (km/h), força (g) e rabiola (m) mudam o voo (FreeMode.kite_for).
const ESTILOS := [
	# D-165: flechinha (= peixinho em outros estados): raia quadrada de 34 × 34
	# cm voando de canto: as duas varetas do mesmo tamanho (a diagonal, 48 cm),
	# cruzadas bem no meio. Voa com ou sem rabiola.
	{"nome": "Flechinha", "m": [48, 48, 48, 24, 0, 24], "padrao": "estrela",
		"cores": [VERDE, PRETO, AMARELO, BRANCO], "fitas": [VERDE, PRETO], "velocidade": 60, "forca": 52, "rabiola": 15},
	{"nome": "Pipa", "estampa": "res://assets/pipas/aguia_real.png", "m": [70, 52, 42, 23, 23, 24], "padrao": "listras_v",
		"cores": [PRETO, BRANCO, AZUL, BRANCO], "fitas": [PRETO, BRANCO], "velocidade": 49, "forca": 138, "rabiola": 15},
	{"nome": "Baratinha", "estampa": "res://assets/pipas/lobo_uivando.png", "m": [50, 44, 40, 16, 16, 18], "padrao": "x_largo",
		"cores": [PRETO, Color(0.3, 0.3, 0.32), PRETO, BRANCO], "fitas": [PRETO, Color(0.3, 0.3, 0.32)], "velocidade": 55, "forca": 81, "rabiola": 0},
	{"nome": "Batatinha", "estampa": "res://assets/pipas/caveira_rei.png", "m": [55, 46, 44, 15, 22, 18], "padrao": "coracao",
		"cores": [BRANCO, VERMELHO, PRETO, BRANCO], "fitas": [BRANCO, VERMELHO], "velocidade": 57, "forca": 94, "rabiola": 15},
	{"nome": "Volantines", "m": [60, 58, 58, 30, 0, 30], "padrao": "estrela",
		"cores": [PRETO, AMARELO, PRETO, PRETO], "fitas": [PRETO, AMARELO], "velocidade": 53, "forca": 127, "rabiola": 0},
	{"nome": "Murcha", "estampa": "res://assets/pipas/coqueiro_ao_entardecer.png", "m": [60, 46, 30, 18, 24, 18], "padrao": "raios",
		"cores": [BRANCO, ROSA, AZUL, BRANCO], "fitas": [BRANCO, ROSA], "velocidade": 52, "forca": 120, "rabiola": 15},
	{"nome": "Patang", "m": [55, 62, 62, 24, 0, 31], "padrao": "x",
		"cores": [Color(0.6, 0.88, 0.95), VERMELHO, BRANCO, Color(0.6, 0.88, 0.95)], "fitas": [Color(0.6, 0.88, 0.95), VERMELHO], "velocidade": 42, "forca": 130, "rabiola": 0},
	{"nome": "Jangada", "m": [60, 56, 56, 30, 0, 30], "padrao": "raios",
		"cores": [Color(1.0, 0.7, 0.85), VERDE, ROSA, Color(1.0, 0.7, 0.85)], "fitas": [Color(1.0, 0.7, 0.85), VERDE], "velocidade": 41, "forca": 143, "rabiola": 0},
	{"nome": "Tukkal", "estampa": "res://assets/pipas/tigre_da_mata.png", "m": [60, 64, 40, 22, 18, 20], "padrao": "listras_v",
		"cores": [Color(0.08, 0.15, 0.55), BRANCO, PRETO, Color(0.08, 0.15, 0.55)], "fitas": [Color(0.08, 0.15, 0.55), BRANCO], "velocidade": 57, "forca": 153, "rabiola": 0},
	{"nome": "GT 70", "estampa": "res://assets/pipas/coroa_neon.png", "m": [70, 53, 35, 28.3, 21.8, 19.9], "padrao": "gt",
		"cores": [VERMELHO, AMARELO, PRETO, BRANCO], "fitas": [VERMELHO, AMARELO], "velocidade": 68, "forca": 42, "rabiola": 15},
	{"nome": "Cacadeira", "estampa": "res://assets/pipas/naja_neon.png", "m": [60, 48, 46, 17, 24, 19], "padrao": "diagonal",
		"cores": [VERMELHO, AMARELO, VERMELHO, BRANCO], "fitas": [VERMELHO, AMARELO], "velocidade": 52, "forca": 88, "rabiola": 15},
	{"nome": "Curvo", "estampa": "res://assets/pipas/borboleta_azul.png", "m": [60, 50, 42, 20, 20, 20], "padrao": "cruz",
		"cores": [PRETO, Color(1.0, 0.5, 0.08), PRETO, BRANCO], "fitas": [PRETO, Color(1.0, 0.5, 0.08)], "velocidade": 47, "forca": 81, "rabiola": 15},
	{"nome": "El Tiro", "estampa": "res://assets/pipas/pipa_brasil.png", "m": [55, 48, 8, 12, 20, 23], "padrao": "borda",
		"cores": [PRETO, AMARELO, PRETO, BRANCO], "fitas": [PRETO, AMARELO], "velocidade": 61, "forca": 39, "rabiola": 15},
	{"nome": "Raia", "m": [65, 50, 50, 25, 0, 40], "padrao": "estrela",
		"cores": [AMARELO, Color(0.08, 0.15, 0.55), AMARELO, AMARELO], "fitas": [AMARELO, Color(0.08, 0.15, 0.55)], "velocidade": 41, "forca": 35, "rabiola": 0},
	{"nome": "Bate Palma", "m": [60, 58, 58, 28, 0, 32], "padrao": "borda",
		"cores": [Color(1.0, 0.7, 0.85), ROSA, Color(1.0, 0.7, 0.85), Color(1.0, 0.7, 0.85)], "fitas": [Color(1.0, 0.7, 0.85), ROSA], "velocidade": 47, "forca": 32, "rabiola": 0},
	{"nome": "Naja", "estampa": "res://assets/pipas/estrela_prisma.png", "m": [60, 54, 46, 15, 25, 20], "padrao": "v",
		"cores": [PRETO, Color(1.0, 0.5, 0.08), AMARELO, BRANCO], "fitas": [PRETO, Color(1.0, 0.5, 0.08)], "velocidade": 53, "forca": 136, "rabiola": 15},
	{"nome": "Britt 90", "estampa": "res://assets/pipas/praia_dourada.png", "m": [90, 69, 66, 22, 32, 36], "padrao": "v",
		"cores": [PRETO, ROXO, VERDE, AZUL], "fitas": [PRETO, ROXO], "velocidade": 49, "forca": 136, "rabiola": 15},
	# D-162: raquete de verdade: redonda (aro de fibra) e o cabo (a vareta
	# central passa do papel e vira o cabo)
	{"nome": "Raquete", "m": [80, 50, 0, 25, 0, 55], "forma": "raquete", "padrao": "volantim",
		"cores": [BRANCO, VERDE, ROSA, BRANCO], "fitas": [BRANCO, VERDE], "velocidade": 41, "forca": 81, "rabiola": 10},
	{"nome": "Baruel", "estampa": "res://assets/pipas/lobo_eletrico.png", "m": [60, 56, 56, 12, 30, 18], "padrao": "borda",
		"cores": [AMARELO, Color(0.85, 0.7, 0.05), AMARELO, BRANCO], "fitas": [AMARELO, PRETO], "velocidade": 50, "forca": 133, "rabiola": 15},
	{"nome": "Latão 70", "estampa": "res://assets/pipas/carpa_das_ondas.png", "m": [70, 58, 58, 15.8, 39.7, 14.5], "padrao": "grade_larga",
		"cores": [PRETO, BRANCO, PRETO, BRANCO], "fitas": [PRETO, BRANCO], "velocidade": 50, "forca": 153, "rabiola": 10},
	{"nome": "Carrapeta 90", "estampa": "res://assets/pipas/pantera_neon.png", "m": [90, 66, 57, 34.8, 21.1, 34.1], "padrao": "v",
		"cores": [PRETO, BRANCO, VERDE, AZUL], "fitas": [PRETO, BRANCO], "velocidade": 57, "forca": 123, "rabiola": 15},
	{"nome": "Come Rato 50", "estampa": "res://assets/pipas/bola_do_brasil.png", "m": [50, 39, 36, 15.5, 16, 18.5], "padrao": "olho",
		"cores": [PRETO, AMARELO, VERMELHO, BRANCO], "fitas": [PRETO, AMARELO], "velocidade": 71, "forca": 48, "rabiola": 15},
	{"nome": "Pizza 55", "estampa": "res://assets/pipas/coroa_de_raios.png", "m": [55, 42, 31, 16, 17, 22], "padrao": "triangulos",
		"cores": [Color(1.0, 0.5, 0.08), BRANCO, AZUL, BRANCO], "fitas": [Color(1.0, 0.5, 0.08), BRANCO], "velocidade": 68, "forca": 48, "rabiola": 10},
	{"nome": "Lápis 62", "estampa": "res://assets/pipas/caveira_grafite.png", "m": [62, 46, 44, 15, 21, 26], "padrao": "listras_v",
		"cores": [Color(0.9, 0.05, 0.85), PRETO, BRANCO, BRANCO], "fitas": [Color(0.9, 0.05, 0.85), PRETO], "velocidade": 60, "forca": 104, "rabiola": 15},
	{"nome": "Charuto 70", "estampa": "res://assets/pipas/fenix_dourada.png", "m": [70, 49, 43, 20, 26, 24], "padrao": "metades",
		"cores": [Color(0.5, 0.05, 0.15), AMARELO, PRETO, BRANCO], "fitas": [Color(0.5, 0.05, 0.15), AMARELO], "velocidade": 55, "forca": 107, "rabiola": 15},
	{"nome": "Bicão Carioca", "estampa": "res://assets/pipas/saturno.png", "m": [70, 48, 45, 26.5, 19.5, 24], "padrao": "cruz",
		"cores": [Color(0.05, 0.5, 0.2), AMARELO, AZUL, AMARELO], "fitas": [Color(0.05, 0.5, 0.2), AMARELO], "velocidade": 50, "forca": 120, "rabiola": 15},
	{"nome": "Francesinha 45", "estampa": "res://assets/pipas/dragao_vermelho.png", "m": [45, 34, 29, 14.3, 14.5, 16.2], "padrao": "v_listras",
		"cores": [BRANCO, PRETO, VERMELHO, BRANCO], "fitas": [BRANCO, PRETO], "velocidade": 58, "forca": 55, "rabiola": 15},
	{"nome": "Vanda 70", "estampa": "res://assets/pipas/sorriso_grafite.png", "m": [70, 50, 46, 24.8, 20.4, 24.8], "padrao": "grade",
		"cores": [Color(0.2, 0.85, 1.0), PRETO, PRETO, BRANCO], "fitas": [Color(0.2, 0.85, 1.0), PRETO], "velocidade": 46, "forca": 110, "rabiola": 15},
	{"nome": "Gigante 70", "estampa": "res://assets/pipas/hibisco.png", "m": [70, 60, 56, 15, 25, 30], "padrao": "triangulos",
		"cores": [PRETO, Color(0.8, 0.1, 0.5), AZUL, BRANCO], "fitas": [PRETO, Color(0.8, 0.1, 0.5)], "velocidade": 46, "forca": 136, "rabiola": 15},
	{"nome": "Palito 70", "estampa": "res://assets/pipas/espiral_hipnose.png", "m": [70, 44, 44, 16, 29, 25], "padrao": "colunas",
		"cores": [PRETO, ROSA, PRETO, BRANCO], "fitas": [PRETO, ROSA], "velocidade": 58, "forca": 58, "rabiola": 15},
	{"nome": "Bicuda 55", "estampa": "res://assets/pipas/alienigena.png", "m": [55, 38, 36, 20, 16, 19], "padrao": "blocos",
		"cores": [BRANCO, Color(0.05, 0.5, 0.2), VERDE, BRANCO], "fitas": [BRANCO, Color(0.05, 0.5, 0.2)], "velocidade": 53, "forca": 70, "rabiola": 15},
	{"nome": "Veloster", "m": [55, 56, 56, 22, 0, 33], "padrao": "olhos",
		"cores": [Color(0.3, 1.0, 0.5), AMARELO, PRETO, Color(0.3, 1.0, 0.5)], "fitas": [Color(0.3, 1.0, 0.5), AMARELO], "velocidade": 63, "forca": 97, "rabiola": 0},
	{"nome": "Raião", "m": [70, 66, 66, 35, 0, 35], "padrao": "x",
		"cores": [Color(0.08, 0.15, 0.55), BRANCO, VERMELHO, Color(0.08, 0.15, 0.55)], "fitas": [Color(0.08, 0.15, 0.55), BRANCO], "velocidade": 47, "forca": 133, "rabiola": 15},
	{"nome": "Yonghwe", "m": [60, 58, 58, 25, 0, 35], "padrao": "v",
		"cores": [BRANCO, VERMELHO, PRETO, BRANCO], "fitas": [BRANCO, VERMELHO], "velocidade": 61, "forca": 55, "rabiola": 0},
	{"nome": "Helicóptero", "m": [60, 58, 58, 30, 0, 30], "padrao": "x_largo",
		"cores": [VERMELHO, Color(0.08, 0.15, 0.55), BRANCO, VERMELHO], "fitas": [VERMELHO, Color(0.08, 0.15, 0.55)], "velocidade": 66, "forca": 104, "rabiola": 0},
	{"nome": "Layang", "m": [60, 60, 60, 30, 0, 30], "padrao": "raios",
		"cores": [Color(0.6, 0.88, 0.95), Color(0.08, 0.15, 0.55), Color(1.0, 0.5, 0.08), Color(0.6, 0.88, 0.95)], "fitas": [Color(0.6, 0.88, 0.95), Color(0.08, 0.15, 0.55)], "velocidade": 61, "forca": 39, "rabiola": 0},
	{"nome": "Flechão", "m": [70, 60, 60, 32, 0, 38], "padrao": "quadrantes",
		"cores": [VERMELHO, AZUL, AMARELO, VERDE], "fitas": [VERMELHO, AZUL], "velocidade": 58, "forca": 136, "rabiola": 15},
	{"nome": "Xadrez", "m": [60, 58, 58, 28, 0, 32], "padrao": "xadrez",
		"cores": [BRANCO, PRETO, BRANCO, BRANCO], "fitas": [BRANCO, PRETO], "velocidade": 55, "forca": 97, "rabiola": 0},
	{"nome": "Asa Delta", "estampa": "res://assets/pipas/coroa_respingo.png", "m": [50, 70, 10, 10, 25, 15], "padrao": "listras_v",
		"cores": [AZUL, AMARELO, VERMELHO, AZUL], "fitas": [AZUL, AMARELO], "velocidade": 44, "forca": 60, "rabiola": 0},
	{"nome": "Raia Folhão", "m": [60, 58, 58, 28, 0, 32], "padrao": "olho",
		"cores": [Color(0.9, 0.05, 0.85), PRETO, Color(0.9, 0.05, 0.85), Color(0.9, 0.05, 0.85)], "fitas": [Color(0.9, 0.05, 0.85), PRETO], "velocidade": 60, "forca": 120, "rabiola": 0},
	# D-134: mais pipas brasileiras (desenhos nossos, inspirados nos tipos)
	{"nome": "Capucheta", "m": [38, 38, 38, 19, 0, 19], "padrao": "metades",
		"cores": [AMARELO, AZUL, AMARELO, BRANCO], "fitas": [AMARELO, AZUL], "velocidade": 60, "forca": 52, "rabiola": 15},
	{"nome": "Arraia Pintada", "m": [64, 54, 54, 27, 0, 37], "padrao": "listras_v",
		"cores": [Color(1.0, 0.5, 0.1), BRANCO, PRETO, Color(1.0, 0.5, 0.1)], "fitas": [Color(1.0, 0.5, 0.1), BRANCO], "velocidade": 55, "forca": 81, "rabiola": 15},
	# D-150: rabiolas gigantes (10, 20 e 25 m) — a rabiola inteira vai para a física
	{"nome": "Rabiolão Lobo", "estampa": "res://assets/pipas/lobo_azul.png", "m": [70, 60, 60, 26, 18, 26], "padrao": "borda", "gigante": true,
		"cores": [VERDE, AMARELO, AZUL, VERDE], "fitas": [VERDE, AMARELO], "velocidade": 50, "forca": 130, "rabiola": 15},
	{"nome": "Rabiolão Raios", "m": [86, 82, 82, 43, 0, 43], "padrao": "raios", "gigante": true,
		"cores": [VERMELHO, BRANCO, AZUL, VERMELHO], "fitas": [VERMELHO, BRANCO], "velocidade": 46, "forca": 145, "rabiola": 20},
	{"nome": "Rabiolão Pôr do Sol", "estampa": "res://assets/pipas/por_do_sol_tropical.png", "m": [94, 86, 84, 37, 20, 37], "padrao": "estrela", "gigante": true,
		"cores": [ROXO, AMARELO, PRETO, ROXO], "fitas": [ROXO, AMARELO, BRANCO], "velocidade": 44, "forca": 156, "rabiola": 25},
	# D-162: as pipas da tabela da Escola de Pipeiros (medidas em cm, enviadas
	# pelo Lucas), pipas de 1 m ou mais (com rabiola grande), laminadas,
	# transparentes e estampas novas (seta, T, asterisco, volantim e desenhos
	# próprios do jogo: carinha, caveira, robô, gatinho, onça, chamas, raio...)
	{"nome": "Charuto Paulista 62", "estampa": "res://assets/pipas/leao_arco_iris.png", "m": [62, 48, 43, 13, 32, 17], "padrao": "faixas_h",
		"cores": [PRETO, AMARELO, VERMELHO, PRETO], "fitas": [PRETO, AMARELO], "velocidade": 54, "forca": 104, "rabiola": 15},
	{"nome": "Mucha 1 m", "estampa": "res://assets/pipas/pantera_coroada.png", "m": [100, 73, 68, 22, 35, 43], "padrao": "raios", "gigante": true,
		"cores": [BRANCO, ROSA, AZUL, BRANCO], "fitas": [BRANCO, ROSA], "velocidade": 44, "forca": 150, "rabiola": 15},
	{"nome": "Lápis Mucha 57", "estampa": "res://assets/pipas/cristo_e_bandeira.png", "m": [57, 42, 40, 16, 16, 25], "padrao": "seta",
		"cores": [PRETO, VERMELHO, AMARELO, BRANCO], "fitas": [PRETO, VERMELHO], "velocidade": 62, "forca": 70, "rabiola": 10},
	{"nome": "Latão de Biqueira 60", "estampa": "res://assets/pipas/galaxia_espiral.png", "m": [60, 45, 40, 14.5, 31, 14.5], "padrao": "quadrantes",
		"cores": [Color(0.3, 0.3, 0.32), VERDE, PRETO, BRANCO], "fitas": [Color(0.3, 0.3, 0.32), VERDE], "velocidade": 52, "forca": 118, "rabiola": 15},
	{"nome": "Biquinho 60", "estampa": "res://assets/pipas/carpa_vermelha.png", "m": [60, 48, 44, 12, 31.5, 16.5], "padrao": "carinha",
		"cores": [AZUL, AMARELO, PRETO, BRANCO], "fitas": [AZUL, AMARELO], "velocidade": 55, "forca": 96, "rabiola": 15},
	{"nome": "Charutão Paulista 80", "estampa": "res://assets/pipas/caveira_em_brasa.png", "m": [80, 63, 57, 13, 45, 22], "padrao": "cruz",
		"cores": [Color(0.3, 0.3, 0.32), Color(0.85, 0.7, 0.15), PRETO, BRANCO], "fitas": [Color(0.3, 0.3, 0.32), Color(0.85, 0.7, 0.15)], "velocidade": 48, "forca": 150, "rabiola": 15},
	{"nome": "Britt 70", "estampa": "res://assets/pipas/bola_respingo.png", "m": [70, 54, 50, 17, 24, 29], "padrao": "v",
		"cores": [Color(0.05, 0.5, 0.2), AMARELO, PRETO, BRANCO], "fitas": [Color(0.05, 0.5, 0.2), AMARELO], "velocidade": 53, "forca": 120, "rabiola": 15},
	{"nome": "Latão 57", "estampa": "res://assets/pipas/coroa_x.png", "m": [57, 45, 42, 12, 37, 8], "padrao": "grade_larga",
		"cores": [ROXO, ROSA, Color(0.85, 0.7, 0.15), BRANCO], "fitas": [ROXO, ROSA], "velocidade": 54, "forca": 110, "rabiola": 15},
	{"nome": "Latão 70", "estampa": "res://assets/pipas/dragao_da_lua.png", "m": [70, 53, 50, 15, 39, 16], "padrao": "xadrez",
		"cores": [PRETO, Color(0.3, 0.3, 0.32), PRETO, BRANCO], "fitas": [PRETO, Color(0.3, 0.3, 0.32)], "velocidade": 50, "forca": 140, "rabiola": 15},
	{"nome": "Paulistinha 62", "estampa": "res://assets/pipas/borboleta_de_fogo.png", "m": [62, 51, 46, 12, 27.5, 22.5], "padrao": "t",
		"cores": [PRETO, VERMELHO, BRANCO, BRANCO], "fitas": [PRETO, VERMELHO], "velocidade": 55, "forca": 108, "rabiola": 15},
	{"nome": "Quadrado 80", "estampa": "res://assets/pipas/planetas.png", "m": [80, 62, 59, 14, 45, 21], "padrao": "asterisco",
		"cores": [PRETO, AMARELO, VERMELHO, BRANCO], "fitas": [PRETO, AMARELO], "velocidade": 47, "forca": 155, "rabiola": 15},
	{"nome": "Pião 72", "estampa": "res://assets/pipas/encapuzado_neon.png", "m": [72, 55, 50, 20, 22, 30], "padrao": "t",
		"cores": [Color(0.08, 0.15, 0.55), BRANCO, VERMELHO, BRANCO], "fitas": [Color(0.08, 0.15, 0.55), BRANCO], "velocidade": 56, "forca": 125, "rabiola": 15},
	{"nome": "Carrapetinha 45", "estampa": "res://assets/pipas/hibisco_de_fogo.png", "m": [45, 39, 30, 13.5, 13.5, 18], "padrao": "metades",
		"cores": [Color(1.0, 0.5, 0.08), PRETO, Color(1.0, 0.5, 0.08), BRANCO], "fitas": [Color(1.0, 0.5, 0.08), PRETO], "velocidade": 66, "forca": 45, "rabiola": 10},
	{"nome": "Biquinho Carioca 60", "estampa": "res://assets/pipas/bandeira_do_brasil.png", "m": [60, 48, 46, 14, 21, 25], "padrao": "caveira",
		"cores": [PRETO, BRANCO, VERMELHO, BRANCO], "fitas": [PRETO, BRANCO], "velocidade": 58, "forca": 90, "rabiola": 15},
	{"nome": "Carrapeta Rio 60", "m": [60, 46, 31, 22, 21.5, 16.5], "padrao": "chamas",
		"cores": [PRETO, VERMELHO, AMARELO, BRANCO], "fitas": [PRETO, VERMELHO], "velocidade": 60, "forca": 85, "rabiola": 15},
	{"nome": "Charuto Envergado 65", "m": [65, 50, 40, 18, 27, 20], "padrao": "raio",
		"cores": [Color(0.08, 0.15, 0.55), AMARELO, Color(0.85, 0.7, 0.15), BRANCO], "fitas": [Color(0.08, 0.15, 0.55), AMARELO], "velocidade": 57, "forca": 98, "rabiola": 10},
	{"nome": "Carrapeta 70", "m": [70, 55, 41, 23, 20, 27], "padrao": "losangos",
		"cores": [BRANCO, AZUL, Color(0.08, 0.15, 0.55), BRANCO], "fitas": [BRANCO, AZUL], "velocidade": 56, "forca": 110, "rabiola": 15},
	{"nome": "Charuto Curvo 70", "m": [70, 55, 46, 20, 29, 21], "padrao": "onca",
		"cores": [Color(0.85, 0.7, 0.15), PRETO, Color(1.0, 0.5, 0.08), BRANCO], "fitas": [Color(0.85, 0.7, 0.15), PRETO], "velocidade": 55, "forca": 112, "rabiola": 15},
	{"nome": "Batata 65", "m": [65, 53, 50, 14, 35, 16], "padrao": "estrela",
		"cores": [AZUL, BRANCO, PRETO, BRANCO], "fitas": [AZUL, BRANCO], "velocidade": 52, "forca": 118, "rabiola": 15},
	{"nome": "Britt 80", "m": [80, 60, 59, 20, 29, 31], "padrao": "listras_v",
		"cores": [PRETO, BRANCO, VERDE, BRANCO], "fitas": [PRETO, BRANCO], "velocidade": 48, "forca": 148, "rabiola": 15},
	{"nome": "Carrapeta Quadradinha 62", "m": [62, 47, 39, 21.5, 17, 23.5], "padrao": "tabuleiro",
		"cores": [ROSA, BRANCO, PRETO, BRANCO], "fitas": [ROSA, BRANCO], "velocidade": 58, "forca": 92, "rabiola": 15},
	{"nome": "Invernada 63", "m": [63, 60, 60, 8, 28, 27], "padrao": "faixas_h",
		"cores": [Color(1.0, 0.5, 0.08), PRETO, Color(1.0, 0.5, 0.08), BRANCO], "fitas": [Color(1.0, 0.5, 0.08), PRETO], "velocidade": 50, "forca": 135, "rabiola": 15},
	{"nome": "Latão 72", "m": [72, 54, 50, 15.5, 40, 16.5], "padrao": "robo",
		"cores": [AMARELO, PRETO, Color(0.3, 0.3, 0.32), BRANCO], "fitas": [AMARELO, PRETO], "velocidade": 50, "forca": 142, "rabiola": 15},
	{"nome": "Viuvinha 53", "m": [53, 40, 34, 17, 21, 15], "padrao": "caveira",
		"cores": [PRETO, BRANCO, ROSA, BRANCO], "fitas": [PRETO, BRANCO], "velocidade": 63, "forca": 62, "rabiola": 10},
	{"nome": "Carrapeta 60", "m": [60, 45, 34, 20, 21, 19], "padrao": "sol",
		"cores": [Color(0.08, 0.15, 0.55), AMARELO, Color(1.0, 0.5, 0.08), BRANCO], "fitas": [Color(0.08, 0.15, 0.55), AMARELO], "velocidade": 59, "forca": 86, "rabiola": 15},
	{"nome": "Terremoto 50", "m": [50, 36, 34, 15, 14, 21], "padrao": "raio",
		"cores": [PRETO, AMARELO, PRETO, BRANCO], "fitas": [PRETO, AMARELO], "velocidade": 64, "forca": 52, "rabiola": 15},
	{"nome": "Batatão 76", "m": [76, 62, 60, 25, 18, 33], "padrao": "volantim",
		"cores": [Color(0.6, 0.88, 0.95), Color(0.08, 0.15, 0.55), AMARELO, BRANCO], "fitas": [Color(0.6, 0.88, 0.95), Color(0.08, 0.15, 0.55)], "velocidade": 50, "forca": 145, "rabiola": 15},
	{"nome": "Britt 60", "m": [60, 47, 45, 15, 21, 24], "padrao": "x",
		"cores": [VERMELHO, AMARELO, BRANCO, BRANCO], "fitas": [VERMELHO, AMARELO], "velocidade": 56, "forca": 100, "rabiola": 15},
	{"nome": "Latão 55", "m": [55, 44, 42, 10, 34, 11], "padrao": "gatinho",
		"cores": [ROSA, BRANCO, PRETO, BRANCO], "fitas": [ROSA, BRANCO], "velocidade": 55, "forca": 100, "rabiola": 15},
	{"nome": "Batata 66", "m": [66, 54, 52, 21, 15, 30], "padrao": "triangulos",
		"cores": [Color(1.0, 0.5, 0.08), PRETO, AZUL, BRANCO], "fitas": [Color(1.0, 0.5, 0.08), PRETO], "velocidade": 53, "forca": 120, "rabiola": 15},
	{"nome": "Viúva Negra 70", "m": [70, 54, 40, 18, 28, 24], "padrao": "coroa",
		"cores": [PRETO, Color(0.85, 0.7, 0.15), PRETO, BRANCO], "fitas": [PRETO, Color(0.85, 0.7, 0.15)], "velocidade": 55, "forca": 112, "rabiola": 10},
	{"nome": "Charuto 80", "m": [80, 59, 51, 23, 31, 26], "padrao": "lua_estrelas",
		"cores": [Color(0.08, 0.15, 0.55), AMARELO, Color(0.78, 0.8, 0.85), BRANCO], "fitas": [Color(0.08, 0.15, 0.55), AMARELO], "velocidade": 49, "forca": 145, "rabiola": 15},
	{"nome": "Charuto 90", "m": [90, 62, 53, 27, 32.5, 30.5], "padrao": "faixas_h",
		"cores": [Color(0.05, 0.5, 0.2), BRANCO, AMARELO, BRANCO], "fitas": [Color(0.05, 0.5, 0.2), AMARELO], "velocidade": 46, "forca": 160, "rabiola": 15},
	{"nome": "Lápis Míssil 60", "m": [60, 42, 39, 15, 17, 28], "padrao": "seta",
		"cores": [AZUL, BRANCO, VERMELHO, BRANCO], "fitas": [AZUL, BRANCO], "velocidade": 64, "forca": 72, "rabiola": 10},
	{"nome": "Mucha 55", "estampa": "res://assets/pipas/carpa_dourada.png", "m": [55, 42, 39, 13, 19.5, 22.5], "padrao": "carinha",
		"cores": [ROSA, AMARELO, PRETO, BRANCO], "fitas": [ROSA, AMARELO], "velocidade": 60, "forca": 72, "rabiola": 10},
	{"nome": "Mucha 70", "estampa": "res://assets/pipas/dragao_de_fogo.png", "m": [70, 54, 52, 18, 24, 28], "padrao": "raios",
		"cores": [LILAS, ROXO, BRANCO, LILAS], "fitas": [LILAS, ROXO], "velocidade": 52, "forca": 118, "rabiola": 15},
	{"nome": "Batata Carrapeta 70", "m": [70, 53, 45, 28, 23, 19], "padrao": "losango_circulo",
		"cores": [VERDE, AMARELO, AZUL, BRANCO], "fitas": [VERDE, AMARELO], "velocidade": 54, "forca": 116, "rabiola": 15},
	{"nome": "Britt 50", "m": [50, 38, 35, 13, 17, 20], "padrao": "v_listras",
		"cores": [VERMELHO, BRANCO, PRETO, BRANCO], "fitas": [VERMELHO, BRANCO], "velocidade": 62, "forca": 55, "rabiola": 10},
	{"nome": "Charuto 50", "m": [50, 39, 31, 14, 18, 18], "padrao": "asterisco",
		"cores": [BRANCO, VERMELHO, PRETO, BRANCO], "fitas": [BRANCO, VERMELHO], "velocidade": 61, "forca": 58, "rabiola": 10},
	{"nome": "Francesinha 50", "m": [50, 38, 33, 17, 15, 18], "padrao": "v_listras",
		"cores": [BRANCO, AZUL, VERMELHO, BRANCO], "fitas": [BRANCO, AZUL], "velocidade": 60, "forca": 58, "rabiola": 10},
	{"nome": "Morão 75", "m": [75, 56, 50, 23, 18, 34], "padrao": "chamas",
		"cores": [PRETO, VERMELHO, AMARELO, BRANCO], "fitas": [PRETO, VERMELHO], "velocidade": 50, "forca": 140, "rabiola": 15},
	{"nome": "Vanda 55", "m": [55, 39, 36, 19, 16, 20], "padrao": "grade",
		"cores": [Color(0.6, 0.88, 0.95), PRETO, PRETO, BRANCO], "fitas": [Color(0.6, 0.88, 0.95), PRETO], "velocidade": 58, "forca": 70, "rabiola": 10},
	{"nome": "Mucha 90", "estampa": "res://assets/pipas/bola_verde_amarela.png", "m": [90, 64, 60, 22, 33, 35], "padrao": "onca",
		"cores": [Color(0.85, 0.7, 0.15), PRETO, Color(1.0, 0.5, 0.08), BRANCO], "fitas": [Color(0.85, 0.7, 0.15), PRETO], "velocidade": 46, "forca": 158, "rabiola": 15},
	{"nome": "Charuto de Biqueira 82", "m": [82, 60, 51, 21, 40, 21], "padrao": "robo", "gigante": true,
		"cores": [AZUL, BRANCO, PRETO, BRANCO], "fitas": [AZUL, BRANCO], "velocidade": 46, "forca": 160, "rabiola": 20},
	{"nome": "Vareta Reta 1 m", "m": [100, 70, 62, 21, 30, 49], "padrao": "seta", "gigante": true,
		"cores": [VERMELHO, BRANCO, PRETO, BRANCO], "fitas": [VERMELHO, BRANCO], "velocidade": 44, "forca": 170, "rabiola": 20},
	{"nome": "Invernada 82", "m": [82, 80, 72, 12, 31, 39], "padrao": "tabuleiro", "gigante": true,
		"cores": [Color(1.0, 0.5, 0.08), PRETO, Color(1.0, 0.5, 0.08), BRANCO], "fitas": [Color(1.0, 0.5, 0.08), PRETO], "velocidade": 45, "forca": 165, "rabiola": 15},
	{"nome": "Pipa Balão", "m": [90, 56, 0, 28, 0, 62], "padrao": "faixas_h", "forma": "balao",
		"cores": [VERMELHO, AMARELO, AZUL, BRANCO], "fitas": [VERMELHO, AMARELO], "velocidade": 42, "forca": 120, "rabiola": 15},
	{"nome": "Raião 1,20 m", "m": [120, 110, 110, 55, 0, 65], "padrao": "volantim", "gigante": true,
		"cores": [Color(0.08, 0.15, 0.55), AMARELO, VERMELHO, Color(0.08, 0.15, 0.55)], "fitas": [Color(0.08, 0.15, 0.55), AMARELO], "velocidade": 42, "forca": 175, "rabiola": 18},
	{"nome": "Pipão 1,50 m", "m": [150, 112, 104, 40, 50, 60], "padrao": "asterisco", "gigante": true,
		"cores": [PRETO, AMARELO, VERMELHO, BRANCO], "fitas": [PRETO, AMARELO], "velocidade": 40, "forca": 190, "rabiola": 25},
	{"nome": "Laminada Prata 60", "m": [60, 48, 44, 15, 22, 23], "padrao": "losangos", "material": "laminado",
		"cores": [Color(0.78, 0.8, 0.85), Color(0.3, 0.3, 0.32), Color(0.78, 0.8, 0.85), BRANCO], "fitas": [Color(0.78, 0.8, 0.85), Color(0.3, 0.3, 0.32)], "velocidade": 56, "forca": 98, "rabiola": 15},
	{"nome": "Laminada Ouro 70", "m": [70, 54, 50, 17, 24, 29], "padrao": "sol", "material": "laminado",
		"cores": [Color(0.85, 0.7, 0.15), AMARELO, PRETO, BRANCO], "fitas": [Color(0.85, 0.7, 0.15), AMARELO], "velocidade": 52, "forca": 120, "rabiola": 15},
	{"nome": "Cristal 55", "m": [55, 42, 39, 13, 19.5, 22.5], "padrao": "asterisco", "material": "transparente",
		"cores": [BRANCO, ROSA, LILAS, BRANCO], "fitas": [BRANCO, ROSA], "velocidade": 60, "forca": 72, "rabiola": 10},
	{"nome": "Volantim", "m": [60, 56, 56, 28, 0, 32], "padrao": "volantim",
		"cores": [VERMELHO, BRANCO, AZUL, VERMELHO], "fitas": [VERMELHO, BRANCO], "velocidade": 54, "forca": 110, "rabiola": 0},
	{"nome": "Volantim Estrela", "m": [58, 58, 58, 29, 0, 29], "padrao": "estrela",
		"cores": [AZUL, BRANCO, VERMELHO, AZUL], "fitas": [AZUL, BRANCO], "velocidade": 55, "forca": 105, "rabiola": 0},
	# D-203: estampas lisas e brilhantes em alta resolução (desenhos nossos,
	# tools/estampas/gerar_estampas.py), no formato da pipa de plástico impressa.
	{"nome": "Sorriso Neon", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/sorriso_neon.png",
		"cores": [Color(0.28, 0.08, 0.45), Color(0.35, 1.0, 0.47), Color(0.28, 0.08, 0.45), BRANCO], "fitas": [Color(0.28, 0.08, 0.45), Color(0.35, 1.0, 0.47)], "velocidade": 58, "forca": 96, "rabiola": 15},
	{"nome": "Olhos de Fogo", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/olhos_de_fogo.png",
		"cores": [Color(0.08, 0.12, 0.35), Color(1.0, 0.47, 0.0), Color(0.08, 0.12, 0.35), BRANCO], "fitas": [Color(0.08, 0.12, 0.35), Color(1.0, 0.47, 0.0)], "velocidade": 55, "forca": 104, "rabiola": 15},
	{"nome": "Coruja Azul", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/coruja_azul.png",
		"cores": [Color(0.04, 0.08, 0.24), Color(0.24, 0.67, 1.0), Color(0.04, 0.08, 0.24), BRANCO], "fitas": [Color(0.04, 0.08, 0.24), Color(0.24, 0.67, 1.0)], "velocidade": 57, "forca": 92, "rabiola": 15},
	{"nome": "Caveira Bicolor", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/caveira_bicolor.png",
		"cores": [Color(0.06, 0.06, 0.07), Color(0.96, 0.96, 0.96), Color(0.06, 0.06, 0.07), BRANCO], "fitas": [Color(0.06, 0.06, 0.07), Color(0.96, 0.96, 0.96)], "velocidade": 54, "forca": 110, "rabiola": 15},
	{"nome": "Estrela Raiada", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/estrela_raiada.png",
		"cores": [Color(0.04, 0.24, 0.16), Color(1.0, 0.88, 0.16), Color(0.04, 0.24, 0.16), BRANCO], "fitas": [Color(0.04, 0.24, 0.16), Color(1.0, 0.88, 0.16)], "velocidade": 56, "forca": 100, "rabiola": 15},
	{"nome": "Xis Tropical", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/xis_tropical.png",
		"cores": [Color(0.9, 0.12, 0.47), Color(1.0, 0.88, 0.16), Color(0.9, 0.12, 0.47), BRANCO], "fitas": [Color(0.9, 0.12, 0.47), Color(1.0, 0.88, 0.16)], "velocidade": 59, "forca": 90, "rabiola": 15},
	{"nome": "Bolinhas Rubi", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/bolinhas_rubi.png",
		"cores": [Color(0.1, 0.1, 0.12), Color(0.78, 0.08, 0.24), Color(0.1, 0.1, 0.12), BRANCO], "fitas": [Color(0.1, 0.1, 0.12), Color(0.78, 0.08, 0.24)], "velocidade": 57, "forca": 94, "rabiola": 15},
	{"nome": "Losangos Violeta", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/losangos_violeta.png",
		"cores": [Color(0.12, 0.04, 0.24), Color(0.55, 0.24, 0.9), Color(0.12, 0.04, 0.24), BRANCO], "fitas": [Color(0.12, 0.04, 0.24), Color(0.55, 0.24, 0.9)], "velocidade": 58, "forca": 92, "rabiola": 15},
	{"nome": "Lua Magenta", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/lua_magenta.png",
		"cores": [Color(0.08, 0.47, 0.86), Color(0.9, 0.16, 0.86), Color(0.08, 0.47, 0.86), BRANCO], "fitas": [Color(0.08, 0.47, 0.86), Color(0.9, 0.16, 0.86)], "velocidade": 56, "forca": 98, "rabiola": 15},
	{"nome": "Máscara Oni", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/mascara_oni.png",
		"cores": [Color(0.84, 0.12, 0.12), Color(1.0, 0.78, 0.16), Color(0.84, 0.12, 0.12), BRANCO], "fitas": [Color(0.84, 0.12, 0.12), Color(1.0, 0.78, 0.16)], "velocidade": 53, "forca": 115, "rabiola": 15},
	{"nome": "Mosaico Sol", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/mosaico_sol.png",
		"cores": [Color(1.0, 0.78, 0.12), Color(0.08, 0.67, 0.7), Color(1.0, 0.78, 0.12), BRANCO], "fitas": [Color(1.0, 0.78, 0.12), Color(0.08, 0.67, 0.7)], "velocidade": 57, "forca": 96, "rabiola": 15},
	{"nome": "Capuz Sombrio", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/capuz_sombrio.png",
		"cores": [Color(0.08, 0.47, 0.2), Color(0.55, 1.0, 0.47), Color(0.08, 0.47, 0.2), BRANCO], "fitas": [Color(0.08, 0.47, 0.2), Color(0.55, 1.0, 0.47)], "velocidade": 55, "forca": 102, "rabiola": 15},
	# D-204: estampas ilustradas (aerógrafo/neon: fundo de chamas e mármore,
	# tema com volume e contorno), tools/estampas/estampas_ilustradas.py.
	{"nome": "Caveira em Chamas", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/caveira_em_chamas.png",
		"cores": [Color(0.95, 0.25, 0.85), Color(0.4, 1.0, 0.3), Color(0.95, 0.25, 0.85), BRANCO], "fitas": [Color(0.95, 0.25, 0.85), Color(0.4, 1.0, 0.3)], "velocidade": 56, "forca": 108, "rabiola": 15},
	{"nome": "Serpente Neon", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/serpente_neon.png",
		"cores": [Color(0.6, 0.15, 0.9), Color(1.0, 0.9, 0.2), Color(0.6, 0.15, 0.9), BRANCO], "fitas": [Color(0.6, 0.15, 0.9), Color(1.0, 0.9, 0.2)], "velocidade": 58, "forca": 100, "rabiola": 15},
	{"nome": "Palhaço Sinistro", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/palhaco_sinistro.png",
		"cores": [Color(0.05, 0.08, 0.12), Color(0.15, 0.85, 1.0), Color(0.05, 0.08, 0.12), BRANCO], "fitas": [Color(0.05, 0.08, 0.12), Color(0.15, 0.85, 1.0)], "velocidade": 55, "forca": 106, "rabiola": 15},
	{"nome": "Abóbora Mística", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/abobora_mistica.png",
		"cores": [Color(1.0, 0.55, 0.08), Color(0.6, 0.15, 0.85), Color(1.0, 0.55, 0.08), BRANCO], "fitas": [Color(1.0, 0.55, 0.08), Color(0.6, 0.15, 0.85)], "velocidade": 54, "forca": 104, "rabiola": 15},
	{"nome": "Asas do Vento", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/asas_do_vento.png",
		"cores": [Color(0.55, 0.85, 0.95), Color(1.0, 0.8, 0.2), Color(0.55, 0.85, 0.95), BRANCO], "fitas": [Color(0.55, 0.85, 0.95), Color(1.0, 0.8, 0.2)], "velocidade": 60, "forca": 92, "rabiola": 15},
	{"nome": "Lobo da Lua", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/lobo_da_lua.png",
		"cores": [Color(0.15, 0.06, 0.3), Color(1.0, 0.95, 0.8), Color(0.15, 0.06, 0.3), BRANCO], "fitas": [Color(0.15, 0.06, 0.3), Color(1.0, 0.95, 0.8)], "velocidade": 57, "forca": 98, "rabiola": 15},
	{"nome": "Olho Cósmico", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/olho_cosmico.png",
		"cores": [Color(0.25, 0.1, 0.55), Color(1.0, 0.4, 0.9), Color(0.25, 0.1, 0.55), BRANCO], "fitas": [Color(0.25, 0.1, 0.55), Color(1.0, 0.4, 0.9)], "velocidade": 56, "forca": 100, "rabiola": 15},
	{"nome": "Coroa Cromada", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/coroa_cromada.png",
		"cores": [Color(0.03, 0.06, 0.1), Color(1.0, 0.8, 0.15), Color(0.03, 0.06, 0.1), BRANCO], "fitas": [Color(0.03, 0.06, 0.1), Color(1.0, 0.8, 0.15)], "velocidade": 55, "forca": 112, "rabiola": 15},
	{"nome": "Polvo Abissal", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/polvo_abissal.png",
		"cores": [Color(0.0, 0.35, 0.5), Color(0.9, 0.25, 0.6), Color(0.0, 0.35, 0.5), BRANCO], "fitas": [Color(0.0, 0.35, 0.5), Color(0.9, 0.25, 0.6)], "velocidade": 56, "forca": 102, "rabiola": 15},
	{"nome": "Fênix de Fogo", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/fenix_de_fogo.png",
		"cores": [Color(0.85, 0.2, 0.0), Color(1.0, 0.8, 0.2), Color(0.85, 0.2, 0.0), BRANCO], "fitas": [Color(0.85, 0.2, 0.0), Color(1.0, 0.8, 0.2)], "velocidade": 58, "forca": 104, "rabiola": 15},
	{"nome": "Raio Tóxico", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "estampa": "res://assets/pipas/raio_toxico.png",
		"cores": [Color(0.1, 0.5, 0.1), Color(0.9, 1.0, 0.3), Color(0.1, 0.5, 0.1), BRANCO], "fitas": [Color(0.1, 0.5, 0.1), Color(0.9, 1.0, 0.3)], "velocidade": 59, "forca": 96, "rabiola": 15},
	# D-205: estampas que o Lucas gerou com IA (sem o Coringa: personagem da DC)
	{"nome": "Leão Coroado", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/leao_coroado.png",
		"cores": [Color(0.87, 0.63, 0.14), Color(0.59, 0.18, 0.03), Color(0.87, 0.63, 0.14), BRANCO], "fitas": [Color(0.87, 0.63, 0.14), Color(0.59, 0.18, 0.03)], "velocidade": 59, "forca": 105, "rabiola": 15},
	{"nome": "Cristo no Pôr do Sol", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/cristo_no_por_do_sol.png",
		"cores": [Color(0.88, 0.63, 0.10), Color(0.14, 0.44, 0.76), Color(0.88, 0.63, 0.10), BRANCO], "fitas": [Color(0.88, 0.63, 0.10), Color(0.14, 0.44, 0.76)], "velocidade": 60, "forca": 106, "rabiola": 15},
	{"nome": "Caveira de Boné", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/caveira_de_bone.png",
		"cores": [Color(0.14, 0.38, 0.71), Color(0.70, 0.19, 0.65), Color(0.14, 0.38, 0.71), BRANCO], "fitas": [Color(0.14, 0.38, 0.71), Color(0.70, 0.19, 0.65)], "velocidade": 55, "forca": 101, "rabiola": 15},
	{"nome": "Dragão Dourado", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/dragao_dourado.png",
		"cores": [Color(0.17, 0.52, 0.67), Color(0.74, 0.48, 0.13), Color(0.17, 0.52, 0.67), BRANCO], "fitas": [Color(0.17, 0.52, 0.67), Color(0.74, 0.48, 0.13)], "velocidade": 58, "forca": 104, "rabiola": 15},
	{"nome": "Coroa Grafite", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/coroa_grafite.png",
		"cores": [Color(0.45, 0.26, 0.77), Color(0.74, 0.49, 0.13), Color(0.45, 0.26, 0.77), BRANCO], "fitas": [Color(0.45, 0.26, 0.77), Color(0.74, 0.49, 0.13)], "velocidade": 55, "forca": 96, "rabiola": 15},
	{"nome": "Águia Dourada", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/aguia_dourada.png",
		"cores": [Color(0.81, 0.57, 0.09), Color(0.07, 0.41, 0.75), Color(0.81, 0.57, 0.09), BRANCO], "fitas": [Color(0.81, 0.57, 0.09), Color(0.07, 0.41, 0.75)], "velocidade": 56, "forca": 99, "rabiola": 15},
	{"nome": "Águia Coroada", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/aguia_coroada.png",
		"cores": [Color(0.09, 0.41, 0.76), Color(0.70, 0.48, 0.08), Color(0.09, 0.41, 0.76), BRANCO], "fitas": [Color(0.09, 0.41, 0.76), Color(0.70, 0.48, 0.08)], "velocidade": 62, "forca": 97, "rabiola": 15},
	{"nome": "Cria da Favela", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/cria_da_favela.png",
		"cores": [Color(0.54, 0.26, 0.13), Color(0.93, 0.44, 0.05), Color(0.54, 0.26, 0.13), BRANCO], "fitas": [Color(0.54, 0.26, 0.13), Color(0.93, 0.44, 0.05)], "velocidade": 61, "forca": 102, "rabiola": 15},
	{"nome": "Carpa nas Ondas", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/carpa_nas_ondas.png",
		"cores": [Color(0.71, 0.13, 0.11), Color(0.13, 0.42, 0.68), Color(0.71, 0.13, 0.11), BRANCO], "fitas": [Color(0.71, 0.13, 0.11), Color(0.13, 0.42, 0.68)], "velocidade": 56, "forca": 103, "rabiola": 15},
	{"nome": "Leão de Ouro", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/leao_de_ouro.png",
		"cores": [Color(0.55, 0.27, 0.03), Color(0.86, 0.55, 0.10), Color(0.55, 0.27, 0.03), BRANCO], "fitas": [Color(0.55, 0.27, 0.03), Color(0.86, 0.55, 0.10)], "velocidade": 58, "forca": 94, "rabiola": 15},
	{"nome": "Pôr do Sol na Praia", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/por_do_sol_na_praia.png",
		"cores": [Color(0.91, 0.46, 0.08), Color(0.56, 0.09, 0.44), Color(0.91, 0.46, 0.08), BRANCO], "fitas": [Color(0.91, 0.46, 0.08), Color(0.56, 0.09, 0.44)], "velocidade": 58, "forca": 100, "rabiola": 15},
	{"nome": "Dragão Verde", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/dragao_verde.png",
		"cores": [Color(0.64, 0.16, 0.08), Color(0.39, 0.60, 0.05), Color(0.64, 0.16, 0.08), BRANCO], "fitas": [Color(0.64, 0.16, 0.08), Color(0.39, 0.60, 0.05)], "velocidade": 59, "forca": 96, "rabiola": 15},
	{"nome": "Bola Coroada", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/bola_coroada.png",
		"cores": [Color(0.65, 0.64, 0.04), Color(0.01, 0.36, 0.79), Color(0.65, 0.64, 0.04), BRANCO], "fitas": [Color(0.65, 0.64, 0.04), Color(0.01, 0.36, 0.79)], "velocidade": 61, "forca": 96, "rabiola": 15},
	# D-214: pipas de plástico impresso como as dos vídeos do Lucas (desenhos nossos)
	{"nome": "Penas Arco-Íris", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/penas_arco_iris.png",
		"cores": [Color(1.0, 0.3, 0.6), Color(0.2, 0.8, 1.0), Color(1.0, 0.3, 0.6), BRANCO], "fitas": [Color(1.0, 0.3, 0.6), Color(0.2, 0.8, 1.0)], "velocidade": 58, "forca": 100, "rabiola": 15},
	{"nome": "Bocão Monstro", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/bocao_monstro.png",
		"cores": [Color(0.85, 0.2, 0.8), Color(1.0, 0.6, 0.15), Color(0.85, 0.2, 0.8), BRANCO], "fitas": [Color(0.85, 0.2, 0.8), Color(1.0, 0.6, 0.15)], "velocidade": 58, "forca": 100, "rabiola": 15},
	{"nome": "Olho do Egito", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/olho_do_egito.png",
		"cores": [Color(1.0, 0.85, 0.1), Color(0.15, 0.45, 1.0), Color(1.0, 0.85, 0.1), BRANCO], "fitas": [Color(1.0, 0.85, 0.1), Color(0.15, 0.45, 1.0)], "velocidade": 58, "forca": 100, "rabiola": 15},
	{"nome": "Máscara Dourada", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/mascara_dourada.png",
		"cores": [Color(0.88, 0.68, 0.2), Color(0.85, 0.15, 0.18), Color(0.88, 0.68, 0.2), BRANCO], "fitas": [Color(0.88, 0.68, 0.2), Color(0.85, 0.15, 0.18)], "velocidade": 58, "forca": 100, "rabiola": 15},
	{"nome": "Plástico Verde Neon", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/plastico_verde_neon.png",
		"cores": [Color(0.3, 0.92, 0.25), Color(0.6, 1.0, 0.2), Color(0.3, 0.92, 0.25), BRANCO], "fitas": [Color(0.3, 0.92, 0.25), Color(0.6, 1.0, 0.2)], "velocidade": 58, "forca": 100, "rabiola": 15},
	{"nome": "Plástico Amarelo Neon", "m": [80, 64, 60, 18, 30, 32], "padrao": "liso", "material": "laminado", "bico": true, "estampa": "res://assets/pipas/plastico_amarelo_neon.png",
		"cores": [Color(0.95, 0.95, 0.15), Color(1.0, 0.85, 0.1), Color(0.95, 0.95, 0.15), BRANCO], "fitas": [Color(0.95, 0.95, 0.15), Color(1.0, 0.85, 0.1)], "velocidade": 58, "forca": 100, "rabiola": 15},
	# D-227: pipas grandes (o Lucas: mais largas e compridas, com rabiola
	# maior). "escala" cresce a pipa além do que a rabiola já cresce
	# (área e peso juntos, como nas gigantes da D-151)
	{"nome": "Pipão Largo 1,2 m", "m": [120, 112, 104, 34, 40, 46], "padrao": "raios", "gigante": true, "escala": 1.15,
		"cores": [AZUL, BRANCO, VERMELHO, AZUL], "fitas": [AZUL, BRANCO, VERMELHO], "velocidade": 42, "forca": 165, "rabiola": 20},
	{"nome": "Pipão Comprido 1,4 m", "m": [140, 96, 90, 40, 48, 52], "padrao": "listras_v", "gigante": true, "escala": 1.2,
		"cores": [PRETO, AMARELO, VERMELHO, PRETO], "fitas": [PRETO, AMARELO], "velocidade": 41, "forca": 170, "rabiola": 25},
	{"nome": "Mucha Gigante 1,5 m", "m": [150, 122, 112, 40, 54, 56], "padrao": "estrela", "gigante": true, "escala": 1.28,
		"cores": [VERDE, AMARELO, AZUL, VERDE], "fitas": [VERDE, AMARELO, AZUL], "velocidade": 40, "forca": 178, "rabiola": 25},
	{"nome": "Raia Gigante 1,3 m", "m": [130, 118, 110, 58, 0, 72], "padrao": "v", "gigante": true, "escala": 1.18,
		"cores": [ROXO, BRANCO, ROXO, PRETO], "fitas": [ROXO, BRANCO], "velocidade": 43, "forca": 160, "rabiola": 20},
	# D-301: a pipa exclusiva de quem ganha o Campeonato (não se compra)
	{"nome": "Taça de Ouro 1,2 m", "m": [120, 112, 104, 34, 40, 46], "padrao": "coroa", "gigante": true, "escala": 1.15, "exclusiva": true,
		"cores": [Color(1.0, 0.76, 0.12), PRETO, Color(1.0, 0.9, 0.45), PRETO], "fitas": [Color(1.0, 0.76, 0.12), PRETO, BRANCO], "velocidade": 52, "forca": 200, "rabiola": 25},
]


## Cor de um ponto da vela. X: -1 (esquerda) a 1 (direita), relativo à meia
## largura maior; T: 0 no bico a 1 na ponta de baixo; tb e tc: onde ficam a
## vareta de cima e a de baixo (em T). O bico (acima da vareta de cima) tem a
## cor de topo.
## O bico (acima da vareta de cima) sem papel: pipas de caixa (com as duas
## varetas separadas). Raias e losangos (caixa 0) têm papel no corpo todo.
static func aberto(estilo: Dictionary) -> bool:
	if estilo.has("forma"):
		return false
	var m: Array = estilo["m"]
	return float(m[4]) > 0.0


## D-162: contorno do lado direito, de cima para baixo: pontos (altura em cm
## a partir da ponta de cima, meia largura em cm). Pipas comuns: ponta,
## vareta de cima, vareta de baixo, ponta de baixo. "raquete": redonda (aro)
## e o cabo sem papel; "balao": cabeça redonda afinando até embaixo.
static func perfil(estilo: Dictionary) -> PackedVector2Array:
	var m: Array = estilo["m"]
	var out := PackedVector2Array()
	match String(estilo.get("forma", "")):
		"raquete":
			# D-165: o aro redondo e o cabo de papel (uns 3 cm para cada lado da
			# vareta, onde a mão segura), até o fim da vareta
			var d := float(m[1])
			var r := d * 0.5
			var cabo := 3.0
			for k in 17:
				var y := d * k / 16.0
				var w := sqrt(maxf(r * r - (y - r) * (y - r), 0.0))
				if y > r:
					w = maxf(w, cabo)
				out.append(Vector2(y, w))
			out.append(Vector2(float(m[0]), cabo))
			out.append(Vector2(float(m[0]), 0.0))
			return out
		"balao":
			var r2 := float(m[1]) * 0.5
			for k in 9:
				var y2 := r2 * k / 8.0
				out.append(Vector2(y2, sqrt(maxf(r2 * r2 - (y2 - r2) * (y2 - r2), 0.0))))
			# do meio da cabeça, afina até a ponta de baixo (boca do balão)
			var alto := float(m[0])
			for k in range(1, 7):
				var q := k / 6.0
				var y3 := lerpf(r2, alto * 0.94, q)
				out.append(Vector2(y3, lerpf(r2, alto * 0.035, pow(q, 0.8))))
			out.append(Vector2(alto, 0.0))
			return out
	out.append(Vector2(0.0, 0.0))
	out.append(Vector2(float(m[3]), float(m[1]) * 0.5))
	out.append(Vector2(float(m[3]) + float(m[4]), float(m[2]) * 0.5))
	out.append(Vector2(float(m[0]), 0.0))
	return out


## D-162: pipa com contorno curvo (aro de fibra em volta).
static func tem_aro(estilo: Dictionary) -> bool:
	return estilo.has("forma")


## D-162: material: "seda" (padrão), "laminado" (brilho metálico) ou
## "transparente" (plástico que deixa ver o céu).
## D-203: a imagem da estampa (alta resolução), ou "" para as pintadas por cores.
## D-318: o tamanho de verdade da rabiola (o Lucas: "pipas menores com 50 m,
## maiores com 100"). O número "rabiola" do catálogo continua dizendo o tamanho
## da pipa grande (e 0 = sem rabiola).
## D-319: 50/100 ficou grande demais (o Lucas): 30 m e 40 m.
const RABIOLA_COMUM_M := 30.0
const RABIOLA_GIGANTE_M := 40.0


static func rabiola_m(estilo: Dictionary) -> float:
	if float(estilo.get("rabiola", 15)) <= 0.0:
		return 0.0
	return RABIOLA_GIGANTE_M if bool(estilo.get("gigante", false)) else RABIOLA_COMUM_M


static func estampa(estilo: Dictionary) -> String:
	return String(estilo.get("estampa", ""))


static func material(estilo: Dictionary) -> String:
	return String(estilo.get("material", "seda"))


static func cor(estilo: Dictionary, x: float, t: float, tb: float, tc: float) -> Color:
	var c: Array = estilo["cores"]
	var a: Color = c[0]
	var b: Color = c[1]
	var k: Color = c[2]
	var topo: Color = c[3]
	if t < tb and aberto(estilo):
		return topo
	if not aberto(estilo):
		tb = 0.0
	var f := (t - tb) / maxf(1.0 - tb, 0.01)      # 0 na vareta de cima, 1 embaixo
	var ax := absf(x)
	var yc := (f - 0.5) * 2.0                      # -1 em cima a 1 embaixo
	match String(estilo["padrao"]):
		"estrela":
			var d4 := sqrt(absf(x)) + sqrt(absf(yc))
			if d4 < 0.55:
				return k
			return b if d4 < 0.95 else a
		"olhos":
			for lado in [-0.38, 0.38]:
				var e := Vector2((x - lado) / 0.26, (yc + 0.15) / 0.36).length()
				if e < 0.5:
					return k
				if e < 1.0:
					return b
			return a
		"xadrez":
			var q := floori((x + 1.0) * 4.0) + floori(f * 8.0)
			return a if q % 2 == 0 else b
		"raios":
			var ang := atan2(yc, x)
			var raio := Vector2(x, yc).length()
			if raio < 0.16:
				return k
			return b if fposmod(ang * 8.0 / PI, 2.0) < 1.0 else a
		"diagonal":
			return a if x + yc * 0.6 < 0.0 else b
		"coracao":
			var hx := absf(x) / 0.55
			var hy := -(yc - 0.1) / 0.55
			var heart := pow(hx * hx + hy * hy - 1.0, 3.0) - hx * hx * hy * hy * hy
			if heart < 0.0:
				return b
			return a
		"gt":
			var s := ax + f * 0.55
			if s < 0.35:
				return AMARELO
			if s < 0.47:
				return BRANCO
			if s < 0.6:
				return b if b != AMARELO else PRETO
			if s < 0.68:
				return BRANCO
			return a
		"v":
			# V grandes encaixados (Carrapeta, Britt)
			var d := absf(ax - 0.75 * (1.0 - f))
			if d < 0.09:
				return b
			if absf(ax - 0.45 * (1.0 - f)) < 0.1 and f < 0.85:
				return k
			return a
		"v_listras":
			var d2 := fposmod(ax + f * 0.9, 0.36)
			if Vector2(x, (f - 0.4) * 1.4).length() < 0.12:
				return k
			return b if d2 < 0.14 else a
		"x", "x_largo":
			var largura := 0.12 if String(estilo["padrao"]) == "x" else 0.2
			var yy := (f - 0.45) * 1.6
			if absf(x) + absf(yy) < 0.18:
				return k
			return b if absf(x - yy) < largura or absf(x + yy) < largura else a
		"olho":
			var dd := Vector2(x, (f - 0.35) * 1.5).length()
			if dd < 0.12:
				return a
			if dd < 0.26:
				return k
			if dd < 0.38:
				return b
			return a
		"listras_v":
			var i := floori((x + 1.0) * 5.0)
			if i % 3 == 0:
				return b
			if i % 3 == 1:
				return k
			return a
		"colunas":
			if f > 0.62 or ax < 0.28:
				return a
			return b
		"blocos":
			if ax < 0.22:
				return b if fposmod(f, 0.35) < 0.24 else a
			if f < 0.18 or f > 0.82:
				return k
			return a
		"grade":
			var gx := fposmod(x * 4.5, 1.0)
			var gy := fposmod(f * 7.0, 1.0)
			return b if gx < 0.18 or gy < 0.18 else a
		"grade_larga":
			return b if absf(ax - 0.4) < 0.12 or absf(f - 0.3) < 0.08 or absf(f - 0.62) < 0.08 else a
		"triangulos":
			var tri := ax + (1.0 - f) * 0.0 - (0.95 - f) * 0.9
			if tri > 0.0 and tri < 0.1:
				return b
			if ax < (0.7 - f) * 0.55 and f < 0.7:
				return k
			return a
		"metades":
			return a if x < 0.0 else b
		"borda":
			return b if ax > 0.82 or f > 0.85 else a
		"quadrantes":
			return a if (x < 0.0) == (f < 0.5) else b
		"cruz":
			return b if ax < 0.12 or absf(f - 0.35) < 0.08 else a
		# ---- D-162: estampas novas ----
		"seta":
			if f > 0.08 and f < 0.46 and ax < (f - 0.08) * 1.5:
				return b if ax < (f - 0.08) * 1.5 - 0.1 else k
			if f >= 0.46 and ax < 0.15:
				return b
			return a
		"t":
			if f < 0.24:
				return b if f < 0.2 else k
			if ax < 0.2:
				return b if ax < 0.16 else k
			return a
		"asterisco":
			var pa := Vector2(x, (f - 0.45) * 1.6)
			if pa.length() < 0.13:
				return k
			for ang in [PI * 0.5, PI / 6.0, PI * 5.0 / 6.0]:
				var dir := Vector2.from_angle(ang)
				if absf(pa.cross(dir)) < 0.11 and pa.length() < 0.85:
					return b
			return a
		"volantim":
			var dv := ax + absf(yc) * 0.9
			if dv < 0.2:
				return k
			return b if floori(dv * 3.4) % 2 == 1 else a
		"carinha":
			var pc := Vector2(x, yc * 1.1)
			var rc := pc.length()
			if rc > 0.8:
				return a
			if Vector2(absf(x) - 0.28, yc * 1.1 + 0.25).length() < 0.11:
				return PRETO
			if absf(rc - 0.45) < 0.07 and yc > 0.05:
				return PRETO
			return b
		"caveira":
			var cab := Vector2(x / 0.72, (yc + 0.2) / 0.62).length()
			var queixo := ax < 0.42 and yc > 0.2 and yc < 0.62
			if cab > 1.0 and not queixo:
				return a
			if Vector2(absf(x) - 0.26, yc + 0.18).length() < 0.17:
				return k
			if yc > 0.08 and yc < 0.26 and ax < 0.09 - (yc - 0.08) * 0.3:
				return k
			if queixo and yc > 0.38 and fposmod(x * 7.0, 1.0) < 0.15:
				return k
			return b
		"robo":
			if absf(x) < 0.06 and yc < -0.55 and yc > -0.85:
				return k
			if Vector2(x, yc + 0.88).length() < 0.08:
				return k
			if ax < 0.62 and yc > -0.55 and yc < 0.55:
				if absf(ax - 0.27) < 0.12 and absf(yc + 0.15) < 0.12:
					return k
				if ax < 0.35 and absf(yc - 0.3) < 0.08 and fposmod(x * 6.0, 1.0) > 0.3:
					return k
				return b
			return a
		"gatinho":
			var pg := Vector2(x, yc * 1.1 - 0.05)
			var orelha := yc < -0.35 and yc > -0.85 and absf(ax - 0.45) < (yc + 0.85) * 0.45
			if pg.length() > 0.72 and not orelha:
				return a
			if Vector2(absf(x) - 0.25, yc + 0.1).length() < 0.1:
				return k
			if Vector2(x, yc - 0.15).length() < 0.06:
				return VERMELHO
			if absf(yc - 0.22) < 0.02 and ax > 0.2 and ax < 0.6:
				return k
			return b
		"onca":
			var cel := Vector2(x * 3.2, f * 6.0)
			var ci := Vector2(floorf(cel.x), floorf(cel.y))
			var h := fposmod(sin(ci.x * 12.9898 + ci.y * 78.233) * 43758.5453, 1.0)
			var centro := ci + Vector2(0.5 + (h - 0.5) * 0.4, 0.5 + (fposmod(h * 7.0, 1.0) - 0.5) * 0.4)
			var dd := (cel - centro).length()
			if dd < 0.18:
				return b
			if dd < 0.32:
				return k
			return a
		"chamas":
			if f > 0.78 + 0.08 * sin(x * 13.0 + 1.0):
				return k
			if f > 0.5 + 0.14 * sin(x * 9.0) + 0.06 * sin(x * 21.0):
				return b
			return a
		"raio":
			var zz := 0.3 - f * 0.6 + (0.35 if f > 0.45 else 0.0)
			if absf(x - zz) < 0.14 and f > 0.05 and f < 0.92:
				return b
			if absf(x - zz) < 0.2 and f > 0.05 and f < 0.92:
				return k
			return a
		"coroa":
			if f > 0.3 and f < 0.62 and ax < 0.62:
				var dente := f < 0.45 and fposmod((x + 0.62) * 2.4, 1.0) > 0.5
				if f >= 0.45 or not dente:
					return b
			if f > 0.3 and f < 0.36 and fposmod((x + 0.62) * 2.4, 1.0) > 0.5 and ax < 0.62:
				return k
			return a
		"losangos":
			var u := fposmod(x * 2.0 + f * 3.0, 1.0)
			var v := fposmod(-x * 2.0 + f * 3.0, 1.0)
			return b if (u < 0.5) != (v < 0.5) else a
		"faixas_h":
			var fi := floori(f * 6.0)
			if fi % 3 == 0:
				return b
			if fi % 3 == 1:
				return k
			return a
		"sol":
			var ps := Vector2(x, (f - 0.45) * 1.5)
			if ps.length() < 0.3:
				return b
			if ps.length() < 0.36:
				return k
			if fposmod(atan2(ps.y, ps.x) * 6.0 / PI, 2.0) < 0.7 and ps.length() < 0.8:
				return b
			return a
		"lua_estrelas":
			var pl := Vector2(x + 0.15, (f - 0.4) * 1.5)
			if pl.length() < 0.42 and Vector2(x + 0.0, (f - 0.36) * 1.5).length() > 0.36:
				return b
			var cel2 := Vector2(x * 5.0, f * 8.0)
			var c2 := Vector2(floorf(cel2.x), floorf(cel2.y))
			var h2 := fposmod(sin(c2.x * 39.3 + c2.y * 11.7) * 43758.5, 1.0)
			if h2 > 0.7 and (cel2 - c2 - Vector2(0.5, 0.5)).length() < 0.12:
				return k
			return a
		"losango_circulo":
			if Vector2(x, (f - 0.45) * 1.5).length() < 0.3:
				return k
			if ax + absf(f - 0.45) * 1.6 < 0.75:
				return b
			return a
		"tabuleiro":
			var q2 := floori((x + f) * 4.0) + floori((x - f) * 4.0 + 8.0)
			return a if q2 % 2 == 0 else b
	return a


## Linhas do jogo (D-064): todas fictícias, sem nada de cerol ou linha chilena
## (regra do projeto). Grossura (4, 10, 24) e cor; resistência, peso e força
## no relô mudam o jogo (FreeMode.apply_line).
## D-130: linhas e carretilhas. Os 10 primeiros itens são os de antes (mesmos
## valores e mesma posição: quem já escolheu continua com a mesma linha); os
## nomes de vitrine são próprios do jogo (inspirados nas numerações que o
## pipeiro conhece, como linha 10 e 24, sem marca de fabricante). "cores":
## uma, duas ou três cores da linha (aparecem na carretilha e no céu);
## "corte" (D-181): quanto a linha gasta a outra no relô (1 = normal).
## "carretilha": o modelo desenhado (0 compacta, 1 catraca esportiva,
## 2 manivela clássica, 3 titanium, 4 raiada).
const LINHAS := [
	{"nome": "Linha 4 Branca", "vitrine": "Clássica Neve", "cor": Color(0.97, 0.97, 0.95), "cores": [Color(0.97, 0.97, 0.95)], "carretilha": 0, "resistencia": 0.85, "corte": 0.9, "peso": 0.75, "grossura": 0.75},
	{"nome": "Linha 4 Preta", "vitrine": "Clássica Noite", "cor": Color(0.1, 0.1, 0.1), "cores": [Color(0.1, 0.1, 0.1)], "carretilha": 0, "resistencia": 0.85, "corte": 0.9, "peso": 0.75, "grossura": 0.75},
	{"nome": "Linha 10 Amarela", "vitrine": "Dez Sol", "cor": Color(1.0, 0.86, 0.1), "cores": [Color(1.0, 0.86, 0.1)], "carretilha": 2, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0},
	{"nome": "Linha 10 Verde", "vitrine": "Dez Mata", "cor": Color(0.3, 1.0, 0.25), "cores": [Color(0.3, 1.0, 0.25)], "carretilha": 2, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0},
	{"nome": "Linha 10 Rosa", "vitrine": "Dez Flamingo", "cor": Color(1.0, 0.25, 0.6), "cores": [Color(1.0, 0.25, 0.6)], "carretilha": 1, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0},
	{"nome": "Linha 10 Laranja", "vitrine": "Dez Brasa", "cor": Color(1.0, 0.55, 0.1), "cores": [Color(1.0, 0.55, 0.1)], "carretilha": 1, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0},
	{"nome": "Linha 10 Azul", "vitrine": "Dez Oceano", "cor": Color(0.2, 0.5, 1.0), "cores": [Color(0.2, 0.5, 1.0)], "carretilha": 4, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0},
	{"nome": "Carretilha Neon", "vitrine": "Neon Vórtice", "cor": Color(0.6, 1.0, 0.1), "cores": [Color(0.6, 1.0, 0.1)], "carretilha": 1, "resistencia": 1.1, "corte": 1.1, "peso": 1.1, "grossura": 1.1},
	{"nome": "Linha 24 Vermelha", "vitrine": "Vinte e Quatro Rubi", "cor": Color(0.9, 0.1, 0.1), "cores": [Color(0.9, 0.1, 0.1)], "carretilha": 3, "resistencia": 1.3, "corte": 1.2, "peso": 1.5, "grossura": 1.4},
	{"nome": "Linha 24 Roxa", "vitrine": "Vinte e Quatro Ametista", "cor": Color(0.55, 0.2, 0.9), "cores": [Color(0.55, 0.2, 0.9)], "carretilha": 3, "resistencia": 1.3, "corte": 1.2, "peso": 1.5, "grossura": 1.4},
	# novas (D-130): combinações de cores; atributos iguais aos das faixas que já existem
	{"nome": "Linha Maré", "vitrine": "Maré", "desc_cores": "azul e branco", "cor": Color(0.2, 0.5, 1.0), "cores": [Color(0.2, 0.5, 1.0), Color(0.97, 0.97, 0.95)], "carretilha": 4, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0},
	{"nome": "Linha Eclipse", "vitrine": "Eclipse", "desc_cores": "preto e vermelho", "cor": Color(0.1, 0.1, 0.1), "cores": [Color(0.1, 0.1, 0.1), Color(0.9, 0.1, 0.1)], "carretilha": 3, "resistencia": 1.3, "corte": 1.2, "peso": 1.5, "grossura": 1.4},
	{"nome": "Linha Canarinho", "vitrine": "Canarinho", "desc_cores": "verde e amarelo", "cor": Color(0.3, 1.0, 0.25), "cores": [Color(0.15, 0.75, 0.25), Color(1.0, 0.86, 0.1)], "carretilha": 2, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0},
	{"nome": "Linha Aurora", "vitrine": "Aurora", "desc_cores": "roxo e rosa", "cor": Color(0.55, 0.2, 0.9), "cores": [Color(0.55, 0.2, 0.9), Color(1.0, 0.35, 0.7)], "carretilha": 1, "resistencia": 1.1, "corte": 1.1, "peso": 1.1, "grossura": 1.1},
	{"nome": "Linha Farol", "vitrine": "Farol", "desc_cores": "vermelho e branco", "cor": Color(0.9, 0.1, 0.1), "cores": [Color(0.9, 0.1, 0.1), Color(0.97, 0.97, 0.95)], "carretilha": 0, "resistencia": 0.85, "corte": 0.9, "peso": 0.75, "grossura": 0.75},
	{"nome": "Linha Tigre", "vitrine": "Tigre", "desc_cores": "laranja e preto", "cor": Color(1.0, 0.55, 0.1), "cores": [Color(1.0, 0.55, 0.1), Color(0.1, 0.1, 0.1)], "carretilha": 1, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0},
	{"nome": "Linha Tricolor", "vitrine": "Tricolor", "desc_cores": "azul, branco e vermelho", "cor": Color(0.2, 0.4, 0.95), "cores": [Color(0.2, 0.4, 0.95), Color(0.97, 0.97, 0.95), Color(0.9, 0.1, 0.1)], "carretilha": 3, "resistencia": 1.3, "corte": 1.2, "peso": 1.5, "grossura": 1.4},
	{"nome": "Linha Prisma", "vitrine": "Prisma", "desc_cores": "verde, azul e amarelo", "cor": Color(0.2, 0.8, 0.4), "cores": [Color(0.2, 0.8, 0.4), Color(0.2, 0.5, 1.0), Color(1.0, 0.86, 0.1)], "carretilha": 4, "resistencia": 1.1, "corte": 1.1, "peso": 1.1, "grossura": 1.1},
	# D-181: linhas da lojinha (números do jogo): uma que corta mais e protege
	# menos, outra que protege mais e corta menos
	{"nome": "Linha Navalha", "vitrine": "Navalha", "desc_cores": "prata e preto", "cor": Color(0.8, 0.82, 0.85), "cores": [Color(0.8, 0.82, 0.85), Color(0.1, 0.1, 0.1)], "carretilha": 3, "resistencia": 0.9, "corte": 1.4, "peso": 1.0, "grossura": 0.9},
	{"nome": "Linha Escudo", "vitrine": "Escudo", "desc_cores": "azul-marinho e dourado", "cor": Color(0.1, 0.15, 0.45), "cores": [Color(0.1, 0.15, 0.45), Color(0.95, 0.75, 0.2)], "carretilha": 4, "resistencia": 1.6, "corte": 0.9, "peso": 1.4, "grossura": 1.4},
	# D-333: linhas de raridade alta. Só a cor muda: os números são os da
	# Linha 10 (a física é a mesma de uma linha comum). "raro": os bots não
	# sobem com elas (a escolha da linha deles não muda).
	{"nome": "Linha Ouro", "vitrine": "Ouro", "desc_cores": "dourado e branco", "cor": Color(1.0, 0.78, 0.2), "cores": [Color(1.0, 0.78, 0.2), Color(0.97, 0.97, 0.95)], "carretilha": 2, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0, "raro": true},
	{"nome": "Linha Fogo Vivo", "vitrine": "Fogo Vivo", "desc_cores": "vermelho, laranja e amarelo", "cor": Color(1.0, 0.35, 0.1), "cores": [Color(0.95, 0.12, 0.08), Color(1.0, 0.55, 0.1), Color(1.0, 0.86, 0.1)], "carretilha": 3, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0, "raro": true},
	{"nome": "Linha Aurora Boreal", "vitrine": "Aurora Boreal", "desc_cores": "turquesa, roxo e dourado", "cor": Color(0.3, 1.0, 0.86), "cores": [Color(0.3, 1.0, 0.86), Color(0.6, 0.3, 1.0), Color(1.0, 0.8, 0.25)], "carretilha": 4, "resistencia": 1.0, "corte": 1.0, "peso": 1.0, "grossura": 1.0, "raro": true},
]


## D-181: rabiolas da lojinha (as fitinhas da sua pipa). A 0 usa as cores da
## própria pipa.
const RABIOLAS := [
	{"nome": "Da pipa", "cores": [], "preco": 0},
	{"nome": "Branca", "cores": [Color(0.97, 0.97, 0.95)], "preco": 0},
	{"nome": "Arco-íris", "cores": [Color(0.9, 0.1, 0.1), Color(1.0, 0.55, 0.1), Color(1.0, 0.86, 0.1), Color(0.2, 0.8, 0.3), Color(0.2, 0.5, 1.0), Color(0.55, 0.2, 0.9)], "preco": 50},
	{"nome": "Brasil", "cores": [Color(0.1, 0.65, 0.25), Color(1.0, 0.86, 0.1)], "preco": 50},
	{"nome": "Fogo", "cores": [Color(0.9, 0.1, 0.05), Color(1.0, 0.5, 0.05), Color(1.0, 0.85, 0.1)], "preco": 80},
	{"nome": "Noite", "cores": [Color(0.08, 0.08, 0.1), Color(0.75, 0.78, 0.82)], "preco": 80},
	{"nome": "Neon", "cores": [Color(0.6, 1.0, 0.1), Color(1.0, 0.2, 0.7), Color(0.1, 0.9, 1.0)], "preco": 100},
	# D-214: fitas de plástico neon, como nos vídeos do Lucas
	{"nome": "Neon Verde", "cores": [Color(0.45, 1.0, 0.05), Color(0.7, 1.0, 0.2)], "preco": 60},
	{"nome": "Neon Rosa", "cores": [Color(1.0, 0.12, 0.6), Color(1.0, 0.4, 0.8)], "preco": 60},
	{"nome": "Neon Amarela", "cores": [Color(1.0, 0.95, 0.05), Color(0.85, 1.0, 0.1)], "preco": 60},
	{"nome": "Neon Mix", "cores": [Color(0.45, 1.0, 0.05), Color(1.0, 0.12, 0.6), Color(1.0, 0.95, 0.05)], "preco": 100},
	# D-216: rabiola de fita larga contínua, torcendo (como no vídeo do Lucas)
	{"nome": "Fita Preta", "cores": [Color(0.05, 0.05, 0.06)], "preco": 80, "fita": true},
	{"nome": "Fita Neon", "cores": [Color(0.45, 1.0, 0.05), Color(1.0, 0.12, 0.6)], "preco": 100, "fita": true},
	# D-333: rabiolas de raridade alta (a Arco-Íris Real só pegando no céu)
	{"nome": "Fita Ouro", "cores": [Color(1.0, 0.78, 0.2), Color(0.97, 0.97, 0.95)], "preco": 300, "fita": true},
	{"nome": "Fita Brasa", "cores": [Color(0.95, 0.12, 0.08), Color(1.0, 0.55, 0.1), Color(1.0, 0.86, 0.1)], "preco": 800, "fita": true},
	{"nome": "Fita Arco-Íris Real", "cores": [Color(0.9, 0.1, 0.1), Color(1.0, 0.55, 0.1), Color(1.0, 0.86, 0.1), Color(0.2, 0.8, 0.3), Color(0.2, 0.5, 1.0), Color(0.55, 0.2, 0.9)], "preco": 0, "fita": true, "so_no_ceu": true},
]
