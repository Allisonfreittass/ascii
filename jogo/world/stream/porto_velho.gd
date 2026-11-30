## Porto Velho (roteiro, Cap. 4: Os que ficaram). Montado nos chunks, como o
## resto do mundo contínuo. Os armazéns do ano 10 (onde a unidade de Aren
## dormiu), o cais com barcos presos por correntes, guindastes, passarelas de
## madeira entre os armazéns (a arena de Seris, Chefe 2), a barricada que
## fecha a passagem costeira e o memorial feito com pedras da muralha velha.
## Colisão sempre na própria peça.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const WorldLabel := preload("res://world/props/world_label.gd")

const M_WALL := 11
const M_WOOD := 3
const M_DARK := 9
const M_CLOTH := 12
const M_STONE := 2
const M_METAL := 2

const QUAY_Z := -12.0
const WOOD := Color(0.36, 0.27, 0.18)
const IRON := Color(0.3, 0.3, 0.32)

## Armazéns: centro (x, z). A arena da luta fica entre eles.
static func warehouses() -> Array:
	return [Vector2(422, -26), Vector2(440, -26), Vector2(458, -26), Vector2(476, -26)]

## Os lugares (mapa e nomes na tela).
static func places() -> Array:
	return [
		{"id": "armazens", "nome": "Os armazéns", "p": Vector2(449, -21)},
		{"id": "cais_velho", "nome": "O cais de Porto Velho", "p": Vector2(445, -13.5)},
		{"id": "barricada", "nome": "A barricada", "p": Vector2(Gen.BARRICADE_X, -17)},
		{"id": "memorial", "nome": "O memorial", "p": Vector2(414, -36)},
	]

## Personagens: Seris e Tovan na barricada; moradores dos dois lados.
static func npcs() -> Array:
	var civ := {"material": 24, "elmo": "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false}
	var seris := civ.duplicate(true)
	seris["cores"] = {"WHITE": Color(0.3, 0.3, 0.34), "MAIL": Color(0.25, 0.24, 0.26), "PLATE": Color(0.2, 0.18, 0.18)}
	var tovan := civ.duplicate(true)
	tovan["cores"] = {"WHITE": Color(0.5, 0.42, 0.3), "MAIL": Color(0.4, 0.36, 0.3), "PLATE": Color(0.3, 0.24, 0.18)}
	var out := [
		{"nome": "Seris", "p": Vector2(Gen.BARRICADE_X - 1.5, -19.5), "rot": PI * 0.5, "knot": "cap4_barricada", "prompt": "falar com a mulher na barricada", "look": seris},
		{"nome": "TovanPorto", "p": Vector2(Gen.BARRICADE_X - 6.0, -14.0), "rot": -PI * 0.5, "knot": "cap4_tovan", "prompt": "falar com Tovan", "look": tovan},
	]
	var cols := [Color(0.5, 0.36, 0.3), Color(0.38, 0.4, 0.46), Color(0.46, 0.44, 0.32)]
	for i in 3:
		var m := civ.duplicate(true)
		m["cores"] = {"WHITE": cols[i], "MAIL": cols[i].darkened(0.2), "PLATE": cols[i].darkened(0.4)}
		out.append({"nome": "MoradorPorto%d" % i, "p": Vector2(Gen.BARRICADE_X - 4.0 - i * 1.6, -20.5 + i * 0.7), "rot": PI * 0.5, "knot": "", "prompt": "", "look": m})
	return out

# ------------------------------------------------------------------ montagem

static func build(root: Node3D, r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(r.position) + 4
	for w in warehouses():
		if r.has_point(w):
			_warehouse(root, w, rng)
	_quay(root, r)
	for k in 3:
		var px := 430.0 + k * 20.0
		if r.has_point(Vector2(px, QUAY_Z)):
			_pier_with_boat(root, px, rng)
	for cx in [440.0, 466.0]:
		if r.has_point(Vector2(cx, QUAY_Z - 1.5)):
			_crane(root, Vector2(cx, QUAY_Z - 1.5))
	for k in 3:
		var wx := 431.0 + k * 18.0
		if r.has_point(Vector2(wx, -26)):
			_walkway(root, wx)
	if r.has_point(Vector2(Gen.BARRICADE_X, -17)):
		_barricade(root, rng)
	if r.has_point(Vector2(414, -36)):
		_memorial(root, Vector2(414, -36), rng)
	# caixotes espalhados pelo cais (cobertura e cargas)
	for i in 10:
		var q := Vector2(rng.randf_range(maxf(r.position.x, Gen.PORTO_X0), minf(r.end.x, Gen.BARRICADE_X - 4.0)), rng.randf_range(-21.0, -14.5))
		if not r.has_point(q) or q.x >= r.end.x or absf(q.y - Gen.PORTO_ROAD_Z) < 2.2:
			continue
		var s := rng.randf_range(0.7, 1.1)
		Props._mesh(root, LowPoly.planks(Vector3(s, s, s), WOOD.lightened(rng.randf_range(0.1, 0.3)), rng.randi(), 0.18), Vector3(q.x, s * 0.5, q.y), M_WOOD, rng.randf() * TAU)
		Props._solid(root, Vector3(q.x, s * 0.5, q.y), Vector3(s, s, s))

## Armazém militar: pedra escura, telhado baixo, portão grande virado para o cais.
static func _warehouse(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var size := Vector3(12.0, 6.0, 8.0)
	Props._mesh(root, LowPoly.masonry(size, Color(0.44, 0.42, 0.38), rng.randi()), Vector3(c.x, 2.95, c.y), M_WALL)
	var roof := Props._mesh(root, LowPoly.gable_roof(Vector3(12.0, 2.2, 8.0), Color(0.28, 0.26, 0.24), rng.randi()), Vector3(c.x, 7.1, c.y), M_WALL)
	roof.rotation.y = 0.0
	Props._solid(root, Vector3(c.x, 3.0, c.y), size)
	# portão de tábuas, uma folha entreaberta (o escuro de dentro aparece só na fresta)
	Props._mesh(root, Props._box_mesh(Vector3(3.0, 3.6, 0.1), Color(0.04, 0.035, 0.03)), Vector3(c.x, 1.8, c.y + 4.0), M_DARK)
	Props._mesh(root, LowPoly.planks(Vector3(1.8, 3.7, 0.12), Color(0.3, 0.22, 0.15), int(c.x) * 7), Vector3(c.x - 0.9, 1.85, c.y + 4.1), M_WOOD)
	var leaf := Props._mesh(root, LowPoly.planks(Vector3(1.8, 3.7, 0.12), Color(0.27, 0.2, 0.14), int(c.x) * 7 + 1), Vector3(c.x + 1.55, 1.85, c.y + 4.75), M_WOOD)
	leaf.rotation.y = 1.0
	# a marca da ocupação: a cruz da cruzada pintada e riscada por cima
	var mark := Props._mesh(root, Props._box_mesh(Vector3(0.25, 1.6, 0.04), Color(0.55, 0.14, 0.12)), Vector3(c.x + 3.5, 4.0, c.y + 4.08), M_CLOTH)
	Props._mesh(root, Props._box_mesh(Vector3(1.0, 0.25, 0.04), Color(0.55, 0.14, 0.12)), Vector3(c.x + 3.5, 4.3, c.y + 4.08), M_CLOTH)
	var scratch := Props._mesh(root, Props._box_mesh(Vector3(1.8, 0.12, 0.05), Color(0.12, 0.1, 0.08)), Vector3(c.x + 3.5, 4.0, c.y + 4.1), M_DARK)
	scratch.rotation.z = 0.8
	mark.rotation.z = 0.0

## Cais de pedra baixo ao longo da água (com as aberturas dos píeres).
static func _quay(root: Node3D, r: Rect2) -> void:
	var x := floorf(maxf(r.position.x, Gen.PORTO_X0 - 6.0) / 4.0) * 4.0
	while x < minf(r.end.x, Gen.BARRICADE_X + 2.0):
		var gap := false
		for k in 3:
			if absf(x + 2.0 - (430.0 + k * 20.0)) < 2.5:
				gap = true
		if not gap and x + 2.0 >= r.position.x and x + 2.0 < r.end.x:
			Props._mesh(root, LowPoly.masonry(Vector3(4.0, 0.7, 0.6), Color(0.48, 0.46, 0.42), int(x)), Vector3(x + 2.0, 0.3, QUAY_Z + 0.3), M_WALL)
			Props._solid(root, Vector3(x + 2.0, 0.35, QUAY_Z + 0.3), Vector3(4.0, 0.7, 0.6))
		x += 4.0

## Píer de tábuas e um barco amarrado por corrente a um poste de ferro.
static func _pier_with_boat(root: Node3D, px: float, rng: RandomNumberGenerator) -> void:
	Props._mesh(root, LowPoly.planks(Vector3(2.2, 0.12, 3.6), WOOD, int(px)), Vector3(px, 0.1, QUAY_Z + 2.0), M_WOOD)
	Props._solid(root, Vector3(px, -0.3, QUAY_Z + 2.0), Vector3(2.2, 0.8, 3.6))
	# barco (casco simples) ao lado do píer
	var hull := Props._mesh(root, LowPoly.planks(Vector3(4.2, 0.6, 1.6), WOOD.darkened(0.25), int(px) + 7), Vector3(px + 2.6, -0.35, QUAY_Z + 2.6), M_WOOD)
	hull.rotation.y = 0.08
	# poste de amarração e a corrente esticada
	Props._mesh(root, LowPoly.drums(0.18, 1.0, IRON, int(px) + 3), Vector3(px + 1.6, 0.5, QUAY_Z - 0.4), M_METAL)
	Props._solid(root, Vector3(px + 1.6, 0.5, QUAY_Z - 0.4), Vector3(0.4, 1.0, 0.4))
	var chain := Props._mesh(root, Props._box_mesh(Vector3(0.06, 0.06, 3.0), IRON.darkened(0.2)), Vector3(px + 2.1, 0.25, QUAY_Z + 1.1), M_METAL)
	chain.rotation = Vector3(-0.22, -0.2, 0.0)
	chain.set_meta("corrente", true)

## Guindaste de madeira com braço sobre a água e uma carga pendurada.
static func _crane(root: Node3D, c: Vector2) -> void:
	Props._mesh(root, LowPoly.planks(Vector3(1.0, 7.0, 1.0), WOOD.darkened(0.1), int(c.x)), Vector3(c.x, 3.5, c.y), M_WOOD)
	Props._solid(root, Vector3(c.x, 3.5, c.y), Vector3(1.0, 7.0, 1.0))
	var arm := Props._mesh(root, Props._box_mesh(Vector3(0.4, 0.4, 6.0), WOOD), Vector3(c.x, 6.8, c.y + 2.2), M_WOOD)
	arm.rotation.x = -0.12
	Props._mesh(root, Props._box_mesh(Vector3(0.04, 2.4, 0.04), IRON), Vector3(c.x, 5.2, c.y + 4.8), M_METAL)
	Props._mesh(root, LowPoly.planks(Vector3(1.2, 1.0, 1.2), WOOD.darkened(0.3), int(c.x) + 1, 0.2), Vector3(c.x, 3.6, c.y + 4.8), M_WOOD)

## Passarela de madeira elevada entre dois armazéns (com escada de um lado).
static func _walkway(root: Node3D, x: float) -> void:
	var y := 3.0
	Props._mesh(root, LowPoly.planks(Vector3(6.0, 0.15, 1.6), WOOD, int(x * 3)), Vector3(x, y, -26.0), M_WOOD)
	Props._solid(root, Vector3(x, y - 0.1, -26.0), Vector3(6.0, 0.3, 1.6))
	for sx in [-2.6, 2.6]:
		for sz in [-0.7, 0.7]:
			Props._mesh(root, Props._box_mesh(Vector3(0.18, y, 0.18), WOOD.darkened(0.2)), Vector3(x + sx, y * 0.5, -26.0 + sz), M_WOOD)
	# escada ao sul (degraus de 0,3 m)
	for i in 10:
		var sy := (i + 1) * 0.3
		Props._mesh(root, LowPoly.planks(Vector3(1.4, 0.12, 0.45), WOOD, int(x * 7) + i), Vector3(x - 2.0, sy, -21.6 - i * 0.44), M_WOOD)
		Props._solid(root, Vector3(x - 2.0, sy * 0.5, -21.6 - i * 0.44), Vector3(1.4, sy, 0.45))

## A barricada: carroças viradas, caixotes e vigas, de um armazém até a água.
static func _barricade(root: Node3D, rng: RandomNumberGenerator) -> void:
	var bx := Gen.BARRICADE_X
	var z := -23.0
	while z < QUAY_Z - 0.3:
		var h := rng.randf_range(1.2, 2.2)
		var piece := Props._mesh(root, LowPoly.planks(Vector3(1.4, h, 1.6), WOOD.darkened(rng.randf_range(0.0, 0.3)), rng.randi(), 0.25), Vector3(bx + rng.randf_range(-0.3, 0.3), h * 0.5, z + 0.8), M_WOOD, rng.randf_range(-0.3, 0.3))
		piece.rotation.z = rng.randf_range(-0.15, 0.15)
		Props._solid(root, Vector3(bx, 1.2, z + 0.8), Vector3(1.6, 2.4, 1.7))
		z += 1.6
	# uma carroça virada no meio e vigas cruzadas
	var cart := Props._mesh(root, LowPoly.planks(Vector3(2.6, 0.12, 1.4), WOOD, 4801), Vector3(bx - 0.6, 1.2, -17.0), M_WOOD)
	cart.rotation = Vector3(0.0, 0.4, 1.3)
	for k in 2:
		var beam := Props._mesh(root, Props._box_mesh(Vector3(0.25, 0.25, 5.0), WOOD.darkened(0.15)), Vector3(bx + 0.4, 1.6 + k * 0.4, -17.5), M_WOOD)
		beam.rotation = Vector3(0.25 * (1 - 2 * k), 0.0, 0.0)

## Memorial: pilha de pedras da muralha velha com nomes riscados.
static func _memorial(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 9:
		var a := TAU * i / 9.0
		var q := c + Vector2(cos(a), sin(a)) * rng.randf_range(0.6, 1.6)
		var s := Vector3(rng.randf_range(0.8, 1.2), rng.randf_range(0.5, 0.9), rng.randf_range(0.5, 0.8))
		Props._mesh(root, LowPoly.masonry(s, Color(0.6, 0.58, 0.54), rng.randi(), false), Vector3(q.x, s.y * 0.5 + (0.5 if i % 3 == 0 else 0.0), q.y), M_STONE, a)
	Props._mesh(root, LowPoly.masonry(Vector3(1.2, 1.8, 0.8), Color(0.64, 0.62, 0.58), 4901), Vector3(c.x, 0.9, c.y), M_STONE)
	Props._solid(root, Vector3(c.x, 0.9, c.y), Vector3(2.6, 1.8, 2.6))
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Memorial"
	it.knot = "cap4_memorial"
	it.prompt = "ler os nomes"
	it.reach = 2.4
	it.once = false
	it.position = Vector3(c.x, 1.0, c.y + 1.8)
	root.add_child(it)
