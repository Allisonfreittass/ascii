## Mapa da Estrada das Cinzas (Cap. 2) até as muralhas de Lúmen, para a
## Cartography. Mesma grade do gerador (world/stream/terrain_gen.gd).
## Diferenças com o mapa antigo de Aren e Mara (ano 2):
##   - o povoado de Cardo virou ruínas;
##   - a mina de ferro está inundada;
##   - o posto da cruzada e o cemitério não existiam;
##   - as muralhas de Lúmen são novas (a cidade cresceu).
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")

const REGIAO := "estrada_cinzas"
const COLS := 96
const ROWS := 34
const WORLD_RECT := Rect2(40, -100, 280, 93)
const TITULO := "Estrada das Cinzas, até Lúmen — ano 16"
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

func road_cells(x0: float, x1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var seen := {}
	var x := x0
	while x <= x1:
		var c := cell(x, Gen.road_z(x))
		if not seen.has(c):
			seen[c] = true
			out.append(c)
		x += 1.0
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

func _lm(id: String) -> Vector2:
	for lm in Gen.LANDMARKS:
		if lm.id == id:
			return Gen.landmark_pos(lm)
	return Vector2.ZERO

func entries() -> Array[MapEntry]:
	var L: Array[MapEntry] = []
	# o rio e a estrada aparecem da margem; o resto se descobre andando
	L.append(_e(&"rio", "Rio Arken", &"agua", rect(Rect2(40, -9, 280, 3)), cell(46, -6.8), true, 2))
	var road := _e(&"estrada", "Estrada das Cinzas", &"estrada", road_cells(40, Gen.LUMEN_X), cell(60, Gen.road_z(60) + 4), true)
	road.antigo_nome = "Estrada de Lúmen"
	L.append(road)
	L.append(_e(&"serra", "Serra do Norte", &"mata", rect(Rect2(40, -100, 280, 6)), cell(150, -97), true))
	var p := _lm("posto")
	L.append(_e(&"posto", "Posto da Cruzada", &"ruina", rect(Rect2(p - Vector2(5, 5), Vector2(10, 10))), cell(p.x - 4, p.y - 7), false))
	var c := _lm("carroca")
	L.append(_e(&"carroca", "A carroça de Elian", &"abrigo", rect(Rect2(c - Vector2(2, 2), Vector2(4, 4))), cell(c.x - 4, c.y + 5), false))
	var ce := _lm("cemiterio")
	L.append(_e(&"cemiterio", "Cemitério da estrada", &"cemiterio", rect(Rect2(ce - Vector2(6, 4), Vector2(12, 9))), cell(ce.x - 6, ce.y - 7), false))
	var ru := _lm("ruinas_cardo")
	var cardo := _e(&"ruinas_cardo", "Ruínas de Cardo", &"ruina", rect(Rect2(ru - Vector2(9, 6), Vector2(18, 12))), cell(ru.x - 6, ru.y - 9), true)
	cardo.antigo_tipo = &"povoado"
	cardo.antigo_nome = "Cardo"
	L.append(cardo)
	var mi := _lm("mina")
	var mina := _e(&"mina", "Mina inundada", &"mina", rect(Rect2(mi - Vector2(4, 4), Vector2(8, 7))), cell(mi.x - 4, mi.y - 7), true)
	mina.antigo_nome = "Mina de ferro"
	L.append(mina)
	# Cena 2: a aldeia que não está no mapa antigo; o nome é o que Aren registrou
	var al := _lm("aldeia")
	var nome_al := "A aldeia"
	match str(NarrativeState.get_flag("cap2.aldeia", "")):
		"novo":
			nome_al = "Pouso"
		"dois":
			nome_al = "Pouso (Ardel)"
	L.append(_e(&"aldeia", nome_al, &"povoado", rect(Rect2(al - Vector2(8, 7), Vector2(16, 12))), cell(al.x - 8, al.y - 9), false))
	var ja := _lm("janelas")
	L.append(_e(&"janelas", "A casa das janelas acesas", &"abrigo", rect(Rect2(ja - Vector2(3, 2), Vector2(6, 4))), cell(ja.x - 6, ja.y - 5), true))
	var lumen := _e(&"lumen", "Lúmen", &"muralha", rect(Rect2(Gen.LUMEN_X - 1, Gen.NORTH_Z, 3, Gen.Z0 - Gen.NORTH_Z)), cell(Gen.LUMEN_X - 14, -40), true)
	lumen.antigo_nome = "Lúmen (muralha velha)"
	L.append(lumen)
	return L
