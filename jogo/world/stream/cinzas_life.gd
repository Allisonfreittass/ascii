## A Estrada das Cinzas com gente e caminho (roteiro, Cap. 2; plano em
## producao/pesquisa-mundo-vivo.md). Texto em narrative/ink/cap2_estrada.ink.
## O que se monta nos chunks (thread) e quem o streamer cria (thread principal):
##   x  72  um saqueador sozinho na beira da estrada;
##   x  95  o posto de cartografia (Cena 3): os mapas, o registro, a mesa;
##          dois saqueadores mexendo nos restos;
##   x 150  a aldeia sem nome (Cena 2, opcional): casas de pedra do posto, o
##          poço, a moradora, o homem da enxada, a menina;
##   x 170–198  os viajantes da carroça de mão, andando pela estrada;
##   x 224  o abrigo nas ruínas de Cardo (Cena 4): o velho, a fogueira
##          (descanso e atributos); chegar perto pela primeira vez traz a tempestade;
##   x 262  a mina: dois saqueadores na frente; na boca, a caixa de lata.
## Os saqueadores mortos ficam mortos (flag cinzas.morto.<nome>).
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")

const STONE := Color(0.5, 0.48, 0.45)
const WOOD := Color(0.36, 0.27, 0.18)
const ROOF := Color(0.33, 0.26, 0.2)
const WALK_X := Vector2(170.0, 198.0)

static func lm(id: String) -> Vector2:
	for l in Gen.LANDMARKS:
		if l.id == id:
			return Gen.landmark_pos(l)
	return Vector2.ZERO

static func shelter() -> Vector2:
	return lm("ruinas_cardo") + Vector2(1.0, 7.5)

static func _civ(c: Color, hat := false) -> Dictionary:
	return {"material": 24, "elmo": "chapeu" if hat else "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": c, "MAIL": c.darkened(0.2), "PLATE": c.darkened(0.4)}}

## Pessoas: nome, posição, rotação, nó, prompt, aparência, extra.
static func npcs() -> Array:
	var al := lm("aldeia")
	var sh := shelter()
	var road_mid := (WALK_X.x + WALK_X.y) * 0.5
	return [
		{"nome": "MoradoraAldeia", "p": al + Vector2(1.6, 1.4), "rot": 2.6, "knot": "cap2_aldeia_moradora", "prompt": "falar com a mulher do poço", "look": _civ(Color(0.32, 0.38, 0.46))},
		{"nome": "HomemEnxada", "p": al + Vector2(-4.2, 2.8), "rot": 1.2, "knot": "cap2_aldeia_ferreiro", "prompt": "falar com o homem", "look": _civ(Color(0.3, 0.27, 0.22), true)},
		{"nome": "Menina", "p": al + Vector2(3.8, -2.6), "rot": -0.6, "knot": "cap2_aldeia_menina", "prompt": "falar com a menina", "look": _civ(Color(0.46, 0.22, 0.2))},
		{"nome": "VelhoAbrigo", "p": sh + Vector2(1.1, -0.4), "rot": -2.0, "knot": "cap2_abrigo", "prompt": "falar com o velho", "look": _civ(Color(0.26, 0.3, 0.26)), "abrigo": true},
		{"nome": "Viajante", "p": Vector2(road_mid, Gen.road_z(road_mid) + 0.6), "rot": 0.0, "knot": "cap2_viajantes", "prompt": "falar com o homem da carroça de mão", "look": _civ(Color(0.3, 0.26, 0.2), true), "anda": 0.0},
		{"nome": "Viajante2", "p": Vector2(road_mid - 1.6, Gen.road_z(road_mid) - 0.4), "rot": 0.0, "knot": "cap2_viajantes", "prompt": "falar com a mulher", "look": _civ(Color(0.36, 0.4, 0.44)), "anda": -1.6},
	]

## Saqueadores: nome e posição (o streamer cria com o _fighter da cena).
static func enemies() -> Array:
	var po := lm("posto")
	var mi := lm("mina")
	return [
		{"nome": "Saqueador0", "p": Vector2(72.0, Gen.road_z(72.0) + 3.0)},
		{"nome": "Saqueador1", "p": po + Vector2(-3.0, 2.5)},
		{"nome": "Saqueador2", "p": po + Vector2(2.5, 3.5)},
		{"nome": "Saqueador3", "p": mi + Vector2(-2.5, 4.5)},
		{"nome": "Saqueador4", "p": mi + Vector2(3.0, 5.0)},
	]

static func places() -> Array:
	return [
		{"id": "aldeia", "nome": "A aldeia", "p": lm("aldeia")},
		{"id": "abrigo_cardo", "nome": "O abrigo", "p": shelter()},
	]

# ------------------------------------------------------------------ montagem (thread)

static func build(root: Node3D, r: Rect2) -> void:
	var po := lm("posto")
	if r.has_point(po):
		_posto(root, po)
	var al := lm("aldeia")
	if r.has_point(al):
		_aldeia(root, al)
	var sh := shelter()
	if r.has_point(sh):
		_abrigo(root, sh)
	var mi := lm("mina")
	if r.has_point(mi):
		_interact(root, "cap2_mina", "olhar a prateleira", Vector3(mi.x - 1.4, Gen.height(mi.x, mi.y) + 0.9, mi.y - 1.0), 1.7)
		Props._mesh(root, Props._box_mesh(Vector3(0.4, 0.25, 0.3), Color(0.45, 0.45, 0.47)), Vector3(mi.x - 1.4, Gen.height(mi.x, mi.y) + 1.1, mi.y - 1.75), 16)

static func _interact(root: Node3D, knot: String, prompt: String, at: Vector3, reach := 1.5) -> void:
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Ver_" + knot
	it.knot = knot
	it.prompt = prompt
	it.reach = reach
	it.once = false
	it.position = at
	root.add_child(it)

## Cena 3: três coisas para olhar dentro da paliçada do posto.
static func _posto(root: Node3D, p: Vector2) -> void:
	var y := Gen.height(p.x, p.y)
	# os mapas no chão (papel queimado), o livro, a mesa de campanha com o mapa grande
	for k in 5:
		var q := p + Vector2(1.2 + k * 0.35, 1.0 + (k % 2) * 0.3)
		var sheet := Props._mesh(root, Props._box_mesh(Vector3(0.42, 0.01, 0.3), Color(0.7, 0.64, 0.5).darkened(0.1 * k)), Vector3(q.x, Gen.height(q.x, q.y) + 0.02, q.y), 16, k * 0.7)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_interact(root, "cap2_posto_mapas", "olhar os mapas", Vector3(p.x + 1.8, y + 0.6, p.y + 1.6))
	Props._mesh(root, Props._box_mesh(Vector3(0.36, 0.08, 0.5), Color(0.3, 0.2, 0.14)), Vector3(p.x - 1.0, y + 0.55, p.y - 2.0), 16)
	Props._mesh(root, LowPoly.planks(Vector3(0.9, 0.5, 0.6), WOOD, 7001), Vector3(p.x - 1.0, y + 0.25, p.y - 2.0), 3)
	_interact(root, "cap2_posto_registro", "abrir o livro de registros", Vector3(p.x - 1.0, y + 0.8, p.y - 1.2))
	Props._mesh(root, LowPoly.planks(Vector3(1.8, 0.08, 1.0), WOOD.lightened(0.05), 7002), Vector3(p.x + 2.4, y + 0.85, p.y - 2.4), 3)
	for sx in [-0.8, 0.8]:
		for sz in [-0.4, 0.4]:
			Props._mesh(root, Props._box_mesh(Vector3(0.08, 0.85, 0.08), WOOD.darkened(0.2)), Vector3(p.x + 2.4 + sx, y + 0.42, p.y - 2.4 + sz), 3)
	Props._mesh(root, Props._box_mesh(Vector3(1.4, 0.01, 0.8), Color(0.66, 0.6, 0.46)), Vector3(p.x + 2.4, y + 0.9, p.y - 2.4), 16)
	Props._mesh(root, Props._box_mesh(Vector3(0.5, 0.012, 0.4), Color(0.05, 0.04, 0.03)), Vector3(p.x + 2.3, y + 0.905, p.y - 2.35), 9)   # o meio queimado
	Props._solid(root, Vector3(p.x + 2.4, y + 0.45, p.y - 2.4), Vector3(1.8, 0.9, 1.0))
	_interact(root, "cap2_posto_mesa", "olhar a mesa de campanha", Vector3(p.x + 2.4, y + 0.9, p.y - 1.4))

## Cena 2: a aldeia feita com as pedras do posto: quatro casas baixas, o poço, um muro.
static func _aldeia(root: Node3D, p: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7101
	for c in [Vector2(-6.0, -4.5), Vector2(0.5, -6.5), Vector2(6.5, -3.5), Vector2(-7.0, 3.5)]:
		var q: Vector2 = p + c
		var y := Gen.height(q.x, q.y)
		var w := rng.randf_range(3.2, 4.2)
		var d := rng.randf_range(2.8, 3.4)
		var h := rng.randf_range(2.2, 2.7)
		var rot := rng.randf_range(-0.25, 0.25)
		Props._mesh(root, LowPoly.masonry(Vector3(w, h, d), STONE.darkened(rng.randf_range(0.0, 0.15)), rng.randi()), Vector3(q.x, y + h * 0.5 - 0.1, q.y), 11, rot)
		Props._mesh(root, LowPoly.gable_roof(Vector3(w, 1.2, d), ROOF.darkened(rng.randf_range(0.0, 0.2)), rng.randi()), Vector3(q.x, y + h + 0.55, q.y), 12, rot)
		Props._solid(root, Vector3(q.x, y + h * 0.5, q.y), Vector3(w, h, d), rot)
		# janela com luz (gente mora aqui)
		var lb := Node3D.new()
		lb.set_script(LightBeacon)
		lb.owner_id = "aldeia_%d" % int(c.x)
		lb.known = true
		lb.energy = 0.3
		lb.light_range = 3.0
		lb.position = Vector3(q.x, y + 1.3, q.y + d * 0.5 + 0.3)
		root.add_child(lb)
	# o poço
	var y0 := Gen.height(p.x, p.y)
	Props._mesh(root, LowPoly.drums(0.75, 0.8, STONE, 7110, 10), Vector3(p.x, y0 + 0.4, p.y), 2)
	Props._solid(root, Vector3(p.x, y0 + 0.4, p.y), Vector3(1.5, 0.8, 1.5))
	Props._mesh(root, Props._box_mesh(Vector3(1.8, 0.1, 0.1), WOOD), Vector3(p.x, y0 + 1.7, p.y), 3)
	for sx in [-0.85, 0.85]:
		Props._mesh(root, Props._box_mesh(Vector3(0.1, 1.7, 0.1), WOOD), Vector3(p.x + sx, y0 + 0.85, p.y), 3)
	# o muro baixo onde a menina conta pedras
	Props._mesh(root, LowPoly.masonry(Vector3(4.0, 0.6, 0.4), STONE.darkened(0.1), 7120), Vector3(p.x + 4.5, Gen.height(p.x + 4.5, p.y - 1.5) + 0.25, p.y - 1.5), 11, 0.3)
	Props._solid(root, Vector3(p.x + 4.5, Gen.height(p.x + 4.5, p.y - 1.5) + 0.3, p.y - 1.5), Vector3(4.0, 0.6, 0.4), 0.3)

## Cena 4: o abrigo nas ruínas: três paredes, meio telhado, a fogueira e o descanso.
static func _abrigo(root: Node3D, p: Vector2) -> void:
	var y := Gen.height(p.x, p.y)
	Props._wall_piece(root, p + Vector2(0, -1.8), Vector3(4.4, 2.4, 0.35), 0.0, 7201)
	Props._wall_piece(root, p + Vector2(-2.2, 0), Vector3(0.35, 2.0, 3.6), 0.0, 7202)
	Props._wall_piece(root, p + Vector2(2.2, -0.6), Vector3(0.35, 1.4, 2.4), 0.0, 7203)
	var roof := Props._mesh(root, LowPoly.planks(Vector3(3.0, 0.1, 2.2), WOOD.darkened(0.25), 7204), Vector3(p.x - 0.7, y + 2.25, p.y - 0.8), 3)
	roof.rotation.x = 0.18
	for i in 7:
		var a := i * TAU / 7.0
		Props._mesh(root, LowPoly.rock(0.15, Color(0.3, 0.3, 0.32), 7210 + i, 0.6), Vector3(p.x + cos(a) * 0.5, y + 0.05, p.y + sin(a) * 0.5), 2)
	for i in 3:
		var e := Props._mesh(root, Props._box_mesh(Vector3(0.1, 0.07, 0.1), Color(1.0, 0.45, 0.15)), Vector3(p.x + 0.12 * (i - 1), y + 0.06, p.y + 0.08 * i), 17)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 0.6
	fire.omni_range = 4.5
	fire.position = Vector3(p.x, y + 0.5, p.y)
	root.add_child(fire)
	var lb := Node3D.new()
	lb.set_script(LightBeacon)
	lb.owner_id = "abrigo_cardo"
	lb.known = true
	lb.energy = 0.4
	lb.light_range = 4.0
	lb.position = Vector3(p.x, y + 0.4, p.y)
	root.add_child(lb)
	var rp := Node3D.new()
	rp.set_script(load("res://world/props/rest_point.gd"))
	rp.name = "DescansoCinzas"
	rp.position = Vector3(p.x, y, p.y)
	root.add_child(rp)
	Sound.add_point.call_deferred(root, "fogo", Vector3(p.x, y, p.y), 0.4)
