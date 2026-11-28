## Mapa da Catedral de Halven (Cap. 5) para a Cartography.
## Diferenças com o mapa antigo (ano 2): a catedral não existia (foi construída
## na expansão da cruzada); a baixada era um campo seco.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const H := preload("res://world/stream/halven.gd")

const REGIAO := "halven"
const COLS := 48
const ROWS := 52
const WORLD_RECT := Rect2(430, -96, 40, 50)
const TITULO := "Catedral de Halven — ano 16"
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
	var nave := _e(&"nave", "Catedral de Halven", &"ruina", rect(Gen.HALVEN), cell(433, Gen.HALVEN.end.y + 2), false)
	L.append(nave)
	var agua := _e(&"agua_nave", "A nave alagada", &"agua", rect(Gen.HALVEN.grow(-2.0)), cell(443, -66), true)
	agua.antigo_tipo = &"campo"
	agua.antigo_nome = "Campo seco"
	L.append(agua)
	L.append(_e(&"altar", "O altar", &"ponto", rect(Rect2(H.ALTAR - Vector2(3, 2), Vector2(6, 3))), cell(H.ALTAR.x - 4, H.ALTAR.y - 4), false))
	L.append(_e(&"sala_lateral", "A sala lateral", &"abrigo", rect(H.SIDE_ROOM), cell(H.SIDE_ROOM.position.x - 2, H.SIDE_ROOM.end.y + 2), false))
	return L
