extends RefCounted
## D-342: as skins animadas das pipas raras (como as skins com efeito dos
## jogos de tiro): cada pipa Lendária, Ultimate e Ultra Lendária tem a sua
## animação no desenho (raio, fogo, holográfico, piscando, faíscas, o desenho
## ondulando). Só aparência: a física é a mesma (D-332).

const RAIO := 1
const FOGO := 2
const HOLO := 4
const PULSO := 8
const FAISCAS := 16
const ONDA := 32

## A de cada pipa, pelo nome (o que combina com o desenho dela).
const POR_NOME := {
	# Lendárias
	"Laminada Prata 60": HOLO,
	"Cristal 55": FAISCAS | HOLO,
	"Caveira em Chamas": FOGO | PULSO,
	"Serpente Neon": PULSO | ONDA,
	"Olho Cósmico": PULSO | FAISCAS,
	"Coroa Cromada": HOLO | FAISCAS,
	"Leão Coroado": PULSO | ONDA,
	"Águia Coroada": RAIO,
	"Dragão Verde": FOGO | ONDA,
	"Penas Arco-Íris": HOLO | ONDA,
	# Ultimate
	"Laminada Ouro 70": HOLO | FAISCAS,
	"Fênix de Fogo": FOGO | ONDA | PULSO,
	"Águia Dourada": RAIO | PULSO,
	"Máscara Dourada": PULSO | HOLO,
	# Ultra Lendária
	"Dragão Dourado": FOGO | ONDA | RAIO,
	"Leão de Ouro": PULSO | ONDA | FAISCAS,
	"Taça de Ouro 1,2 m": HOLO | FAISCAS | PULSO,
}

## Cor do raio pela raridade (Lendária, Ultimate, Ultra)
const COR_RAIO := Color(0.62, 0.86, 1.0)


static func efeitos_de(estilo: Dictionary) -> int:
	if estilo.is_empty():
		return 0
	var nome := String(estilo.get("nome", ""))
	if POR_NOME.has(nome):
		return int(POR_NOME[nome])
	if bool(estilo.get("exclusiva", false)):
		return HOLO | FAISCAS
	return 0
