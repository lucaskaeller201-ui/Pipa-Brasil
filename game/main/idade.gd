extends RefCounted
## D-362: a faixa de idade de quem joga, para o que depende dela (compras com
## dinheiro de verdade, anúncios).
##
## O ECA Digital (Lei 15.211/2025, em vigor desde 17/03/2026) veda a
## autodeclaração ("quantos anos você tem?") como verificação de idade e põe
## as lojas (Google Play e App Store) para entregar aos apps um "sinal de
## idade" por uma interface própria. Por isso o jogo não pergunta a idade:
## enquanto não houver o sinal da loja (hoje: sempre), a faixa é
## "desconhecida" e o jogo fica no modo para todas as idades: sem compra com
## dinheiro, sem anúncio, chat só de frases prontas.
##
## Quando entrar o plugin do sinal de idade da loja (junto com as compras),
## ele é registrado com `definir_pela_loja(faixa)`.

const DESCONHECIDA := "desconhecida"
const CRIANCA := "crianca"          ## menos de 12 anos
const ADOLESCENTE := "adolescente"  ## 12 a 17 anos
const ADULTO := "adulto"            ## 18 anos ou mais
const FAIXAS := [DESCONHECIDA, CRIANCA, ADOLESCENTE, ADULTO]

static var _faixa := DESCONHECIDA


## A faixa atual. Só muda pelo sinal da loja.
static func faixa() -> String:
	return _faixa


## Chamado pelo plugin da loja (Google Play Age Signals / Apple Declared Age
## Range) quando ele existir. Faixa fora da lista vira "desconhecida".
static func definir_pela_loja(f: String) -> void:
	_faixa = f if FAIXAS.has(f) else DESCONHECIDA


## Compra com dinheiro de verdade: só para adulto confirmado pela loja.
static func pode_compra_real() -> bool:
	return _faixa == ADULTO


## Anúncio (mesmo o opcional que dá moedas): também só com adulto confirmado.
static func pode_anuncio() -> bool:
	return _faixa == ADULTO


## O texto para o cartão de Ajustes > Conta.
static func texto() -> String:
	match _faixa:
		ADULTO:
			return "Confirmada pela loja: 18 anos ou mais."
		ADOLESCENTE:
			return "Confirmada pela loja: 12 a 17 anos. Sem compras com dinheiro e sem anúncios."
		CRIANCA:
			return "Confirmada pela loja: menos de 12 anos. Sem compras com dinheiro e sem anúncios."
	return "O jogo não pergunta a sua idade: quem confirma é a loja (Play Store ou App Store). Até lá ele fica no modo para todas as idades: sem compras com dinheiro e sem anúncios."

