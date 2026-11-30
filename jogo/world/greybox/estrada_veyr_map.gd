## Mapa da Estrada de Veyr (ao sul da ravina, antes dos Campos), para a Cartography.
## No mapa antigo (ano 2) a estrada era só uma linha até a ponte; o acampamento,
## a torre caída e a defesa da ponte são da guerra.
extends RefCounted

const EV := preload("res://world/greybox/estrada_veyr.gd")

const REGIAO := "estrada_veyr"
const COLS := 40
const ROWS := 44
const WORLD_RECT := Rect2(-56, 36, 112, 380)
const TITULO := "Estrada de Veyr — ano 16"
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

func _pt(id: StringName, nome: String, tipo: StringName, p: Vector2, antigo := false) -> MapEntry:
	return _e(id, nome, tipo, rect(Rect2(p - Vector2(3, 3), Vector2(6, 6))), cell(p.x + 4, p.y), antigo)

func entries() -> Array[MapEntry]:
	var L: Array[MapEntry] = []
	var road := PackedVector2Array()
	var z := 44.0
	while z < EV.SLIDE_Z:
		var c := cell(EV.road_x(z), z)
		if not road.has(c):
			road.append(c)
		z += 2.0
	L.append(_e(&"estrada_veyr", "Estrada de Veyr", &"estrada", road, cell(EV.road_x(330.0) + 6, 330.0), true, 1))
	L.append(_e(&"ravina", "A ravina", &"passagem", rect(Rect2(-48, 37, 96, 6)), cell(10, 40), false))
	L.append(_pt(&"carroca_tombada", "A carroça tombada", &"ruina", Vector2(EV.road_x(EV.CARROCA_Z) + 3.0, EV.CARROCA_Z)))
	L.append(_pt(&"acampamento", "O acampamento", &"abrigo", EV.camp()))
	L.append(_pt(&"mirante", "O mirante", &"colina", EV.mirante()))
	L.append(_pt(&"torre_caida", "A torre caída", &"ruina", EV.ruina()))
	L.append(_pt(&"defesa", "A defesa da ponte", &"cemiterio", Vector2(EV.road_x(EV.DEFESA_Z), EV.DEFESA_Z)))
	return L
