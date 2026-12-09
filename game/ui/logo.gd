extends Control
## Logo PIPA BRASIL (D-222): o nome com letras de pincel, a coroa e as
## pinceladas verde, amarela e azul, recortado da imagem que o Lucas fez com
## IA; embaixo, o slogan pedido por ele. Usado no lobby e na tela de
## carregamento. (Antes, D-095: letras desenhadas pelo jogo.)

const Visual := preload("res://game/ui/visual.gd")
const IMAGEM := preload("res://game/ui/logo_pipa_brasil.png")
const SLOGAN := "Solte, combata, apare, viva essa emoção!"
const LARGURA := 480.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(LARGURA + 40.0, 290.0)
	size = custom_minimum_size


func _draw() -> void:
	var ts := IMAGEM.get_size()
	var alto := LARGURA * ts.y / ts.x
	draw_texture_rect(IMAGEM, Rect2(Vector2(10.0, 0.0), Vector2(LARGURA, alto)), false)
	var f := Visual.fonte(800)
	draw_set_transform(Vector2(44.0, alto + 22.0), -0.04, Vector2.ONE)
	draw_string_outline(f, Vector2.ZERO, SLOGAN, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 9, Color(0.02, 0.02, 0.05))
	draw_string(f, Vector2.ZERO, SLOGAN, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Visual.BRANCO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
