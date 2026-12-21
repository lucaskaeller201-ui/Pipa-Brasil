extends "res://tests/test_case.gd"
## D-296 e D-297: a tela da partida no jeito da tela inicial (painéis
## grafite inclinados, a carretilha de verdade no canto) e os efeitos de
## enfeite: o estouro do corte e o rastro de luz da sua pipa. Os efeitos só
## leem posições; a simulação não muda.

const Efeitos := preload("res://game/world/efeitos.gd")
const Visual := preload("res://game/ui/visual.gd")
const Anime := preload("res://game/world/anime.gd")


func test_estouro_aparece_e_some() -> void:
	var fx: Node3D = Efeitos.new()
	tree.root.add_child(fx)
	fx.call("estouro", Vector3(0, 30, 0), Color(1, 0.45, 0.1))
	assert_eq(int(fx.call("n_estouros")), 1, "um estouro")
	var e := fx.find_child("Estouro", true, false) as Node3D
	assert_not_null(e, "o nó do estouro")
	var total := 0
	for c in e.get_children():
		var p := c as CPUParticles3D
		assert_true(p.one_shot and p.emitting, "%s dispara uma vez" % p.name)
		total += p.amount
	assert_true(total <= 80, "leve (%d partículas)" % total)
	assert_not_null(e.find_child("Papel", false, false), "papelzinhos da pipa cortada")
	fx.call("estouro", Vector3.INF, Color.WHITE)
	assert_eq(int(fx.call("n_estouros")), 1, "sem posição: nada")
	for k in 6:
		fx.call("estouro", Vector3(k, 30, 0), Color.WHITE, false)
	assert_eq(int(fx.call("n_estouros")), 4, "no máximo 4 ao mesmo tempo")
	fx.free()


func test_rastro_acende_correndo_e_apaga_parado() -> void:
	var fx: Node3D = Efeitos.new()
	tree.root.add_child(fx)
	var cam := Vector3(0, 2, 0)
	var dt := 1.0 / 60.0
	# pipa parada no alto: sem rastro
	for k in 30:
		fx.call("atualizar", Vector3(0, 40, 30), cam, dt)
	assert_eq(float(fx.call("forca_rastro")), 0.0, "parada: sem rastro")
	# correndo a 15 m/s de lado: acende
	for k in 30:
		fx.call("atualizar", Vector3(k * 15.0 * dt, 40, 30), cam, dt)
	assert_true(float(fx.call("forca_rastro")) > 0.5, "correndo: rastro aceso (%.2f)" % float(fx.call("forca_rastro")))
	var r := fx.find_child("Rastro", true, false) as MeshInstance3D
	assert_true(r.visible, "o rastro aparece")
	assert_true(r.mesh.get_surface_count() == 1, "um desenho só")
	# a pipa sai do ar (cortada / na mão): apaga
	for k in 120:
		fx.call("atualizar", Vector3.INF, cam, dt)
	assert_false(r.visible, "sem pipa: sem rastro")
	fx.free()


func test_painel_do_hud_desenha() -> void:
	# o painel inclinado (D-296) desenha sem erro num Control qualquer
	var c := Control.new()
	tree.root.add_child(c)
	c.draw.connect(func() -> void:
		Visual.painel(c, Rect2(10, 10, 200, 50))
		Visual.painel(c, Rect2(10, 70, 200, 50), Visual.LARANJA, true, 0.5, 12.0))
	c.queue_redraw()
	assert_true(Visual.LARANJA.r > 0.9 and Visual.LARANJA.b < 0.3, "laranja da tela inicial")
	c.free()


func test_estouro_no_corte_da_partida() -> void:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	raiz.call("_estouro_em", Vector3(5, 35, 20), {"vitima": -1})
	var fx: Node3D = raiz.get("_efeitos")
	assert_not_null(fx, "os efeitos ficam na partida")
	assert_eq(int(fx.call("n_estouros")), 1, "estourou no corte")
	raiz.free()


## D-299: sem o rastro de luz atrás da sua pipa (pedido do Lucas); as
## partículas usam o shader de fogo (sem quadradinhos).
func test_sem_rastro_e_fogo_no_shader_d299() -> void:
	var raiz := (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(raiz)
	assert_false(bool(raiz.get("RASTRO_PIPA")), "rastro desligado")
	raiz.call("_garantir_efeitos")
	var fx: Node3D = raiz.get("_efeitos")
	for k in 40:
		raiz.call("_efeitos_por_quadro", raiz.get("modo").you(), 1.0 / 60.0)
	assert_eq(float(fx.call("forca_rastro")), 0.0, "sem rastro na partida")
	raiz.free()
	var aura: Node3D = Anime.aura("fogo")
	var chamas := aura.find_child("Chamas", false, false) as CPUParticles3D
	var m := (chamas.mesh as QuadMesh).material as ShaderMaterial
	assert_not_null(m, "chama no shader")
	assert_eq(int(m.get_shader_parameter("forma")), 0, "forma de chama")
	assert_true(chamas.anim_offset_max > 0.0, "cada chama com sua semente")
	for n in aura.get_children():
		assert_true((n as CPUParticles3D).mesh.surface_get_material(0) is ShaderMaterial or ((n as CPUParticles3D).mesh as PrimitiveMesh).material is ShaderMaterial, "%s no shader" % n.name)
	aura.free()
