extends "res://tests/test_case.gd"
## D-259: nenhuma casa (corpo alto) em cima de rua, em nenhum mapa. Na Praia a
## avenida da orla passava por cima das lajes de pipeiro de (±30, -20): a casa
## roxa ficava no meio da rua, com os carros atravessando.
const Bairro := preload("res://game/world/bairro.gd")


func test_nenhuma_casa_no_meio_da_rua() -> void:
	for mapa in ["praia", "bairro", "morro", "campo"]:
		var raiz := Node3D.new()
		Bairro.criar(raiz, Bairro.LAJES.size(), 7, mapa)
		var n := 0
		for c in Bairro.obstaculos.caixas:
			var mn: Vector3 = c[0]
			var mx: Vector3 = c[1]
			if mx.y - mn.y < 2.0:
				continue
			for r in Bairro._ruas:
				var rr: Vector4 = r
				if mx.x > rr.x and mn.x < rr.y and mx.z > rr.z and mn.z < rr.w:
					n += 1
		print("      [%s] casas em cima da rua: %d" % [mapa, n])
		assert_eq(n, 0, "%s: nenhuma casa no meio da rua" % mapa)
		raiz.free()
