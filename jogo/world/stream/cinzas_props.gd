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
	_mesh(root, LowPoly.drums(0.16, h, CHAR.lightened(0.12), rng.randi()), Vector3(p.x, y + h * 0.5, p.y), M_WOOD, rng.randf() * TAU)
	for k in 2:
		var b := MeshInstance3D.new()
		b.mesh = _box_mesh(Vector3(0.08, rng.randf_range(0.8, 1.4), 0.08), CHAR)
		b.position = Vector3(p.x, y + h * rng.randf_range(0.55, 0.85), p.y)
		b.rotation = Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * TAU, rng.randf_range(0.5, 1.0) * (1.0 if k == 0 else -1.0))
		b.set_meta("ascii_material", M_WOOD)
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
	# o interior fica em world/stream/lumen_city.gd

static func _tower(root: Node3D, at: Vector3, side: float, h: float) -> void:
	_mesh(root, LowPoly.masonry(Vector3(side, h, side), Color(0.56, 0.54, 0.5), int(at.z * 13)), at + Vector3(0, h * 0.5 - 0.1, 0), M_WALL)
	_mesh(root, LowPoly.pyramid_roof(Vector3(side + 0.4, 2.6, side + 0.4), Color(0.48, 0.22, 0.16), int(at.z * 5)), at + Vector3(0, h + 1.3, 0), M_WALL)
	_solid(root, at + Vector3(0, h * 0.5, 0), Vector3(side, h, side))

# ------------------------------------------------------------------ lavouras
## Lavoura abandonada (roteiro §14, "Campos abandonados"): os sulcos do arado
## ainda marcados na terra, o capim voltando em manchas, restolho seco de
## trigo (de pé e tombado), a cerca de varas com vãos, mourões tortos e
## varas caídas, e às vezes um espantalho rasgado. Ninguém colheu.
const SOIL := Color(0.3, 0.22, 0.15)
const STRAW := Color(0.72, 0.6, 0.36)

static func build_fields(root: Node3D, r: Rect2) -> void:
	for i in Gen.FIELDS.size():
		var q := Gen.field_rect(Gen.FIELDS[i])
		if r.has_point(q.get_center()):
			var rng := RandomNumberGenerator.new()
			rng.seed = 7100 + i * 31
			_field(root, q, rng, i)

static func _field(root: Node3D, q: Rect2, rng: RandomNumberGenerator, idx: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# sulcos: leiras de terra ao longo de x, a cada 0,7 m, em pedaços de 1 m
	var z := q.position.y + 0.35
	while z < q.end.y - 0.2:
		var x := q.position.x + rng.randf_range(0.0, 0.4)
		while x < q.end.x - 0.3:
			var ln := minf(rng.randf_range(0.8, 1.2), q.end.x - x)
			var y := Gen.height(x + ln * 0.5, z)
			var c := SOIL.darkened(rng.randf_range(0.0, 0.25)).lerp(Color(0.38, 0.33, 0.22), rng.randf() * 0.3)
			var hgt := rng.randf_range(0.14, 0.24)
			_ridge(st, Vector3(x + ln * 0.5, y, z + rng.randf_range(-0.03, 0.03)), Vector3(ln, hgt, 0.42), c)
			# o rego entre as leiras: terra úmida, escura (é o que desenha as linhas)
			_trough(st, Vector3(x + ln * 0.5, y + 0.012, z + 0.35), Vector2(ln + 0.1, 0.22), SOIL.darkened(0.55))
			x += ln + (rng.randf_range(0.0, 0.12) if rng.randf() < 0.92 else rng.randf_range(0.4, 1.0))
		z += 0.7
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	mi.material_override = m
	mi.set_meta("ascii_material", 5)
	root.add_child(mi)
	# restolho: tufos de talos secos nas leiras, alguns tombados
	var stalks := SurfaceTool.new()
	stalks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in int(q.size.x * q.size.y * 1.6):
		var p := Vector2(rng.randf_range(q.position.x, q.end.x), q.position.y + 0.35 + 0.7 * rng.randi_range(0, int(q.size.y / 0.7) - 1))
		var y := Gen.height(p.x, p.y) + 0.1
		var c := STRAW.darkened(rng.randf_range(0.0, 0.35))
		for j in rng.randi_range(2, 5):
			var base := Vector3(p.x + rng.randf_range(-0.12, 0.12), y, p.y + rng.randf_range(-0.08, 0.08))
			var ht := rng.randf_range(0.18, 0.5)
			var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
			if rng.randf() < 0.3:
				lean = Vector3(cos(rng.randf() * TAU), 0, sin(rng.randf() * TAU)) * ht * 0.9
				ht *= 0.25
			_stalk(stalks, base, base + Vector3(0, ht, 0) + lean, c)
	var sm := MeshInstance3D.new()
	sm.mesh = stalks.commit()
	var m2 := StandardMaterial3D.new()
	m2.vertex_color_use_as_albedo = true
	m2.vertex_color_is_srgb = true
	m2.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.material_override = m2
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sm.set_meta("ascii_material", 21)
	root.add_child(sm)
	_field_fence(root, q.grow(0.8), rng)
	if idx % 2 == 0:
		_scarecrow(root, q.get_center() + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-1.0, 1.0)), rng)

static func _ridge(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	# leira: trapézio (base larga, topo estreito), sem fundo
	var hx := s.x * 0.5
	var hb := s.z * 0.5
	var ht := s.z * 0.18
	var a := [Vector3(-hx, 0, -hb), Vector3(hx, 0, -hb), Vector3(hx, s.y, -ht), Vector3(-hx, s.y, -ht),
		Vector3(-hx, s.y, ht), Vector3(hx, s.y, ht), Vector3(hx, 0, hb), Vector3(-hx, 0, hb)]
	var faces := [[0, 3, 2, 1, -0.9], [3, 4, 5, 2, 1.0], [4, 7, 6, 5, -0.7], [0, 7, 4, 3, -1.0], [1, 2, 5, 6, -1.0]]
	for f in faces:
		var v0: Vector3 = c + (a[f[0]] as Vector3)
		var v1: Vector3 = c + (a[f[1]] as Vector3)
		var v2: Vector3 = c + (a[f[2]] as Vector3)
		var v3: Vector3 = c + (a[f[3]] as Vector3)
		var n := (v1 - v0).cross(v2 - v0).normalized()
		if n.y < -0.01:
			n = -n
		st.set_normal(n)
		st.set_color(col.lightened(0.32) if f[4] > 0.0 else col.darkened(0.3))
		for v in [v0, v1, v2, v0, v2, v3]:
			st.add_vertex(v)

static func _trough(st: SurfaceTool, c: Vector3, s: Vector2, col: Color) -> void:
	st.set_normal(Vector3.UP)
	st.set_color(col)
	var hx := s.x * 0.5
	var hz := s.y * 0.5
	for v in [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]:
		st.add_vertex(c + (v as Vector3))

static func _stalk(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	var w := 0.012
	var side := (b - a).cross(Vector3.FORWARD).normalized() * w
	if side.length() < 0.001:
		side = Vector3(w, 0, 0)
	st.set_normal(Vector3.UP)
	st.set_color(col.darkened(0.2))
	st.add_vertex(a - side)
	st.add_vertex(a + side)
	st.set_color(col)
	st.add_vertex(b)

## Cerca de varas em volta do lote: mourões a cada ~2 m (alguns tortos ou
## caídos), duas varas entre eles, com vãos onde a vara caiu ou sumiu.
static func _field_fence(root: Node3D, q: Rect2, rng: RandomNumberGenerator) -> void:
	var corners := [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]
	var gate_side := rng.randi() % 4
	for sdx in 4:
		var a: Vector2 = corners[sdx]
		var b: Vector2 = corners[(sdx + 1) % 4]
		var n := maxi(2, int(a.distance_to(b) / 2.0))
		var prev := Vector3.ZERO
		for i in n + 1:
			var t := float(i) / n
			var p := a.lerp(b, t)
			var y := Gen.height(p.x, p.y)
			if sdx == gate_side and absf(t - 0.5) < 0.2:
				prev = Vector3.ZERO
				continue   # a porteira sumiu
			var fallen := rng.randf() < 0.12
			var post := _mesh(root, _box_mesh(Vector3(0.11, 1.1, 0.11), WOOD.darkened(rng.randf_range(0.0, 0.3))), Vector3(p.x, y + 0.5, p.y), M_WOOD, rng.randf() * 0.6)
			if fallen:
				post.position.y = y + 0.06
				post.rotation = Vector3(PI * 0.5, rng.randf() * TAU, 0)
				prev = Vector3.ZERO
				continue
			post.rotation.x = rng.randf_range(-0.15, 0.15)
			post.rotation.z = rng.randf_range(-0.15, 0.15)
			var top := Vector3(p.x, y, p.y)
			if prev != Vector3.ZERO:
				for hgt in [0.45, 0.85]:
					var roll := rng.randf()
					if roll < 0.2:
						continue   # vara sumiu
					var a3: Vector3 = prev + Vector3(0, hgt, 0)
					var b3: Vector3 = top + Vector3(0, hgt, 0)
					if roll < 0.35:
						# caiu: uma ponta no chão
						a3.y = prev.y + 0.05
					var mid := (a3 + b3) * 0.5
					var rail := _mesh(root, _box_mesh(Vector3(0.06, 0.06, a3.distance_to(b3)), WOOD.lightened(rng.randf_range(0.0, 0.1))), mid, M_WOOD)
					rail.look_at_from_position(mid, b3, Vector3.UP if absf((b3 - a3).normalized().y) < 0.95 else Vector3.RIGHT)
			prev = top

## Espantalho rasgado: cruz de pau, saco de cabeça, casaco em tiras, chapéu.
static func _scarecrow(root: Node3D, p: Vector2, rng: RandomNumberGenerator) -> void:
	var y := Gen.height(p.x, p.y)
	var sc := Node3D.new()
	sc.position = Vector3(p.x, y, p.y)
	sc.rotation = Vector3(rng.randf_range(-0.1, 0.1), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
	root.add_child(sc)
	_mesh(sc, _box_mesh(Vector3(0.1, 2.0, 0.1), WOOD), Vector3(0, 1.0, 0), M_WOOD)
	_mesh(sc, _box_mesh(Vector3(1.4, 0.08, 0.08), WOOD), Vector3(0, 1.45, 0), M_WOOD)
	var coat := Color(0.32, 0.28, 0.22)
	_mesh(sc, _box_mesh(Vector3(0.5, 0.6, 0.22), coat), Vector3(0, 1.2, 0), M_CLOTH)
	for k in 5:
		var strip := _mesh(sc, _box_mesh(Vector3(0.08, rng.randf_range(0.2, 0.45), 0.02), coat.darkened(rng.randf_range(0.0, 0.3))), Vector3(-0.2 + k * 0.1, 0.8, 0.11), M_CLOTH)
		strip.rotation.z = rng.randf_range(-0.2, 0.2)
	for sx in [-1.0, 1.0]:
		var sleeve := _mesh(sc, _box_mesh(Vector3(0.45, 0.16, 0.16), coat.lightened(0.05)), Vector3(sx * 0.45, 1.42, 0), M_CLOTH)
		sleeve.rotation.z = sx * -0.12
		_mesh(sc, _box_mesh(Vector3(0.06, 0.22, 0.04), STRAW), Vector3(sx * 0.68, 1.33, 0), M_CLOTH)
	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.36
	head.radial_segments = 8
	head.rings = 4
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.7, 0.6, 0.42)
	head.material = hm
	_mesh(sc, head, Vector3(0, 1.72, 0), M_CLOTH)
	var hat := CylinderMesh.new()
	hat.top_radius = 0.12
	hat.bottom_radius = 0.3
	hat.height = 0.14
	hat.radial_segments = 10
	var hm2 := StandardMaterial3D.new()
	hm2.albedo_color = Color(0.25, 0.2, 0.15)
	hat.material = hm2
	var hmi := _mesh(sc, hat, Vector3(0.02, 1.9, 0), M_CLOTH)
	hmi.rotation.z = 0.2
	# um corvo pousado no braço
	if rng.randf() < 0.6:
		_mesh(sc, _box_mesh(Vector3(0.1, 0.12, 0.22), Color(0.05, 0.05, 0.06)), Vector3(0.55, 1.56, 0), M_DARK)
