class_name YsmerelLayout
extends RefCounted
## As medidas de Ysmerel: onde fica cada lugar, o rio, as poças, a ponte e o cais. O gerador do terreno esculpe por
## elas e o mapa põe a água, as paredes invisíveis e as luzes nos mesmos lugares.

const CITY := Vector2(0, -168)
const CROWN := Vector2(0, -226)
const GARDENS := Vector2(-150, -150)
const TERRACE := Vector2(150, -150)
const MEADOW := Vector2(-150, -285)
const LAKE := Vector2(150, -285)
const ARRIVAL := Vector2(0, 334)
const OUTPOST := Vector2(0, 150)
const CAMP := Vector2(-190, 215)
const PITCH := Vector2(190, 220)
const BOG := Vector2(120, 100)
const GLADE := Vector2(285, 95)
const WATCH := Vector2(-110, 108)
const GATE := Vector2(-285, 96)
const RIVER: PackedVector2Array = [
	Vector2(-392, 4), Vector2(-300, 26), Vector2(-216, 38), Vector2(-140, 20), Vector2(-66, 30), Vector2(0, 24), Vector2(66, 16), Vector2(146, 34), Vector2(222, 22), Vector2(304, 28), Vector2(392, 2),
]
const RIVER_HALF_WIDTH := 8.0
const RIVER_LEVEL := 0.0
## x, z, raio, nível da água.
const POOLS: Array[Vector4] = [
	Vector4(157, -296, 25, 7.9), Vector4(104, 88, 7, -0.55), Vector4(136, 114, 8, -0.55), Vector4(138, 84, 5, -0.55), Vector4(98, 120, 5, -0.55),
]
const BED := 1.3
## A ponte: meia largura e meio comprimento do trecho em que o leito não é escavado.
const BRIDGE := Vector2(0, 24)
const BRIDGE_HALF := Vector2(3.0, 19.0)
## O cais do lago: de onde sai, onde termina e a altura das tábuas.
const PIER: Array[Vector2] = [Vector2(147.4, -267.6), Vector2(151.3, -280.2)]
const PIER_TOP := 8.62
## A divisa entre a manhã e a noite acompanha o rio.
const DAWN_LINE := 24.0


static func is_north(point: Vector2) -> bool:
	return point.y < DAWN_LINE


static func river_distance(point: Vector2) -> float:
	var nearest := INF
	for i in RIVER.size() - 1:
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, RIVER[i], RIVER[i + 1])))
	return nearest
