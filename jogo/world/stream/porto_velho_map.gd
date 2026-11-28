## Mapa de Porto Velho (Cap. 4) para a Cartography: da passagem do rio no
## morro a leste de Lúmen até a barricada e a passagem alagada.
## Diferenças com o mapa antigo de Aren e Mara (ano 2):
##   - os armazéns eram do porto, não do exército;
##   - o memorial e a barricada não existiam;
##   - a passagem costeira era seca.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const Porto := preload("res://world/stream/porto_velho.gd")

const REGIAO := "porto_velho"
const COLS := 80
const ROWS := 30
const WORLD_RECT := Rect2(356, -66, 170, 60)
const TITULO := "Porto Velho — ano 16"
const ANTIGO_TITULO := "Mapa de Aren e Mara — ano 2"

func cell(x: float, z: float) -> Vector2:
	var u := (Vector2(x, z) - WORLD_RECT.position) / WORLD_RECT.size
	return Vector2(clampi(int(u.x * COLS), 0, COLS - 1), clampi(int(u.y * ROWS), 0, ROWS - 1))

func rect(r: Rect2) -> PackedVector2Array:
	var a := cell(r.position.x, r.position.y)
	var b := cell(r.end.x - 0.01, r.end.y - 0.01)
	var out := PackedVector2Array()
	for y in range(int(a.y), int(b.y) + 1):
		for x in range(int(a.x), int(b.x) + 1):
			out.append(Vector2(x, y))
	return out

func line(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var seen := {}
	var n := int(a.distance_to(b) / 0.5) + 1
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		var c := cell(q.x, q.y)
		if not seen.has(c):
			seen[c] = true
			out.append(c)
	return out

func _e(id: StringName, nome: String, tipo: StringName, cells: PackedVector2Array, label: Vector2, antigo := false, nivel := 0) -> MapEntry:
	var e := MapEntry.new()
	e.id = id
	e.nome = nome
	e.tipo = tipo
	e.celulas = cells
	e.rotulo = label
	e.no_mapa_antigo = antigo
	e.conhecimento = nivel
	if nivel > 0:
		e.fonte = &"explorado"
	return e

func entries() -> Array[MapEntry]:
	var L: Array[MapEntry] = []
	L.append(_e(&"rio", "Rio Arken", &"agua", rect(Rect2(356, -11, 170, 4)), cell(364, -8), true, 2))
	L.append(_e(&"trilha_rio", "Trilha do rio", &"estrada", line(Vector2(356, Gen.PORTO_ROAD_Z), Vector2(Gen.BARRICADE_X - 1, Gen.PORTO_ROAD_Z)), cell(370, -19), true))
	var arm := _e(&"armazens", "Os armazéns", &"ruina", rect(Rect2(416, -30, 66, 8)), cell(430, -34), true)
	arm.antigo_nome = "Armazéns do porto"
	L.append(arm)
	L.append(_e(&"cais_velho", "O cais de Porto Velho", &"ponte", rect(Rect2(412, -14, 74, 2)), cell(440, -16), true))
	L.append(_e(&"barricada", "A barricada", &"ruina", rect(Rect2(Gen.BARRICADE_X - 1, -23, 2, 11)), cell(Gen.BARRICADE_X - 8, -25), false))
	var alag := _e(&"passagem", "Passagem alagada", &"agua", rect(Rect2(Gen.BARRICADE_X + 4, -23, 28, 12)), cell(Gen.BARRICADE_X + 4, -26), true)
	alag.antigo_tipo = &"estrada"
	alag.antigo_nome = "Passagem costeira"
	L.append(alag)
	L.append(_e(&"memorial", "O memorial", &"cemiterio", rect(Rect2(410, -40, 8, 8)), cell(404, -43), false))
	L.append(_e(&"tuneis", "Túneis do armazém velho", &"passagem", line(Vector2(476, -30), Vector2(476, -50)), cell(478, -46), false))
	return L
