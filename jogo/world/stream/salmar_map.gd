## Mapa da costa de Salmar (Cap. 6) para a Cartography.
## Diferenças com o mapa antigo (ano 2): o farol estava apagado; a vila era
## menor; a casa de Mara não existia.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const S := preload("res://world/stream/salmar.gd")

const REGIAO := "salmar"
const COLS := 64
const ROWS := 36
const WORLD_RECT := Rect2(372, -190, 158, 84)
const TITULO := "Costa de Salmar — ano 16"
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
	L.append(_e(&"mar", "O mar", &"agua", rect(Rect2(372, -190, 158, 24)), cell(390, -184), true, 2))
	L.append(_e(&"vila", "Salmar", &"povoado", rect(Rect2(432, -146, 26, 28)), cell(430, -116), true))
	L.append(_e(&"praia", "A praia", &"campo", rect(Rect2(430, -166, 60, 6)), cell(440, -170), true))
	var far := _e(&"farol", "O farol de Salmar", &"ponto", rect(Rect2(Gen.FAROL - Vector2(3, 3), Vector2(6, 6))), cell(Gen.FAROL.x - 6, Gen.FAROL.y - 6), true)
	far.antigo_nome = "Farol apagado"
	L.append(far)
	L.append(_e(&"casa_mara", "A casa de Mara", &"abrigo", rect(Rect2(S.MARA_HOUSE - Vector2(3, 3), Vector2(6, 6))), cell(S.MARA_HOUSE.x - 4, S.MARA_HOUSE.y + 5), false))
	# Cap. 7: a estrada antiga, a que eles desenharam no ano 2 (termina no mar)
	var est := PackedVector2Array()
	var x := Gen.OLD_ROAD_X0
	while x < Gen.OLD_ROAD_X1:
		for c in line(Vector2(x, Gen.old_road_z(x)), Vector2(x + 4.0, Gen.old_road_z(x + 4.0))):
			if not est.has(c):
				est.append(c)
		x += 4.0
	var ea := _e(&"estrada_antiga", "A estrada antiga", &"estrada", est, cell(Gen.OLD_ROAD_X0, Gen.old_road_z(Gen.OLD_ROAD_X0) - 6.0), true)
	L.append(ea)
	return L
