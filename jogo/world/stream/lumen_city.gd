## Interior de Lúmen (roteiro, Cap. 3), dentro das muralhas (x > LUMEN_X).
## A cidade é plana; ruas de pedra; quadras fechadas por casas geminadas (a
## colisão é a própria casa). Lugares das cenas: a casa antiga com a árvore
## (Cena 2), o arquivo de Ysra (Cena 3), o porto com os armazéns militares
## (Cena 4) e a oficina de Neris (Cena 5). Algumas janelas têm luz habitada
## (regra da luz: âmbar, um caractere, sem reflexo até o dono ser conhecido).
## Tudo determinístico; cada peça é montada no chunk onde fica o seu centro.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")

const M_WALL := 11
const M_WOOD := 3
const M_DARK := 9
const M_CLOTH := 12
const M_STONE := 2
const M_TREE := 10

const WALL := Color(0.64, 0.6, 0.52)
const ROOF := Color(0.5, 0.24, 0.17)
const PAVE := Color(0.34, 0.33, 0.31)

## Linha do cais (água ao sul dela) e o porto.
const QUAY_Z := -12.0

static func gate_z() -> float:
	return Gen.road_z(Gen.LUMEN_X)

## Ruas (x/z): principal (portão → arquivo) e transversal (porto → norte).
static func streets() -> Array:
	var g := gate_z()
	return [Rect2(Gen.LUMEN_X, g - 3.0, 46.0, 6.0), Rect2(322.0, g - 24.0, 6.0, QUAY_Z - (g - 24.0)),
		Rect2(Gen.LUMEN_X, QUAY_Z - 4.0, 48.0, 4.0)]

## Lugares das cenas: centro, id do mapa, nome.
static func places() -> Array:
	var g := gate_z()
	return [
		{"id": "casa_antiga", "nome": "A casa antiga", "p": Vector2(334.0, g - 13.0)},
		{"id": "oficina", "nome": "A oficina", "p": Vector2(312.0, g + 6.5)},
		{"id": "arquivo", "nome": "Arquivo de Lúmen", "p": Vector2(350.0, g)},
		{"id": "porto", "nome": "O porto", "p": Vector2(338.0, QUAY_Z - 1.5)},
	]

## Personagens (criados na thread principal pelo streamer).
static func npcs() -> Array:
	var g := gate_z()
	var civ := {"material": 24, "elmo": "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false}
	var looks := [Color(0.55, 0.4, 0.3), Color(0.35, 0.38, 0.5), Color(0.45, 0.42, 0.3), Color(0.5, 0.3, 0.3)]
	var out := []
	var data := [
		["Moradora", Vector2(331.5, g - 9.5), PI, "cap3_casa", "falar com a moradora"],
		["Ysra", Vector2(345.6, g + 1.5), -PI * 0.5, "cap3_ysra", "falar com a arquivista"],
		["Neris", Vector2(312.0, g + 4.2), 0.0, "cap3_neris", "falar com a mulher da oficina"],
		["Tovan", Vector2(334.0, QUAY_Z - 2.5), 0.4, "cap3_tovan", "falar com o mestre de obras"],
	]
	for i in data.size():
		var look := civ.duplicate(true)
		look["cores"] = {"WHITE": looks[i], "MAIL": looks[i].darkened(0.2), "PLATE": looks[i].darkened(0.4)}
		out.append({"nome": data[i][0], "p": data[i][1], "rot": data[i][2], "knot": data[i][3], "prompt": data[i][4], "look": look})
	return out

static func _in_street(p: Vector2, pad := 0.0) -> bool:
	for s in streets():
		if (s as Rect2).grow(pad).has_point(p):
			return true
	return false

static func _near_place(p: Vector2, r: float) -> bool:
	for pl in places():
		if p.distance_to(pl.p) < r:
			return true
	return false

# ------------------------------------------------------------------ montagem

static func build(root: Node3D, r: Rect2) -> void:
	if r.end.x < Gen.LUMEN_X:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(r.position)
	_pavement(root, r)
	_houses(root, r, rng)
	for pl in places():
		if r.has_point(pl.p):
			match String(pl.id):
				"casa_antiga":
					_casa_antiga(root, pl.p)
				"oficina":
					_oficina(root, pl.p)
				"arquivo":
					_arquivo(root, pl.p)
				"porto":
					_porto(root, pl.p)
	# (a água do rio diante da cidade é montada por chunk no streamer)

## Calçamento das ruas (faixas de pedra rente ao chão).
static func _pavement(root: Node3D, r: Rect2) -> void:
	for s in streets():
		var q := (s as Rect2).intersection(r)
		if q.size.x <= 0.0 or q.size.y <= 0.0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = cobbles(q)
		mi.set_meta("ascii_material", M_STONE)
		root.add_child(mi)

## Calçada de paralelepípedos: pedras de ~45 cm em fileiras desencontradas,
## cada uma com o seu tom (cinza, ocre, azulado), juntas escuras entre elas e
## algumas pedras faltando (o barro aparece). Em coordenadas de mundo.
static func cobbles(q: Rect2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 0.5
	var gap := 0.07
	var joint := Color(0.16, 0.15, 0.14)
	# fundo (as juntas)
	_quad(st, Vector3(q.position.x, 0.015, q.position.y), Vector3(q.end.x, 0.015, q.end.y), joint)
	var row := 0
	var z := q.position.y
	while z < q.end.y - 0.01:
		var off := cell * 0.5 if row % 2 == 1 else 0.0
		var x := q.position.x - off
		while x < q.end.x - 0.01:
			var x0 := maxf(x + gap * 0.5, q.position.x)
			var x1 := minf(x + cell - gap * 0.5, q.end.x)
			var z0 := z + gap * 0.5
			var z1 := minf(z + cell - gap * 0.5, q.end.y)
			if x1 > x0 + 0.05 and z1 > z0 + 0.05:
				var hv := Gen._hash(int(floor(x * 2.0)), int(floor(z * 2.0)), 91)
				if hv > 0.05:
					var col := Color(0.52, 0.5, 0.46).lerp(Color(0.38, 0.38, 0.42), hv)
					col = col.lerp(Color(0.56, 0.47, 0.34), Gen._hash(int(floor(x * 2.0)), int(floor(z * 2.0)), 93) * 0.4)
					var y := 0.03 + Gen._hash(int(floor(x * 2.0)), int(floor(z * 2.0)), 95) * 0.025
					_quad(st, Vector3(x0, y, z0), Vector3(x1, y, z1), col)
			x += cell
		z += cell
		row += 1
	var m := st.commit()
	m.surface_set_material(0, LowPoly.material())
	return m

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	var p := [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z)]
	for i in [0, 2, 1, 0, 3, 2]:
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.add_vertex(p[i])

## Casas geminadas ao longo das ruas, dos dois lados; atrás delas, quintais e
## mais casas até a serra. Pula as ruas e os lotes das cenas.
static func _houses(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var lit := 0
	var x := floorf(maxf(r.position.x, Gen.LUMEN_X + 2.0) / 5.0) * 5.0 + 2.5
	while x < minf(r.end.x, Gen.LUMEN_X + 54.0):
		var z := floorf(r.position.y / 6.0) * 6.0 + 3.0
		while z < r.end.y:
			var p := Vector2(x, z)
			var ok := r.has_point(p) and z > Gen.NORTH_Z + 4.0 and z < QUAY_Z - 5.0 and not _in_street(p, 3.2) and not _near_place(p, 9.0)
			# perto da muralha, deixa um corredor (a ronda dos guardas)
			ok = ok and x > Gen.LUMEN_X + 4.0
			if ok and rng.randf() < 0.82 and rng.randf() < 0.18:
				_obra(root, p, rng)
			elif ok and rng.randf() < 0.82:
				var h := rng.randf_range(4.0, 7.0)
				var w := 4.8
				var d := 5.6
				var col := WALL.darkened(rng.randf_range(0.0, 0.18))
				Props._mesh(root, LowPoly.masonry(Vector3(w, h, d), col, rng.randi()), Vector3(x, h * 0.5 - 0.05, z), M_WALL)
				var roof := Props._mesh(root, LowPoly.gable_roof(Vector3(w, 1.9, d), ROOF.darkened(rng.randf_range(0.0, 0.25)), rng.randi()), Vector3(x, h + 0.95, z), M_WALL)
				roof.rotation.y = PI * 0.5 if int(z) % 2 == 0 else 0.0
				Props._solid(root, Vector3(x, h * 0.5, z), Vector3(w, h, d))
				# porta e janela viradas para a rua mais perto
				var face := 1.0 if _in_street(p + Vector2(0, 5.0), 0.0) else -1.0
				Props._mesh(root, Props._box_mesh(Vector3(1.0, 1.9, 0.08), Color(0.12, 0.08, 0.06)), Vector3(x - 1.0, 0.95, z + face * (d * 0.5 + 0.03)), M_DARK)
				# algumas janelas acesas (luz habitada)
				if lit < 2 and rng.randf() < 0.12:
					lit += 1
					var lb := Node3D.new()
					lb.set_script(LightBeacon)
					lb.owner_id = "janela_lumen_%d_%d" % [int(x), int(z)]
					lb.energy = 0.35
					lb.light_range = 3.0
					lb.position = Vector3(x + 1.0, 2.6, z + face * (d * 0.5 + 0.25))
					root.add_child(lb)
			z += 6.0
		x += 5.0

## Obra (roteiro §15: "novas construções ocupam os campos que antes eram
## vazios"): alicerce de pedra, paredes pela metade, a armação de madeira nova
## (clara) por cima, andaime de varas com tábuas de um lado, escada encostada,
## pilhas de tábuas e de pedra cortada. A cidade está crescendo.
const NEW_WOOD := Color(0.7, 0.54, 0.34)

static func _obra(root: Node3D, p: Vector2, rng: RandomNumberGenerator, w := 4.8, d := 5.6) -> void:
	var y0 := Gen.height(p.x, p.y)
	Props._mesh(root, LowPoly.masonry(Vector3(w + 0.3, 0.5, d + 0.3), WALL.darkened(0.15), rng.randi(), false), Vector3(p.x, y0 + 0.2, p.y), M_WALL)
	Props._solid(root, Vector3(p.x, y0 + 0.2, p.y), Vector3(w + 0.3, 0.5, d + 0.3))
	# paredes subindo: cada lado numa altura (um fica só no alicerce: a entrada)
	var open_side := rng.randi() % 4
	for side in 4:
		if side == open_side:
			continue
		var along_x := side < 2
		var ln := w if along_x else d
		var ht := rng.randf_range(0.8, 2.8)
		var part := rng.randf_range(0.55, 1.0)
		var off := (ln * (1.0 - part)) * 0.5 * (1.0 if rng.randf() < 0.5 else -1.0)
		var c := Vector3(p.x + (off if along_x else (w * 0.5 - 0.2) * (1.0 if side == 2 else -1.0)), y0 + 0.45 + ht * 0.5,
			p.y + ((d * 0.5 - 0.2) * (1.0 if side == 0 else -1.0) if along_x else off))
		var sz := Vector3(ln * part, ht, 0.4) if along_x else Vector3(0.4, ht, ln * part)
		Props._mesh(root, LowPoly.masonry(sz, WALL.darkened(rng.randf_range(0.0, 0.1)), rng.randi(), false), c, M_WALL)
		Props._solid(root, c, sz)
	# armação de madeira nova: esteios nos cantos e vigas por cima
	var top := y0 + 4.6
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			Props._mesh(root, Props._box_mesh(Vector3(0.2, top - y0, 0.2), NEW_WOOD), Vector3(p.x + cx * (w * 0.5 - 0.15), (top + y0) * 0.5, p.y + cz * (d * 0.5 - 0.15)), M_WOOD)
	for cz in [-1.0, 1.0]:
		Props._mesh(root, Props._box_mesh(Vector3(w, 0.2, 0.2), NEW_WOOD.darkened(0.05)), Vector3(p.x, top, p.y + cz * (d * 0.5 - 0.15)), M_WOOD)
	for cx in [-1.0, 1.0]:
		Props._mesh(root, Props._box_mesh(Vector3(0.2, 0.2, d), NEW_WOOD.darkened(0.05)), Vector3(p.x + cx * (w * 0.5 - 0.15), top, p.y), M_WOOD)
	# caibros do telhado (só alguns já postos)
	for k in rng.randi_range(2, 4):
		var rz := p.y - d * 0.5 + 0.5 + k * 1.4
		for sx in [-1.0, 1.0]:
			var raf := Props._mesh(root, Props._box_mesh(Vector3(w * 0.58, 0.12, 0.12), NEW_WOOD), Vector3(p.x + sx * w * 0.24, top + 0.8, rz), M_WOOD)
			raf.rotation.z = sx * -0.6
	# andaime de varas na frente (z+), duas plataformas de tábua e travessas em X
	var fz := p.y + d * 0.5 + 0.9
	var nx := 4
	for i in nx:
		var px := p.x - w * 0.5 + i * w / (nx - 1)
		for dz in [0.0, 0.8]:
			Props._mesh(root, Props._box_mesh(Vector3(0.1, 4.2, 0.1), NEW_WOOD.darkened(0.2)), Vector3(px, y0 + 2.1, fz + dz - 0.4), M_WOOD)
	for lv in [1.6, 3.2]:
		Props._mesh(root, LowPoly.planks(Vector3(w + 0.3, 0.06, 0.85), NEW_WOOD.darkened(0.1), rng.randi()), Vector3(p.x, y0 + lv, fz), M_WOOD)
	for i in nx - 1:
		var bx := p.x - w * 0.5 + (i + 0.5) * w / (nx - 1)
		var br := Props._mesh(root, Props._box_mesh(Vector3(w / (nx - 1) * 1.15, 0.07, 0.07), NEW_WOOD.darkened(0.25)), Vector3(bx, y0 + 0.8, fz + 0.42), M_WOOD)
		br.rotation.z = 0.8 if i % 2 == 0 else -0.8
	# escada encostada no andaime
	var lad := Node3D.new()
	lad.position = Vector3(p.x + w * 0.5 + 0.4, y0, fz + 0.6)
	lad.rotation.x = -0.25
	root.add_child(lad)
	for sx in [-0.22, 0.22]:
		var rail := Props._mesh(lad, Props._box_mesh(Vector3(0.06, 3.4, 0.06), NEW_WOOD.darkened(0.15)), Vector3(sx, 1.7, 0), M_WOOD)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 9:
		Props._mesh(lad, Props._box_mesh(Vector3(0.44, 0.04, 0.05), NEW_WOOD.darkened(0.15)), Vector3(0, 0.3 + k * 0.36, 0), M_WOOD)
	# pilha de tábuas e pilha de pedra cortada do lado
	var side_x := p.x - w * 0.5 - 1.3
	for k in rng.randi_range(5, 9):
		var lay := k / 3
		Props._mesh(root, Props._box_mesh(Vector3(0.28, 0.1, 2.6), NEW_WOOD.lerp(Color(0.6, 0.45, 0.3), rng.randf() * 0.5)), Vector3(side_x + (k % 3) * 0.3 - 0.3, y0 + 0.08 + lay * 0.11, p.y - 0.6 + rng.randf_range(-0.1, 0.1)), M_WOOD, rng.randf_range(-0.05, 0.05))
	Props._solid(root, Vector3(side_x, y0 + 0.2, p.y - 0.6), Vector3(1.0, 0.4, 2.6))
	for k in rng.randi_range(4, 7):
		var bsz := Vector3(rng.randf_range(0.45, 0.7), rng.randf_range(0.3, 0.4), rng.randf_range(0.35, 0.5))
		Props._mesh(root, LowPoly.masonry(bsz, WALL.lightened(rng.randf_range(0.0, 0.12)), rng.randi(), false), Vector3(side_x + rng.randf_range(-0.5, 0.5), y0 + bsz.y * 0.5 + (0.35 if k > 3 else 0.0), p.y + 1.6 + rng.randf_range(-0.5, 0.5)), M_WALL, rng.randf() * 0.4)
	Props._solid(root, Vector3(side_x, y0 + 0.3, p.y + 1.6), Vector3(1.2, 0.6, 1.0))

## Casa antiga de Aren e Mara: casa baixa, quintal com cerca, a árvore no fundo.
static func _casa_antiga(root: Node3D, p: Vector2) -> void:
	var h := 3.8
	Props._mesh(root, LowPoly.masonry(Vector3(5.0, h, 4.6), Color(0.66, 0.6, 0.5), 3301), Vector3(p.x + 2.5, h * 0.5 - 0.05, p.y), M_WALL)
	Props._mesh(root, LowPoly.gable_roof(Vector3(5.0, 1.8, 4.6), Color(0.46, 0.3, 0.2), 3302), Vector3(p.x + 2.5, h + 0.9, p.y), M_WALL)
	Props._solid(root, Vector3(p.x + 2.5, h * 0.5, p.y), Vector3(5.0, h, 4.6))
	Props._mesh(root, Props._box_mesh(Vector3(0.08, 1.9, 1.0), Color(0.12, 0.08, 0.06)), Vector3(p.x - 0.03, 0.95, p.y + 1.0), M_DARK)
	# quintal: cerca baixa com portão aberto para a rua transversal
	for k in 7:
		var q := p + Vector2(-5.6 + k * 0.9, 3.6)
		Props._mesh(root, Props._box_mesh(Vector3(0.08, 0.8, 0.08), Color(0.4, 0.3, 0.2)), Vector3(q.x, 0.4, q.y), M_WOOD)
	Props._mesh(root, Props._box_mesh(Vector3(5.6, 0.06, 0.06), Color(0.4, 0.3, 0.2)), Vector3(p.x - 2.9, 0.65, p.y + 3.6), M_WOOD)
	Props._solid(root, Vector3(p.x - 2.9, 0.4, p.y + 3.6), Vector3(5.6, 0.8, 0.15))
	# a árvore no fundo do quintal
	var t := p + Vector2(-3.8, -1.4)
	Props._mesh(root, LowPoly.drums(0.28, 3.0, Color(0.3, 0.22, 0.15), 3303), Vector3(t.x, 1.5, t.y), M_WOOD)
	for k in 4:
		var a := k * TAU / 4.0
		var crown := Props._mesh(root, LowPoly.rock(1.4, Color(0.18, 0.32, 0.18), 3310 + k, 0.1), Vector3(t.x + cos(a) * 0.9, 3.6 + (k % 2) * 0.4, t.y + sin(a) * 0.9), M_TREE)
		crown.scale = Vector3(1.0, 0.8, 1.0)
	Props._solid(root, Vector3(t.x, 1.5, t.y), Vector3(0.6, 3.0, 0.6))
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Arvore"
	it.knot = "cap3_arvore"
	it.prompt = "olhar a árvore"
	it.reach = 1.6
	it.position = Vector3(t.x + 0.8, 1.0, t.y + 0.6)
	root.add_child(it)
	# varal e um brinquedo de criança
	Props._mesh(root, Props._box_mesh(Vector3(3.0, 0.03, 0.03), Color(0.6, 0.6, 0.55)), Vector3(p.x - 2.0, 1.6, p.y + 0.6), M_WOOD)
	Props._mesh(root, Props._box_mesh(Vector3(0.9, 0.6, 0.03), Color(0.8, 0.78, 0.7)), Vector3(p.x - 1.6, 1.3, p.y + 0.6), M_CLOTH)

## Oficina de instrumentos (Neris): fachada com balcão, toldo e placa.
static func _oficina(root: Node3D, p: Vector2) -> void:
	Props._mesh(root, LowPoly.masonry(Vector3(6.0, 5.0, 5.0), WALL.darkened(0.05), 3401), Vector3(p.x, 2.45, p.y + 2.5), M_WALL)
	Props._mesh(root, LowPoly.gable_roof(Vector3(6.0, 1.8, 5.0), ROOF, 3402), Vector3(p.x, 5.9, p.y + 2.5), M_WALL)
	Props._solid(root, Vector3(p.x, 2.5, p.y + 2.5), Vector3(6.0, 5.0, 5.0))
	var awn := Props._mesh(root, LowPoly.planks(Vector3(5.0, 0.06, 1.6), Color(0.45, 0.3, 0.2), 3403), Vector3(p.x, 2.7, p.y - 0.6), M_WOOD)
	awn.rotation.x = 0.25
	Props._mesh(root, LowPoly.planks(Vector3(3.0, 0.9, 0.6), Color(0.38, 0.27, 0.18), 3404), Vector3(p.x, 0.45, p.y - 0.4), M_WOOD)
	Props._solid(root, Vector3(p.x, 0.45, p.y - 0.4), Vector3(3.0, 0.9, 0.6))
	# placa: uma bússola pintada
	Props._mesh(root, Props._box_mesh(Vector3(1.2, 0.8, 0.05), Color(0.75, 0.62, 0.35)), Vector3(p.x + 2.2, 3.4, p.y - 0.1), M_CLOTH)

## Arquivo: prédio largo de pedra clara com colunas, de frente para a rua.
static func _arquivo(root: Node3D, p: Vector2) -> void:
	Props._mesh(root, LowPoly.masonry(Vector3(7.0, 7.0, 11.0), Color(0.72, 0.7, 0.64), 3501), Vector3(p.x + 1.0, 3.45, p.y), M_WALL)
	var roof := Props._mesh(root, LowPoly.gable_roof(Vector3(11.0, 2.2, 7.0), ROOF.darkened(0.1), 3502), Vector3(p.x + 1.0, 8.1, p.y), M_WALL)
	roof.rotation.y = PI * 0.5
	Props._solid(root, Vector3(p.x + 1.0, 3.5, p.y), Vector3(7.0, 7.0, 11.0))
	for k in 4:
		var z := p.y - 3.6 + k * 2.4
		Props._mesh(root, LowPoly.drums(0.3, 5.0, Color(0.78, 0.76, 0.7), 3510 + k), Vector3(p.x - 3.2, 2.5, z), M_WALL)
		Props._solid(root, Vector3(p.x - 3.2, 2.5, z), Vector3(0.6, 5.0, 0.6))
	Props._mesh(root, Props._box_mesh(Vector3(0.1, 2.6, 1.8), Color(0.1, 0.07, 0.05)), Vector3(p.x - 2.48, 1.3, p.y), M_DARK)

## Porto: cais de pedra, píer de tábuas e os armazéns militares (com as fitas
## dos moradores). A escolha da Cena 4 (cap3.porto) muda o primeiro armazém.
static func _porto(root: Node3D, p: Vector2) -> void:
	var decision := str(NarrativeState.get_flag("cap3.porto", ""))
	# mureta do cais (real, baixa) ao longo da água
	var x := Gen.LUMEN_X + 1.0
	while x < Gen.LUMEN_X + 48.0:
		if absf(x - 326.0) > 2.0:
			Props._mesh(root, LowPoly.masonry(Vector3(4.0, 0.7, 0.6), Color(0.5, 0.48, 0.44), int(x)), Vector3(x + 2.0, 0.3, QUAY_Z + 0.3), M_WALL)
			Props._solid(root, Vector3(x + 2.0, 0.35, QUAY_Z + 0.3), Vector3(4.0, 0.7, 0.6))
		x += 4.0
	# píer saindo da rua transversal
	Props._mesh(root, LowPoly.planks(Vector3(2.4, 0.12, 3.4), Color(0.42, 0.33, 0.22), 3601), Vector3(325.0, 0.1, QUAY_Z + 1.9), M_WOOD)
	Props._solid(root, Vector3(325.0, -0.3, QUAY_Z + 1.9), Vector3(2.4, 0.8, 3.4))
	# armazéns
	for k in 2:
		if k == 0 and decision == "demolir":
			Props._mesh(root, LowPoly.planks(Vector3(9.0, 0.05, 6.0), Color(0.4, 0.38, 0.35), 3610), Vector3(p.x - 2.0, 0.03, p.y - 6.0), M_STONE)
			continue
		var c := Vector2(p.x - 2.0 + k * 11.0, p.y - 6.0)
		Props._mesh(root, LowPoly.masonry(Vector3(9.0, 5.5, 6.0), Color(0.46, 0.44, 0.4), 3620 + k), Vector3(c.x, 2.7, c.y), M_WALL)
		Props._mesh(root, LowPoly.gable_roof(Vector3(9.0, 2.0, 6.0), Color(0.3, 0.28, 0.26), 3630 + k), Vector3(c.x, 6.5, c.y), M_WALL)
		Props._solid(root, Vector3(c.x, 2.75, c.y), Vector3(9.0, 5.5, 6.0))
		Props._mesh(root, Props._box_mesh(Vector3(2.4, 3.0, 0.08), Color(0.14, 0.1, 0.08)), Vector3(c.x, 1.5, c.y + 3.03), M_DARK)
		# fitas dos moradores (mais fitas se Aren ficou com eles)
		var n := 2 if decision != "preservar" else 5
		for f in n:
			var rib := Props._mesh(root, Props._box_mesh(Vector3(0.12, 0.9, 0.02), Color(0.8, 0.75, 0.6)), Vector3(c.x - 1.0 + f * 0.5, 2.0, c.y + 3.08), M_CLOTH)
			rib.rotation.z = 0.12 * (f - 2)

## Água do porto (o rio passa diante da cidade).
static func _harbor_water(root: Node3D) -> void:
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(56.0, 8.0)
	water.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("flow", Vector2(0.4, 0.0))
	water.material_override = sm
	water.position = Vector3(Gen.LUMEN_X + 28.0, -0.6, QUAY_Z + 4.0)
	water.set_meta("ascii_material", 4)
	root.add_child(water)
