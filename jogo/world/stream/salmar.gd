## Costa de Salmar (roteiro, Cap. 6). Montada nos chunks. A vila de
## pescadores (casas caiadas, redes, a banca da comerciante), os barcos na
## praia, o mar, o farol no promontório com a escada em espiral por fora até
## o topo (onde Mara trabalha), a casa de Mara e a casa de hóspedes com a mesa
## dos dois mapas (Cena 6).
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")

const WHITE := Color(0.82, 0.8, 0.74)
const ROOF := Color(0.36, 0.3, 0.26)
const WOOD := Color(0.4, 0.31, 0.21)

const TOWER_R := 2.3
const TOWER_H := 10.0
const MARA_HOUSE := Vector2(486.0, -146.0)
const GUEST_HOUSE := Vector2(474.0, -139.0)
## Topo do farol: onde Mara está até a Cena 1.
static func top() -> Vector3:
	return Vector3(Gen.FAROL.x, Gen.height(Gen.FAROL.x, Gen.FAROL.y) + TOWER_H + 0.2, Gen.FAROL.y)

static func places() -> Array:
	return [
		{"id": "vila", "nome": "Salmar", "p": Vector2(450.0, -128.0)},
		{"id": "praia", "nome": "A praia", "p": Vector2(450.0, -160.0)},
		{"id": "farol", "nome": "O farol de Salmar", "p": Gen.FAROL},
		{"id": "casa_mara", "nome": "A casa de Mara", "p": MARA_HOUSE},
	]

static func _civ(c: Color) -> Dictionary:
	return {"material": 24, "elmo": "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": c, "MAIL": c.darkened(0.2), "PLATE": c.darkened(0.4)}}

static func mara_look() -> Dictionary:
	return {"material": 23, "roupa": "civil", "fixo": true, "elmo": "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cabelo_longo": true, "cores": {"WHITE": Color(0.42, 0.46, 0.5), "MAIL": Color(0.5, 0.42, 0.3), "PLATE": Color(0.34, 0.26, 0.18)}}

static func npcs() -> Array:
	return [
		{"nome": "Pescador", "p": Vector2(446.0, -157.0), "rot": PI, "knot": "cap6_pescador", "prompt": "falar com o pescador", "look": _civ(Color(0.4, 0.42, 0.46))},
		{"nome": "Crianca", "p": Vector2(458.0, -141.0), "rot": 0.4, "knot": "cap6_crianca", "prompt": "falar com a criança", "look": _civ(Color(0.6, 0.45, 0.32))},
		{"nome": "Comerciante", "p": Vector2(441.0, -126.0), "rot": -0.5, "knot": "cap6_comerciante", "prompt": "falar com a comerciante", "look": _civ(Color(0.55, 0.32, 0.3))},
		{"nome": "Companheira", "p": Vector2(466.0, -151.0), "rot": 2.2, "knot": "cap6_companheira", "prompt": "falar com a mulher", "look": _civ(Color(0.36, 0.44, 0.38))},
	]

static func build(root: Node3D, r: Rect2) -> void:
	if r.end.y < -260.0 or r.position.y > -100.0 or r.end.x < Gen.COAST_X0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 6000 + int(r.position.x) * 7 + int(r.position.y)
	_sea(root, r)
	_shore(root, r, rng)
	var houses := [Vector2(444, -122), Vector2(452, -120), Vector2(437, -131), Vector2(456, -131), Vector2(447, -138), Vector2(434, -142)]
	for h in houses:
		if r.has_point(h):
			_house(root, h, rng, 4.0, 3.4)
	if r.has_point(Vector2(441.0, -128.0)):
		_stall(root, Vector2(441.0, -128.0))
	for k in 3:
		var b := Vector2(440.0 + k * 7.0, -163.0)
		if r.has_point(b):
			_boat(root, b, rng)
	for k in 2:
		var n := Vector2(436.0 + k * 22.0, -150.0)
		if r.has_point(n):
			_nets(root, n)
	if r.has_point(Gen.FAROL):
		_lighthouse(root)
	if r.has_point(MARA_HOUSE):
		_mara_house(root)
	if r.has_point(GUEST_HOUSE):
		_guest_house(root)

static func _sea(root: Node3D, r: Rect2) -> void:
	var z0 := maxf(r.position.y, -260.0)
	var z1 := minf(r.end.y, Gen.SEA_Z + 2.0)
	var x0 := maxf(r.position.x, Gen.COAST_X0 - 2.0)
	var x1 := minf(r.end.x, 530.0)
	if z1 <= z0 or x1 <= x0:
		return
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(x1 - x0, z1 - z0)
	water.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("flow", Vector2(0.08, 0.3))
	sm.set_shader_parameter("sparkle_density", 0.08)
	water.material_override = sm
	water.position = Vector3((x0 + x1) * 0.5, -0.6, (z0 + z1) * 0.5)
	water.set_meta("ascii_material", 4)
	root.add_child(water)

## Costa de Salmar (roteiro §20: "falésias, ... praias rochosas e um farol
## antigo"): a praia não é areia lisa. Pedras roladas na linha da água (as de
## baixo, molhadas, mais escuras), uma faixa de algas que a maré deixou, poças
## de maré cercadas de pedra (refletem o céu), e debaixo do farol a falésia:
## blocos altos de rocha caindo no mar, com rochedos soltos na água.
const ROCK_SEA := Color(0.66, 0.63, 0.57)
const WRACK := [Color(0.16, 0.2, 0.12), Color(0.24, 0.2, 0.12), Color(0.12, 0.15, 0.13)]

static func _shore(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var x0 := maxf(r.position.x, Gen.COAST_X0 + 10.0)
	var x1 := minf(r.end.x, 517.0)
	if x1 <= x0 or r.position.y > Gen.SEA_Z + 5.0 or r.end.y < Gen.SEA_Z - 20.0:
		return
	var x := x0
	while x < x1:
		var cliff := Gen.cliff_k(x) > 0.3
		# pedras roladas (de 3 a 7 por passo), as maiores mais perto da água
		for k in (0 if cliff else rng.randi_range(3, 7)):
			var z := rng.randf_range(Gen.SEA_Z - 2.5, Gen.SEA_Z + 3.8)
			var px := x + rng.randf_range(-1.0, 1.0)
			if not r.has_point(Vector2(px, z)):
				continue
			var low := 1.0 - smoothstep(Gen.SEA_Z - 1.0, Gen.SEA_Z + 3.0, z)
			var rad := rng.randf_range(0.1, 0.28) + low * rng.randf_range(0.0, 0.5)
			var col := ROCK_SEA.darkened(low * 0.25 + rng.randf() * 0.12).lerp(Color(0.72, 0.62, 0.48), rng.randf() * 0.35)
			var y := Gen.height(px, z)
			var mi := Props._mesh(root, LowPoly.rock(rad, col, rng.randi(), rng.randf_range(0.2, 0.5)), Vector3(px, y + rad * 0.15, z), 2, rng.randf() * TAU)
			mi.scale = Vector3(rng.randf_range(1.0, 1.6), rng.randf_range(0.6, 1.0), rng.randf_range(0.8, 1.3))
			mi.layers = 1 << 3
			if rad > 0.3 and z < Gen.SEA_Z + 0.4:
				mi.set_meta("rocha_mar", rad)
				mi.add_to_group("rocha_mar")
			if rad > 0.55:
				Props._solid(root, Vector3(px, y + rad * 0.4, z), Vector3(rad * 1.4, rad * 0.9, rad * 1.2))
		# a linha de algas que a maré alta deixou
		for k in (0 if cliff else rng.randi_range(2, 5)):
			var z := Gen.SEA_Z + 1.4 + sin(x * 0.4) * 0.6 + rng.randf_range(-0.4, 0.4)
			var px := x + rng.randf_range(-1.2, 1.2)
			if not r.has_point(Vector2(px, z)):
				continue
			var wm := Props._mesh(root, Props._box_mesh(Vector3(rng.randf_range(0.2, 0.6), 0.03, rng.randf_range(0.06, 0.16)), WRACK[rng.randi() % WRACK.size()]), Vector3(px, Gen.height(px, z) + 0.02, z), 21, rng.randf() * TAU)
			wm.layers = 1 << 3
			wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# poça de maré entre as pedras
		if not cliff and rng.randf() < 0.22:
			var c := Vector2(x + rng.randf_range(-0.8, 0.8), rng.randf_range(Gen.SEA_Z + 0.6, Gen.SEA_Z + 2.4))
			if r.has_point(c):
				_tide_pool(root, c, rng)
		# no pé da falésia: blocos que caíram dela, meio dentro d'água, com espuma
		if cliff and rng.randf() < 0.6:
			var z := Gen.SEA_Z + rng.randf_range(-2.2, -0.6)
			if r.has_point(Vector2(x, z)):
				var sz := Vector3(rng.randf_range(1.0, 2.2), rng.randf_range(1.0, 2.0), rng.randf_range(0.9, 1.8))
				var col := Gen.ROCK.lerp(Color(0.7, 0.66, 0.58), rng.randf_range(0.1, 0.4))
				var cm := Props._mesh(root, LowPoly.crag(sz, col, rng.randi()), Vector3(x, -1.9 + sz.y * 0.4, z), 25, rng.randf_range(-0.6, 0.6))
				cm.layers = 1 << 3
				cm.set_meta("rocha_mar", sz.x * 0.5)
				cm.add_to_group("rocha_mar")
				var fm := Props._mesh(root, Props._box_mesh(Vector3(sz.x * 1.2, 0.02, sz.z * 1.2), Color(0.9, 0.92, 0.9)), Vector3(x, -0.58, z), 4, cm.rotation.y)
				fm.layers = 1 << 3
		x += rng.randf_range(1.6, 2.8) if not cliff else rng.randf_range(2.0, 3.0)
	# rochedos soltos no mar, diante do farol
	var stacks := [Vector3(493.0, -174.0, 7.5), Vector3(506.0, -178.0, 10.0), Vector3(511.0, -171.5, 5.0), Vector3(487.0, -181.0, 4.0)]
	for st in stacks:
		if not r.has_point(Vector2(st.x, st.y)):
			continue
		var srng := RandomNumberGenerator.new()
		srng.seed = int(st.x * 13.0 + st.y)
		# rochedo: pedras empilhadas, gastas pelo mar (nada de caixa)
		var top: float = -1.6
		var rr: float = st.z * 0.2
		for k in 3:
			var rk := Props._mesh(root, LowPoly.rock(rr, Gen.ROCK.lerp(Color(0.68, 0.64, 0.56), srng.randf_range(0.1, 0.4)), srng.randi(), 0.45), Vector3(st.x + srng.randf_range(-0.4, 0.4) * rr, top + rr * 0.6, st.y + srng.randf_range(-0.3, 0.3) * rr), 25, srng.randf() * TAU)
			rk.scale = Vector3(1.0, 1.35, srng.randf_range(0.7, 1.0))
			rk.layers = 1 << 3
			if k == 0:
				rk.set_meta("rocha_mar", rr)
				rk.add_to_group("rocha_mar")
			top += rr * 1.25
			rr *= srng.randf_range(0.6, 0.78)
		var sz2 := Vector3(0, top + 1.95, 0)
		var fm2 := Props._mesh(root, Props._box_mesh(Vector3(st.z * 0.8, 0.02, st.z * 0.7), Color(0.9, 0.92, 0.9)), Vector3(st.x, -0.58, st.y), 4, srng.randf() * TAU)
		fm2.layers = 1 << 3
		# pássaros do mar pousados no alto (manchas claras)
		for k in srng.randi_range(1, 3):
			Props._mesh(root, Props._box_mesh(Vector3(0.18, 0.12, 0.1), Color(0.92, 0.92, 0.88)), Vector3(st.x + srng.randf_range(-0.5, 0.5), -2.0 + sz2.y + 0.05, st.y + srng.randf_range(-0.4, 0.4)), 16)

## Poça de maré: água parada entre pedras, com uma ou outra alga dentro.
static func _tide_pool(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var rad := rng.randf_range(0.45, 1.0)
	var y := Gen.height(c.x, c.y)
	var pw := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = 0.01
	cm.radial_segments = 14
	pw.mesh = cm
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("flow", Vector2.ZERO)
	sm.set_shader_parameter("sparkle_density", 0.1)
	pw.material_override = sm
	pw.position = Vector3(c.x, y + 0.04, c.y)
	pw.scale = Vector3(rng.randf_range(1.0, 1.7), 1.0, rng.randf_range(0.7, 1.1))
	pw.rotation.y = rng.randf() * TAU
	pw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pw.set_meta("ascii_material", 22)
	pw.set_meta("raio", rad)
	pw.add_to_group("poca")
	root.add_child(pw)
	var n := rng.randi_range(5, 9)
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.2, 0.2)
		var q := c + Vector2(cos(a) * rad * pw.scale.x, sin(a) * rad * pw.scale.z) * 1.05
		var rr := rng.randf_range(0.15, 0.4)
		var pr := Props._mesh(root, LowPoly.rock(rr, ROCK_SEA.darkened(rng.randf_range(0.05, 0.25)), rng.randi(), 0.4), Vector3(q.x, Gen.height(q.x, q.y) + rr * 0.1, q.y), 25, rng.randf() * TAU)
		pr.layers = 1 << 3

static func _house(root: Node3D, c: Vector2, rng: RandomNumberGenerator, w: float, d: float) -> void:
	var y := Gen.height(c.x, c.y)
	var h := rng.randf_range(3.0, 3.8)
	Props._mesh(root, LowPoly.masonry(Vector3(w, h, d), WHITE.darkened(rng.randf_range(0.0, 0.1)), rng.randi()), Vector3(c.x, y + h * 0.5 - 0.1, c.y), 11)
	Props._mesh(root, LowPoly.gable_roof(Vector3(w, 1.6, d), ROOF.darkened(rng.randf_range(0.0, 0.2)), rng.randi()), Vector3(c.x, y + h + 0.8, c.y), 11)
	Props._solid(root, Vector3(c.x, y + h * 0.5, c.y), Vector3(w, h, d))
	Props._mesh(root, Props._box_mesh(Vector3(0.9, 1.8, 0.06), Color(0.24, 0.32, 0.4)), Vector3(c.x - 0.8, y + 0.9, c.y + d * 0.5 + 0.03), 9)

static func _stall(root: Node3D, c: Vector2) -> void:
	var y := Gen.height(c.x, c.y)
	Props._mesh(root, LowPoly.planks(Vector3(2.4, 0.9, 1.0), WOOD, 6101), Vector3(c.x, y + 0.45, c.y), 3)
	Props._solid(root, Vector3(c.x, y + 0.45, c.y), Vector3(2.4, 0.9, 1.0))
	var awn := Props._mesh(root, Props._box_mesh(Vector3(2.8, 0.05, 1.6), Color(0.6, 0.3, 0.22)), Vector3(c.x, y + 2.1, c.y + 0.2), 12)
	awn.rotation.x = 0.2
	for sx in [-1.3, 1.3]:
		Props._mesh(root, Props._box_mesh(Vector3(0.08, 2.1, 0.08), WOOD), Vector3(c.x + sx, y + 1.05, c.y + 0.8), 3)
	# sacos de sal e a balança
	for k in 3:
		Props._mesh(root, LowPoly.rock(0.25, Color(0.8, 0.78, 0.7), 6110 + k, 0.5), Vector3(c.x - 0.8 + k * 0.6, y + 1.0, c.y), 12)

static func _boat(root: Node3D, c: Vector2, rng: RandomNumberGenerator) -> void:
	var y := Gen.height(c.x, c.y)
	var hull := Props._mesh(root, LowPoly.planks(Vector3(3.6, 0.5, 1.3), WOOD.darkened(rng.randf_range(0.0, 0.2)), rng.randi()), Vector3(c.x, y + 0.3, c.y), 3, rng.randf_range(-0.4, 0.4))
	hull.rotation.z = rng.randf_range(0.1, 0.2)
	Props._mesh(root, Props._box_mesh(Vector3(0.08, 1.8, 0.08), WOOD.darkened(0.3)), Vector3(c.x, y + 1.3, c.y), 3)
	Props._solid(root, Vector3(c.x, y + 0.35, c.y), Vector3(3.6, 0.7, 1.3), hull.rotation.y)

static func _nets(root: Node3D, c: Vector2) -> void:
	var y := Gen.height(c.x, c.y)
	for sx in [-1.6, 1.6]:
		Props._mesh(root, Props._box_mesh(Vector3(0.1, 2.0, 0.1), WOOD), Vector3(c.x + sx, y + 1.0, c.y), 3)
	var net := Props._mesh(root, Props._box_mesh(Vector3(3.2, 1.3, 0.03), Color(0.5, 0.48, 0.4)), Vector3(c.x, y + 1.2, c.y), 12)
	net.rotation.x = 0.06

## O farol: torre caiada com faixas, escada em espiral por fora (degraus de
## 0,3 m, com colisão), plataforma no topo com grade e a lanterna (luz habitada
## de dono desconhecido até Mara dizer "Você demorou.").
static func _lighthouse(root: Node3D) -> void:
	var f := Gen.FAROL
	var gy := Gen.height(f.x, f.y)
	var tower := Props._mesh(root, LowPoly.drums(TOWER_R, TOWER_H, WHITE, 6201, 10), Vector3(f.x, gy + TOWER_H * 0.5, f.y), 11)
	tower.name = "Farol"
	for k in 3:
		Props._mesh(root, LowPoly.drums(TOWER_R + 0.04, 0.5, Color(0.6, 0.2, 0.16), 6210 + k, 10), Vector3(f.x, gy + 2.0 + k * 3.0, f.y), 12)
	# colisão redonda (uma caixa invadiria os degraus nas diagonais)
	var tb := StaticBody3D.new()
	var tcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = TOWER_R
	cyl.height = TOWER_H
	tcs.shape = cyl
	tb.add_child(tcs)
	tb.position = Vector3(f.x, gy + TOWER_H * 0.5, f.y)
	root.add_child(tb)
	# escada em espiral por fora: 34 degraus de 0,3 m, uma volta e meia
	var n := 34
	for i in n:
		var a := -PI * 0.5 + i * (TAU * 1.5 / n)
		var rr := TOWER_R + 0.95   # longe o bastante da plataforma para a cabeça passar
		var sy := gy + (i + 1) * (TOWER_H / n)
		var p := Vector3(f.x + cos(a) * rr, sy - 0.1, f.y + sin(a) * rr)
		Props._mesh(root, LowPoly.planks(Vector3(0.8, 0.12, 1.3), WOOD, 6230 + i), p, 3, -a)
		Props._solid(root, p - Vector3(0, 0.15, 0), Vector3(0.8, 0.3, 1.3), -a)
	# plataforma do topo e grade
	var top_y := gy + TOWER_H + 0.1
	# plataforma redonda, um pouco maior que a torre (não cobre a escada)
	var pr := TOWER_R + 0.4
	Props._mesh(root, LowPoly.drums(pr, 0.3, WOOD.darkened(0.1), 6290, 14), Vector3(f.x, top_y - 0.05, f.y), 3)
	var pb := StaticBody3D.new()
	var pcs := CollisionShape3D.new()
	var pcy := CylinderShape3D.new()
	pcy.radius = pr
	pcy.height = 0.3
	pcs.shape = pcy
	pb.add_child(pcs)
	pb.position = Vector3(f.x, top_y - 0.05, f.y)
	root.add_child(pb)
	for k in 16:
		var a2 := k * TAU / 16.0
		if absf(wrapf(a2 - (-PI * 0.5 + TAU * 1.5), -PI, PI)) < 0.5:
			continue   # abertura onde a escada chega
		var q := Vector3(f.x + cos(a2) * (pr - 0.1), top_y + 0.5, f.y + sin(a2) * (pr - 0.1))
		Props._mesh(root, Props._box_mesh(Vector3(0.06, 1.0, 0.06), Color(0.3, 0.3, 0.32)), q, 2)
		Props._solid(root, q, Vector3(0.3, 1.0, 0.3))
	# casa da lanterna e o mecanismo
	Props._mesh(root, LowPoly.drums(1.2, 1.8, Color(0.3, 0.3, 0.32), 6295, 8), Vector3(f.x, top_y + 1.0, f.y), 2)
	Props._mesh(root, LowPoly.pyramid_roof(Vector3(2.6, 1.2, 2.6), Color(0.5, 0.18, 0.14), 6296), Vector3(f.x, top_y + 2.5, f.y), 12)
	var lb := Node3D.new()
	lb.set_script(LightBeacon)
	lb.owner_id = "farol_salmar"
	lb.energy = 1.2
	lb.light_range = 9.0
	lb.position = Vector3(f.x, top_y + 1.2, f.y + 1.3)
	root.add_child(lb)

static func _mara_house(root: Node3D) -> void:
	var c := MARA_HOUSE
	var y := Gen.height(c.x, c.y)
	# casa aberta de um lado (vê-se dentro): parede do fundo, laterais e telhado
	Props._mesh(root, LowPoly.masonry(Vector3(6.0, 3.6, 0.4), WHITE, 6301), Vector3(c.x, y + 1.7, c.y - 2.5), 11)
	Props._solid(root, Vector3(c.x, y + 1.7, c.y - 2.5), Vector3(6.0, 3.6, 0.4))
	for sx in [-3.0, 3.0]:
		Props._mesh(root, LowPoly.masonry(Vector3(0.4, 3.6, 5.0), WHITE.darkened(0.05), 6302 + int(sx)), Vector3(c.x + sx, y + 1.7, c.y), 11)
		Props._solid(root, Vector3(c.x + sx, y + 1.7, c.y), Vector3(0.4, 3.6, 5.0))
	var roof := Props._mesh(root, LowPoly.gable_roof(Vector3(6.4, 1.6, 5.4), ROOF, 6305), Vector3(c.x, y + 4.4, c.y), 11)
	roof.rotation.y = 0.0
	# mesa com instrumentos, mapas na parede, a bússola desmontada
	Props._mesh(root, LowPoly.planks(Vector3(2.2, 0.85, 1.1), WOOD.lightened(0.1), 6310), Vector3(c.x - 0.6, y + 0.42, c.y - 0.6), 3)
	Props._solid(root, Vector3(c.x - 0.6, y + 0.42, c.y - 0.6), Vector3(2.2, 0.85, 1.1))
	for k in 3:
		Props._mesh(root, Props._box_mesh(Vector3(1.1, 0.8, 0.03), Color(0.86, 0.8, 0.64)), Vector3(c.x - 1.8 + k * 1.5, y + 2.2, c.y - 2.27), 12)
	Props._mesh(root, LowPoly.rock(0.15, Color(0.75, 0.6, 0.3), 6320, 0.6), Vector3(c.x - 0.4, y + 0.95, c.y - 0.6), 2)
	var lb := Node3D.new()
	lb.set_script(LightBeacon)
	lb.owner_id = "casa_mara"
	lb.known = true
	lb.energy = 0.35
	lb.light_range = 3.5
	lb.position = Vector3(c.x + 1.6, y + 1.4, c.y - 2.1)
	root.add_child(lb)

static func _guest_house(root: Node3D) -> void:
	var c := GUEST_HOUSE
	var y := Gen.height(c.x, c.y)
	Props._mesh(root, LowPoly.masonry(Vector3(4.6, 3.2, 0.4), WHITE.darkened(0.08), 6401), Vector3(c.x, y + 1.5, c.y - 2.0), 11)
	Props._solid(root, Vector3(c.x, y + 1.5, c.y - 2.0), Vector3(4.6, 3.2, 0.4))
	for sx in [-2.3, 2.3]:
		Props._mesh(root, LowPoly.masonry(Vector3(0.4, 3.2, 4.0), WHITE.darkened(0.12), 6402 + int(sx)), Vector3(c.x + sx, y + 1.5, c.y), 11)
		Props._solid(root, Vector3(c.x + sx, y + 1.5, c.y), Vector3(0.4, 3.2, 4.0))
	var roof := Props._mesh(root, LowPoly.gable_roof(Vector3(5.0, 1.4, 4.4), ROOF.darkened(0.1), 6405), Vector3(c.x, y + 3.9, c.y), 11)
	roof.add_to_group("telhado_hospedes")
	# a vela na mesa (luz de casa: a de Mara é conhecida)
	var lb := Node3D.new()
	lb.set_script(LightBeacon)
	lb.owner_id = "vela_hospedes"
	lb.known = true
	lb.energy = 0.5
	lb.light_range = 3.0
	lb.position = Vector3(c.x - 0.75, y + 1.0, c.y - 0.75)
	root.add_child(lb)
	# a mesa com os dois mapas (Cena 6)
	Props._mesh(root, LowPoly.planks(Vector3(1.8, 0.8, 1.0), WOOD, 6410), Vector3(c.x, y + 0.4, c.y - 0.5), 3)
	Props._solid(root, Vector3(c.x, y + 0.4, c.y - 0.5), Vector3(1.8, 0.8, 1.0))
	Props._mesh(root, Props._box_mesh(Vector3(0.7, 0.02, 0.5), Color(0.7, 0.62, 0.44)), Vector3(c.x - 0.4, y + 0.82, c.y - 0.5), 12)
	Props._mesh(root, Props._box_mesh(Vector3(0.7, 0.02, 0.5), Color(0.88, 0.84, 0.72)), Vector3(c.x + 0.42, y + 0.82, c.y - 0.5), 12)
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "DoisMapas"
	it.knot = "cap6_noite"
	it.prompt = "olhar os mapas na mesa"
	it.reach = 1.6
	it.once = false
	it.position = Vector3(c.x, y + 1.0, c.y + 0.3)
	root.add_child(it)
