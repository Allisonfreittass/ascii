## Peças da Estrada das Cinzas e das muralhas de Lúmen (roteiro, Cap. 2 e 3).
## Funções estáticas que montam nós fora da árvore, numa thread (streaming).
## Colisão sempre na própria peça: nada de parede invisível.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")

const M_STONE := 2
const M_WOOD := 3
const M_WALL := 11
const M_CLIFF := 25
const M_WATER := 4
const M_CLOTH := 12
const M_DARK := 9
const M_TREE := 10

const STONE := Color(0.5, 0.48, 0.45)
const WOOD := Color(0.36, 0.27, 0.18)
const CHAR := Color(0.12, 0.1, 0.08)

static func _mesh(root: Node3D, mesh: Mesh, pos: Vector3, mid: int, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot_y
	mi.set_meta("ascii_material", mid)
	root.add_child(mi)
	return mi

static func _box_mesh(size: Vector3, col: Color) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	bm.material = m
	return bm

static func _solid(root: Node3D, pos: Vector3, size: Vector3, rot_y := 0.0) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	b.position = pos
	b.rotation.y = rot_y
	root.add_child(b)

static func _ground(x: float, z: float) -> float:
	return Gen.height(x, z)

## Parede de alvenaria quebrada (vista e colisão).
static func _wall_piece(root: Node3D, c: Vector2, size: Vector3, rot: float, seed: int, col := STONE) -> void:
	var y := _ground(c.x, c.y)
	_mesh(root, LowPoly.masonry(size, col, seed), Vector3(c.x, y + size.y * 0.5 - 0.1, c.y), M_STONE, rot)
	_solid(root, Vector3(c.x, y + size.y * 0.5, c.y), size, rot)

## Árvore morta: tronco carbonizado e dois galhos.
static func dead_tree(root: Node3D, p: Vector2, rng: RandomNumberGenerator) -> void:
	var y := _ground(p.x, p.y)
	var h := rng.randf_range(2.5, 4.5)
	_mesh(root, LowPoly.drums(0.16, h, CHAR, rng.randi()), Vector3(p.x, y + h * 0.5, p.y), M_DARK, rng.randf() * TAU)
	for k in 2:
		var b := MeshInstance3D.new()
		b.mesh = _box_mesh(Vector3(0.08, rng.randf_range(0.8, 1.4), 0.08), CHAR)
		b.position = Vector3(p.x, y + h * rng.randf_range(0.55, 0.85), p.y)
		b.rotation = Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * TAU, rng.randf_range(0.5, 1.0) * (1.0 if k == 0 else -1.0))
		b.set_meta("ascii_material", M_DARK)
		root.add_child(b)
	_solid(root, Vector3(p.x, y + 1.0, p.y), Vector3(0.35, 2.0, 0.35))

# ------------------------------------------------------------------ lugares

static func build_landmark(root: Node3D, lm: Dictionary) -> void:
	var p := Gen.landmark_pos(lm)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(lm.id)
	match String(lm.id):
		"posto":
			_posto(root, p, rng)
		"carroca":
			_carroca(root, p, rng)
		"cemiterio":
			_cemiterio(root, p, rng)
		"ruinas_cardo":
			_ruinas(root, p, rng)
		"mina":
			_mina(root, p, rng)

## Posto militar destruído: paliçada queimada, torre caída, estandarte rasgado.
static func _posto(root: Node3D, p: Vector2, rng: RandomNumberGenerator) -> void:
	for i in 14:
		var a := TAU * i / 14.0
		if i == 10 or i == 11:
			continue   # brecha virada para a estrada
		var q := p + Vector2(cos(a), sin(a)) * 5.5
		var y := _ground(q.x, q.y)
		var h := rng.randf_range(0.8, 2.4) if rng.randf() < 0.7 else 0.4
		var s := _mesh(root, _box_mesh(Vector3(0.28, h, 0.28), CHAR.lightened(0.08)), Vector3(q.x, y + h * 0.5, q.y), M_WOOD)
		s.rotation.z = rng.randf_range(-0.25, 0.25)
		_solid(root, Vector3(q.x, y + h * 0.5, q.y), Vector3(0.3, h, 0.3))
	# torre de vigia tombada
	var y0 := _ground(p.x, p.y)
	var tower := _mesh(root, _box_mesh(Vector3(0.9, 0.9, 5.0), WOOD.darkened(0.3)), Vector3(p.x + 1.0, y0 + 0.45, p.y - 0.5), M_WOOD, 0.6)
	tower.rotation.x = 0.08
	_solid(root, tower.position, Vector3(0.9, 0.9, 5.0), 0.6)
	# mastro com o estandarte rasgado
	_mesh(root, _box_mesh(Vector3(0.12, 3.2, 0.12), WOOD), Vector3(p.x - 2.0, y0 + 1.6, p.y + 1.5), M_WOOD)
	var flag := _mesh(root, _box_mesh(Vector3(0.7, 0.9, 0.04), Color(0.4, 0.13, 0.11)), Vector3(p.x - 1.6, y0 + 2.7, p.y + 1.5), M_CLOTH)
	flag.rotation.z = 0.15
	# caixas e cinzas de fogueira
	for k in 3:
		var c := p + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3))
		_mesh(root, LowPoly.planks(Vector3(0.9, 0.5, 0.7), WOOD, rng.randi()), Vector3(c.x, _ground(c.x, c.y) + 0.25, c.y), M_WOOD, rng.randf() * TAU)

## A carroça de Elian, com uma roda fora (ele está consertando).
static func _carroca(root: Node3D, p: Vector2, rng: RandomNumberGenerator) -> void:
	var y := _ground(p.x, p.y)
	var rot := 0.15
	_mesh(root, LowPoly.planks(Vector3(2.6, 0.12, 1.4), WOOD, 501), Vector3(p.x, y + 0.75, p.y), M_WOOD, rot)
	for sx in [-1.0, 1.0]:
		_mesh(root, _box_mesh(Vector3(2.6, 0.45, 0.08), WOOD.darkened(0.15)), Vector3(p.x, y + 1.0, p.y + sx * 0.66), M_WOOD, rot)
	# uma roda no lugar e a outra encostada
	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.48
	wheel.bottom_radius = 0.48
	wheel.height = 0.1
	wheel.radial_segments = 10
	var wm := StandardMaterial3D.new()
	wm.albedo_color = WOOD.darkened(0.2)
	wheel.material = wm
	var w1 := _mesh(root, wheel, Vector3(p.x + 0.7, y + 0.48, p.y + 0.78), M_WOOD, rot)
	w1.rotation.x = PI * 0.5
	var w2 := _mesh(root, wheel, Vector3(p.x - 1.6, y + 0.45, p.y + 1.4), M_WOOD, rot + 0.4)
	w2.rotation.x = PI * 0.5 - 0.35
	_mesh(root, _box_mesh(Vector3(0.4, 0.3, 0.4), WOOD.darkened(0.3)), Vector3(p.x - 0.7, y + 0.28, p.y + 0.6), M_WOOD)   # calço
	_solid(root, Vector3(p.x, y + 0.7, p.y), Vector3(2.7, 1.4, 1.5), rot)

## Cemitério improvisado: cruzes de galho, montes de terra, uma cerca baixa.
static func _cemiterio(root: Node3D, p: Vector2, rng: RandomNumberGenerator) -> void:
	for row in 3:
		for k in 5:
			var q := p + Vector2(-4.0 + k * 2.0 + rng.randf_range(-0.3, 0.3), -2.5 + row * 2.4)
			var y := _ground(q.x, q.y)
			var mound := _mesh(root, LowPoly.rock(0.55, Color(0.22, 0.18, 0.14), rng.randi(), 0.7), Vector3(q.x, y - 0.05, q.y + 0.6), M_STONE)
			mound.scale = Vector3(0.9, 0.35, 1.5)
			var tilt := rng.randf_range(-0.15, 0.15)
			var post := _mesh(root, _box_mesh(Vector3(0.08, 1.1, 0.08), WOOD), Vector3(q.x, y + 0.55, q.y), M_WOOD)
			post.rotation.z = tilt
			var bar := _mesh(root, _box_mesh(Vector3(0.55, 0.07, 0.07), WOOD), Vector3(q.x, y + 0.8, q.y), M_WOOD)
			bar.rotation.z = tilt
	for k in 9:
		var q2 := p + Vector2(-5.5 + k * 1.4, 4.4)
		_mesh(root, _box_mesh(Vector3(0.08, 0.7, 0.08), WOOD.darkened(0.2)), Vector3(q2.x, _ground(q2.x, q2.y) + 0.35, q2.y), M_WOOD)
	_mesh(root, _box_mesh(Vector3(11.2, 0.06, 0.06), WOOD.darkened(0.2)), Vector3(p.x, _ground(p.x, p.y + 4.4) + 0.55, p.y + 4.4), M_WOOD)
	_solid(root, Vector3(p.x, _ground(p.x, p.y + 4.4) + 0.4, p.y + 4.4), Vector3(11.2, 0.8, 0.2))

## Ruínas de Cardo (o povoado do mapa antigo): casas sem teto, chaminés.
static func _ruinas(root: Node3D, p: Vector2, rng: RandomNumberGenerator) -> void:
	for k in 5:
		var c := p + Vector2(-7.0 + k * 3.6, rng.randf_range(-4.0, 4.0))
		var rot := rng.randf_range(-0.3, 0.3)
		var w := rng.randf_range(2.6, 3.4)
		var d := rng.randf_range(2.4, 3.0)
		var hh := rng.randf_range(1.0, 2.6)
		# três paredes de alturas diferentes (a quarta caiu)
		var b := Basis(Vector3.UP, rot)
		_wall_piece(root, c + Vector2(b.z.x, b.z.z) * (-d * 0.5), Vector3(w, hh, 0.35), rot, rng.randi())
		_wall_piece(root, c + Vector2(b.x.x, b.x.z) * (-w * 0.5), Vector3(0.35, hh * 0.7, d), rot, rng.randi())
		_wall_piece(root, c + Vector2(b.x.x, b.x.z) * (w * 0.5), Vector3(0.35, hh * 0.45, d * 0.6), rot, rng.randi())
		if rng.randf() < 0.6:
			_wall_piece(root, c + Vector2(b.x.x, b.x.z) * (-w * 0.3) + Vector2(b.z.x, b.z.z) * (-d * 0.5), Vector3(0.7, hh + 1.4, 0.7), rot, rng.randi(), STONE.darkened(0.2))
		for j in 3:
			var q := c + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
			_mesh(root, LowPoly.rock(rng.randf_range(0.2, 0.4), STONE, rng.randi()), Vector3(q.x, _ground(q.x, q.y), q.y), M_STONE)

## Mina inundada: boca escura na encosta, escoras, água parada na frente.
static func _mina(root: Node3D, p: Vector2, rng: RandomNumberGenerator) -> void:
	var y := _ground(p.x, p.y)
	# encosta de rocha atrás (norte)
	_mesh(root, LowPoly.crag(Vector3(10.0, 5.0, 4.0), Color(0.46, 0.42, 0.37), 611), Vector3(p.x, y + 2.3, p.y - 4.0), M_CLIFF)
	_solid(root, Vector3(p.x, y + 2.5, p.y - 4.0), Vector3(10.0, 5.0, 4.0))
	# boca da mina e escoras
	_mesh(root, _box_mesh(Vector3(2.0, 2.2, 0.2), Color(0.01, 0.01, 0.012)), Vector3(p.x, y + 1.1, p.y - 1.95), M_DARK)
	for sx in [-1.15, 1.15]:
		_mesh(root, _box_mesh(Vector3(0.25, 2.5, 0.25), WOOD), Vector3(p.x + sx, y + 1.25, p.y - 1.8), M_WOOD)
	_mesh(root, _box_mesh(Vector3(2.8, 0.25, 0.3), WOOD), Vector3(p.x, y + 2.5, p.y - 1.8), M_WOOD)
	# água parada que saiu da mina (espelho, como as poças)
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5.0, 3.0)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.03, 0.05, 0.07)
	wm.roughness = 0.1
	pm.material = wm
	water.mesh = pm
	water.position = Vector3(p.x, y + 0.03, p.y + 0.4)
	water.set_meta("ascii_material", 22)
	root.add_child(water)
	# vagonete virado
	var cart := _mesh(root, _box_mesh(Vector3(1.0, 0.6, 0.7), Color(0.28, 0.24, 0.2)), Vector3(p.x + 3.2, y + 0.3, p.y + 0.5), M_WOOD, 0.4)
	cart.rotation.z = 1.2
	_solid(root, Vector3(p.x + 3.2, y + 0.35, p.y + 0.5), Vector3(1.0, 0.7, 0.7), 0.4)

# ------------------------------------------------------------------ Lúmen

## Trecho das muralhas de Lúmen dentro do chunk r: muralha nova em x = LUMEN_X,
## do rio à serra, torres a cada 14 m, portão na estrada. Atrás, telhados.
static func build_lumen(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var lx := Gen.LUMEN_X
	var gate_z := Gen.road_z(lx)
	if r.position.x <= lx + 1.5 and r.end.x >= lx - 1.5:
		var z := maxf(r.position.y, Gen.NORTH_Z - 4.0)
		var z_end := minf(r.end.y, Gen.Z0 - 0.5)
		var seg := 6.0
		while z < z_end - 0.01:
			var z1 := minf(z + seg, z_end)
			var mid := (z + z1) * 0.5
			if absf(mid - gate_z) > 3.0 and not (z < gate_z + 3.0 and z1 > gate_z - 3.0):
				var size := Vector3(2.0, 7.0, z1 - z)
				_mesh(root, LowPoly.masonry(size, Color(0.58, 0.56, 0.52), int(mid * 7)), Vector3(lx, 3.4, mid), M_WALL)
				var mer := MeshInstance3D.new()
				mer.mesh = LowPoly.merlons(z1 - z, 2.0, Color(0.58, 0.56, 0.52), int(mid * 3))
				mer.position = Vector3(lx, 6.95, mid)
				mer.rotation.y = PI * 0.5
				mer.set_meta("ascii_material", M_WALL)
				root.add_child(mer)
				_solid(root, Vector3(lx, 3.5, mid), size)
			z = z1
		# torres (incluindo as duas do portão)
		var tz := floorf(r.position.y / 14.0) * 14.0
		while tz < r.end.y:
			if tz > Gen.NORTH_Z - 4.0 and tz < Gen.Z0 - 1.0 and absf(tz - gate_z) > 6.0:
				_tower(root, Vector3(lx, 0, tz), 3.0, 9.5)
			tz += 14.0
		if gate_z > r.position.y - 4.0 and gate_z < r.end.y + 4.0:
			for sz in [-3.6, 3.6]:
				_tower(root, Vector3(lx, 0, gate_z + sz), 3.4, 10.0)
			# arco sobre o portão
			_mesh(root, LowPoly.masonry(Vector3(2.4, 2.2, 4.0), Color(0.6, 0.58, 0.54), 991), Vector3(lx, 6.6, gate_z), M_WALL)
	# a cidade atrás da muralha: telhados (vistos por cima da muralha)
	if r.end.x > lx + 3.0:
		var n := 0
		for i in 40:
			var q := Vector2(rng.randf_range(maxf(r.position.x, lx + 6.0), r.end.x), rng.randf_range(r.position.y, r.end.y))
			if q.y < Gen.NORTH_Z or q.y > Gen.Z0 - 2.0 or absf(q.y - gate_z) < 9.0 and q.x < lx + 16.0:
				continue
			var h := rng.randf_range(4.0, 7.5)
			var w := rng.randf_range(3.0, 4.5)
			_mesh(root, LowPoly.masonry(Vector3(w, h, w), Color(0.62, 0.58, 0.5), rng.randi()), Vector3(q.x, h * 0.5, q.y), M_WALL)
			var roof := _mesh(root, LowPoly.gable_roof(Vector3(w, 1.8, w), Color(0.5, 0.24, 0.17), rng.randi()), Vector3(q.x, h + 0.9, q.y), M_WALL)
			roof.rotation.y = PI * 0.5 * (n % 2)
			_solid(root, Vector3(q.x, h * 0.5, q.y), Vector3(w, h, w))
			n += 1

static func _tower(root: Node3D, at: Vector3, side: float, h: float) -> void:
	_mesh(root, LowPoly.masonry(Vector3(side, h, side), Color(0.56, 0.54, 0.5), int(at.z * 13)), at + Vector3(0, h * 0.5 - 0.1, 0), M_WALL)
	_mesh(root, LowPoly.pyramid_roof(Vector3(side + 0.4, 2.6, side + 0.4), Color(0.48, 0.22, 0.16), int(at.z * 5)), at + Vector3(0, h + 1.3, 0), M_WALL)
	_solid(root, at + Vector3(0, h * 0.5, 0), Vector3(side, h, side))
