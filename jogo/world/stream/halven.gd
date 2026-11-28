## Catedral de Halven (roteiro, Cap. 5: A igreja inundada). Montada no chunk,
## como o resto. Nave arruinada sobre a baixada alagada: paredes partidas,
## duas fileiras de colunas, vigas do telhado caído, bancos e livros boiando,
## velas acesas (alguém ainda vive ali), o altar num degrau seco ao norte e a
## sala lateral, acima da água, com os mapas de Mara.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")

const STONE := Color(0.62, 0.6, 0.56)
const WOOD := Color(0.34, 0.26, 0.18)
const ALTAR := Vector2(450.0, -81.5)
const SIDE_ROOM := Rect2(459.0, -72.0, 6.0, 6.0)

static func places() -> Array:
	return [
		{"id": "nave", "nome": "Catedral de Halven", "p": Vector2(450.0, -60.0)},
		{"id": "altar", "nome": "O altar", "p": ALTAR},
		{"id": "sala_lateral", "nome": "A sala lateral", "p": SIDE_ROOM.get_center()},
	]

static func npcs() -> Array:
	var look := {"material": 24, "elmo": "nenhum", "cruz": true, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": Color(0.2, 0.19, 0.2), "MAIL": Color(0.25, 0.24, 0.26), "PLATE": Color(0.18, 0.17, 0.18)}}
	return [{"nome": "Edran", "p": ALTAR + Vector2(0.0, 2.2), "rot": 0.0, "knot": "cap5_edran", "prompt": "falar com o capelão", "look": look}]

static func build(root: Node3D, r: Rect2) -> void:
	var h := Gen.HALVEN
	if not r.intersects(h.grow(8.0)):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150 + int(r.position.x)
	var c := h.get_center()
	if r.has_point(c):
		_water(root)
		_nave(root, rng)
		_altar(root)
		_side_room(root)
		_floating(root, rng)

static func _water(root: Node3D) -> void:
	var h := Gen.HALVEN
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = h.size + Vector2(4, 4)
	water.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("flow", Vector2(0.02, 0.01))
	sm.set_shader_parameter("sparkle_density", 0.03)
	water.material_override = sm
	water.position = Vector3(h.get_center().x, -0.6, h.get_center().y)
	water.set_meta("ascii_material", 4)
	root.add_child(water)

static func _nave(root: Node3D, rng: RandomNumberGenerator) -> void:
	var h := Gen.HALVEN
	# paredes laterais em pedaços (o telhado caiu e levou parte delas)
	for side in [h.position.x - 0.4, h.end.x + 0.4]:
		var z := h.position.y + 2.0
		while z < h.end.y - 1.0:
			var len := rng.randf_range(3.0, 5.0)
			if rng.randf() < 0.78 and not (side > h.end.x and z > SIDE_ROOM.position.y - 1.0 and z < SIDE_ROOM.end.y + 1.0):
				var ht := rng.randf_range(3.5, 9.0)
				Props._mesh(root, LowPoly.masonry(Vector3(0.9, ht, len - 0.3), STONE, rng.randi()), Vector3(side, ht * 0.5 - 1.0, z + len * 0.5), 11)
				Props._solid(root, Vector3(side, ht * 0.5 - 1.0, z + len * 0.5), Vector3(0.9, ht, len - 0.3))
				# janela alta em arco (escura)
				if ht > 6.0:
					Props._mesh(root, Props._box_mesh(Vector3(0.95, 2.2, 0.9), Color(0.03, 0.03, 0.04)), Vector3(side, 4.0, z + len * 0.5), 9)
			z += len
	# fachada sul com o portal (aberto) e a abside ao norte
	for sx in [-1.0, 1.0]:
		Props._mesh(root, LowPoly.masonry(Vector3(6.0, 10.0, 1.0), STONE, 5161 + int(sx)), Vector3(h.get_center().x + sx * 5.5, 4.0, h.end.y + 0.5), 11)
		Props._solid(root, Vector3(h.get_center().x + sx * 5.5, 4.0, h.end.y + 0.5), Vector3(6.0, 10.0, 1.0))
	Props._mesh(root, LowPoly.masonry(Vector3(h.size.x + 1.8, 11.0, 1.0), STONE.darkened(0.05), 5170), Vector3(h.get_center().x, 4.5, h.position.y - 0.5), 11)
	Props._solid(root, Vector3(h.get_center().x, 4.5, h.position.y - 0.5), Vector3(h.size.x + 1.8, 11.0, 1.0))
	# rosácea da abside (vazia, só o aro)
	Props._mesh(root, Props._box_mesh(Vector3(3.2, 3.2, 0.2), Color(0.03, 0.03, 0.04)), Vector3(h.get_center().x, 7.0, h.position.y), 9)
	# colunas (algumas quebradas) e vigas do telhado caído
	for cx in [446.0, 454.0]:
		var z2 := h.position.y + 5.0
		while z2 < h.end.y - 3.0:
			var ht2 := 7.5 if rng.randf() < 0.7 else rng.randf_range(2.0, 4.0)
			Props._mesh(root, LowPoly.drums(0.45, ht2, STONE.lightened(0.05), rng.randi()), Vector3(cx, ht2 * 0.5 - 1.0, z2), 11)
			Props._solid(root, Vector3(cx, ht2 * 0.5 - 1.0, z2), Vector3(0.9, ht2, 0.9))
			z2 += 4.5
	for k in 4:
		var beam := Props._mesh(root, Props._box_mesh(Vector3(0.4, 0.4, rng.randf_range(5.0, 9.0)), WOOD.darkened(0.3)), Vector3(rng.randf_range(443.0, 457.0), -0.4, rng.randf_range(h.position.y + 6.0, h.end.y - 4.0)), 3, rng.randf() * TAU)
		beam.rotation.z = rng.randf_range(-0.3, 0.3)
	# bancos (as fileiras ainda no lugar, com água até o assento)
	for row in 6:
		for sx in [-1.0, 1.0]:
			var z3 := h.end.y - 8.0 - row * 2.4
			Props._mesh(root, LowPoly.planks(Vector3(3.0, 0.1, 0.5), WOOD, 5200 + row * 2 + int(sx)), Vector3(450.0 + sx * 2.5, -0.45, z3), 3)

static func _altar(root: Node3D) -> void:
	# degrau seco e o altar de pedra
	Props._mesh(root, LowPoly.masonry(Vector3(9.0, 1.3, 4.5), STONE.darkened(0.08), 5301), Vector3(ALTAR.x, -0.35, ALTAR.y - 0.3), 11)
	Props._solid(root, Vector3(ALTAR.x, -0.35, ALTAR.y - 0.3), Vector3(9.0, 1.3, 4.5))
	Props._mesh(root, LowPoly.masonry(Vector3(2.4, 1.1, 1.0), STONE.lightened(0.08), 5302), Vector3(ALTAR.x, 0.85, ALTAR.y - 1.2), 11)
	Props._solid(root, Vector3(ALTAR.x, 0.85, ALTAR.y - 1.2), Vector3(2.4, 1.1, 1.0))
	# velas acesas (luz habitada: alguém vive aqui) e a cama de Edran
	var lb := Node3D.new()
	lb.set_script(LightBeacon)
	lb.owner_id = "velas_halven"
	lb.energy = 0.4
	lb.light_range = 4.0
	lb.position = Vector3(ALTAR.x + 0.7, 1.55, ALTAR.y - 1.2)
	root.add_child(lb)
	Props._mesh(root, LowPoly.planks(Vector3(1.8, 0.15, 0.8), Color(0.4, 0.34, 0.28), 5303), Vector3(ALTAR.x - 3.2, 0.38, ALTAR.y + 0.6), 12)
	Props._mesh(root, LowPoly.rock(0.3, Color(0.25, 0.24, 0.24), 5304, 0.5), Vector3(ALTAR.x + 3.0, 0.45, ALTAR.y + 0.4), 2)

static func _side_room(root: Node3D) -> void:
	var r := SIDE_ROOM
	# piso acima da água, paredes baixas, porta para a nave
	Props._mesh(root, LowPoly.planks(Vector3(r.size.x, 0.2, r.size.y), WOOD, 5401), Vector3(r.get_center().x, 0.1, r.get_center().y), 3)
	Props._solid(root, Vector3(r.get_center().x, -0.4, r.get_center().y), Vector3(r.size.x, 1.0, r.size.y))
	# degraus da nave até a sala
	for i in 3:
		Props._mesh(root, LowPoly.masonry(Vector3(1.2, 0.3 * (i + 1) + 0.4, 1.6), STONE, 5410 + i), Vector3(r.position.x - 2.0 + i * 0.6, -0.6 + 0.15 * (i + 1), r.get_center().y), 11)
		Props._solid(root, Vector3(r.position.x - 2.0 + i * 0.6, -0.6 + 0.15 * (i + 1), r.get_center().y), Vector3(0.6, 0.3 * (i + 1) + 0.4, 1.6))
	for side in [r.position.y, r.end.y]:
		Props._mesh(root, LowPoly.masonry(Vector3(r.size.x, 3.5, 0.5), STONE, int(side * 3)), Vector3(r.get_center().x, 1.75, side), 11)
		Props._solid(root, Vector3(r.get_center().x, 1.75, side), Vector3(r.size.x, 3.5, 0.5))
	Props._mesh(root, LowPoly.masonry(Vector3(0.5, 3.5, r.size.y), STONE, 5420), Vector3(r.end.x, 1.75, r.get_center().y), 11)
	Props._solid(root, Vector3(r.end.x, 1.75, r.get_center().y), Vector3(0.5, 3.5, r.size.y))
	# a mesa com os mapas
	Props._mesh(root, LowPoly.planks(Vector3(2.0, 0.9, 1.0), WOOD.lightened(0.1), 5430), Vector3(r.get_center().x + 1.0, 0.65, r.get_center().y), 3)
	Props._mesh(root, Props._box_mesh(Vector3(1.6, 0.02, 0.8), Color(0.85, 0.78, 0.6)), Vector3(r.get_center().x + 1.0, 1.12, r.get_center().y), 12)
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "MapasMara"
	it.knot = "cap5_mapas"
	it.prompt = "olhar os mapas"
	it.reach = 1.8
	it.once = false
	it.position = Vector3(r.get_center().x, 1.0, r.get_center().y)
	root.add_child(it)

## Livros e objetos boiando (balançam devagar na água).
static func _floating(root: Node3D, rng: RandomNumberGenerator) -> void:
	var h := Gen.HALVEN
	for i in 22:
		var q := Vector2(rng.randf_range(h.position.x + 1.0, h.end.x - 1.0), rng.randf_range(h.position.y + 4.0, h.end.y - 1.0))
		var book := Props._mesh(root, Props._box_mesh(Vector3(0.28, 0.05, 0.36), [Color(0.4, 0.2, 0.15), Color(0.75, 0.7, 0.6), Color(0.3, 0.25, 0.3)][i % 3]), Vector3(q.x, -0.58, q.y), 12, rng.randf() * TAU)
		book.set_meta("boia", rng.randf() * TAU)
		book.add_to_group("boia")
