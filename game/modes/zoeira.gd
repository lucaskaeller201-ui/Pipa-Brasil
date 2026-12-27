extends RefCounted
## D-337: a ZOEIRA do relô. Frases curtas de pipeiro (do jeito que o Lucas
## falou), em três grupos:
##   CORTOU: quem cortou manda (bot ou você);
##   AVOOU: quem avoou manda (as desculpas clássicas);
##   PROVOCA: qualquer hora (chamar para o relô, zoar).
## Os bots mandam sozinhos, com sentido (cortou → CORTOU; avoou → AVOOU), não
## toda vez, e com um tempinho (como gente digitando). Você manda tocando no
## botão do chat: as mesmas frases, prontas para tocar.
## (Combate só no jogo: nada de material de corte de verdade nas frases.)

const CORTOU := [
	"Bota outra, patinho, que essa já foi pra xepa!",
	"Vai buscar no morro de trás que o vento levou!",
	"Essa aí nem viu de onde veio o corte, só sentiu o vácuo.",
	"Mandou busca e voltou de mão abanando.",
	"Pode enrolar a linha na lata que hoje o céu é meu.",
	"Mais um pato abatido com sucesso, manda o próximo!",
	"Relooooo!",
	"Caiu fedendo!",
	"Muito fraco!",
	"Vai, garoto, bota outra!",
	"Cria de morro não perde relô.",
	"Só chora quem voa!",
]
const AVOOU := [
	"Não tomou relô não, a linha que estourou sozinha!",
	"Ali não valeu, pegou bem na falha da linha!",
	"Minha linha tava velha, dei mole.",
	"O vento virou bem na hora que eu ia descarregar.",
	"A rabiola embolou no estirante, senão você já era.",
	"Deixei cortar porque já estava na hora de ir embora mesmo.",
	"Nem encostou, foi o vento!",
	"Só bateu, não cortou não!",
]
const PROVOCA := [
	"Vem pro relô, mané!",
	"Vai, garoto!",
	"Bota a pipa no alto se tiver coragem!",
	"Hoje tem relô!",
	"Tá com medo de subir?",
	"Ninguém segura essa pipa hoje.",
]
## resposta de um bot quando você provoca
const RESPONDE := [
	"Sobe aí que eu te mostro!",
	"Fala menos e bota no alto!",
	"Já vou te mandar pra xepa.",
	"Tá falando muito pra quem nem subiu.",
	"Segura o relô então, mané!",
]

const CHANCE_CORTOU := 0.5      ## o bot que cortou fala
const CHANCE_AVOOU := 0.4       ## o bot que avoou se desculpa
const CHANCE_RESPONDE := 0.5    ## um bot responde a sua provocação
const ESPERA_FALA := 6.0        ## s: o mesmo bot não fala de novo antes disso
const DIGITANDO := Vector2(0.8, 2.2)   ## s até a frase aparecer


static func sortear(lista: Array, rng: RandomNumberGenerator) -> String:
	return String(lista[rng.randi() % lista.size()])
