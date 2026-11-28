## Mapa de Lúmen (Cap. 3) para a Cartography, dentro das muralhas.
## Diferenças com o mapa antigo de Aren e Mara (ano 2):
##   - a muralha é nova e maior (a velha cercava menos da metade);
##   - o porto cresceu (era um cais só);
##   - a oficina e o arquivo não existiam; a casa antiga é a mesma.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const City := preload("res://world/stream/lumen_city.gd")

const REGIAO := "lumen"
const COLS := 64
const ROWS := 44
const WORLD_RECT := Rect2(298, -96, 64, 88)
const TITULO := "Lúmen — ano 16"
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
		var c := cell(a.lerp(b, float(i) / n).x, a.lerp(b, float(i) / n).y)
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

func _place(id: String) -> Vector2:
	for pl in City.places():
		if pl.id == id:
			return pl.p
	return Vector2.ZERO

func entries() -> Array[MapEntry]:
	var L: Array[MapEntry] = []
	var wall := _e(&"muralha", "Muralha de Lúmen", &"muralha", rect(Rect2(Gen.LUMEN_X - 1, Gen.NORTH_Z, 2, Gen.Z0 - Gen.NORTH_Z)), cell(Gen.LUMEN_X + 1, -90), true, 2)
	wall.antigo_nome = "Muralha velha"
	L.append(wall)
	L.append(_e(&"rio", "Rio Arken", &"agua", rect(Rect2(298, -11, 64, 3)), cell(330, -9), true, 2))
	var g := City.gate_z()
	L.append(_e(&"cidade", "Rua do Portão", &"estrada", line(Vector2(Gen.LUMEN_X, g), Vector2(346, g)), cell(304, g - 4), true))
	L.append(_e(&"rua_porto", "Rua do Porto", &"estrada", line(Vector2(325, g - 24), Vector2(325, City.QUAY_Z - 1)), cell(327, g - 22), false))
	var casa := _place("casa_antiga")
	L.append(_e(&"casa_antiga", "A casa antiga", &"povoado", rect(Rect2(casa - Vector2(6, 4), Vector2(11, 8))), cell(casa.x - 6, casa.y - 6), true))
	var of := _place("oficina")
	L.append(_e(&"oficina", "A oficina", &"ponto", rect(Rect2(of - Vector2(3, 0), Vector2(6, 5))), cell(of.x - 4, of.y + 6), false))
	var ar := _place("arquivo")
	L.append(_e(&"arquivo", "Arquivo de Lúmen", &"ruina", rect(Rect2(ar - Vector2(3, 5), Vector2(7, 11))), cell(ar.x - 6, ar.y - 8), false))
	var po := _place("porto")
	var porto := _e(&"porto", "O porto", &"ponte", rect(Rect2(po.x - 14, po.y - 9, 28, 7)), cell(po.x - 12, po.y - 11), true)
	porto.antigo_nome = "O cais"
	L.append(porto)
	return L
