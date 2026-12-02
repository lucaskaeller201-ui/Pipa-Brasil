class_name Terreno
extends RefCounted
## D-152: chão que não é reto (o morro em declive). Uma grade de alturas
## (células de `passo` m) lida com interpolação bilinear; fora da grade vale a
## altura da beira mais perto. GDScript puro, sem nós. Sem terreno
## (SimWorld.terreno = null) o chão continua em y = 0, como sempre.

var origem := Vector2.ZERO     ## canto (x mínimo, z mínimo) da grade
var passo := 4.0               ## m entre pontos
var nx := 0
var nz := 0
var alturas := PackedFloat32Array()   ## nz linhas de nx pontos
## D-166: a maior altura da grade (ponto acima dela não precisa consultar o
## terreno: o resultado é o mesmo e poupa a conta em cada subpasso)
var mais_alto := INF


## Monta a grade amostrando `altura(x, z) -> y` de `mn` até `mx`.
static func de_funcao(altura: Callable, mn: Vector2, mx: Vector2, passo_m := 4.0) -> Terreno:
	var t := Terreno.new()
	t.origem = mn
	t.passo = passo_m
	t.nx = int(ceil((mx.x - mn.x) / passo_m)) + 1
	t.nz = int(ceil((mx.y - mn.y) / passo_m)) + 1
	t.alturas.resize(t.nx * t.nz)
	for j in t.nz:
		for i in t.nx:
			t.alturas[j * t.nx + i] = float(altura.call(mn.x + i * passo_m, mn.y + j * passo_m))
	t.mais_alto = -INF
	for a in t.alturas:
		t.mais_alto = maxf(t.mais_alto, a)
	return t


func altura(x: float, z: float) -> float:
	var fx := clampf((x - origem.x) / passo, 0.0, float(nx - 1) - 0.0001)
	var fz := clampf((z - origem.y) / passo, 0.0, float(nz - 1) - 0.0001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var k := j * nx + i
	var a := lerpf(alturas[k], alturas[k + 1], u)
	var b := lerpf(alturas[k + nx], alturas[k + nx + 1], u)
	return lerpf(a, b, v)


## Normal do chão (para empurrar a pipa para fora da encosta).
func normal(x: float, z: float) -> Vector3:
	var e := passo * 0.5
	var dx := altura(x + e, z) - altura(x - e, z)
	var dz := altura(x, z + e) - altura(x, z - e)
	return Vector3(-dx, 2.0 * e, -dz).normalized()
