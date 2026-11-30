## A Estrada de Veyr (pedido do usuário: "ele chega no campo de batalha, passa
## 10 passos e já chega num boss"; plano em producao/pesquisa-mundo-vivo.md).
## Ao sul dos Campos de Veyr, depois da ravina, a estrada por onde Aren volta
## da guerra: ~360 m de vale entre serras, do desmoronamento onde ele começa
## até a ponte natural sobre a ravina. No caminho, em ordem (de sul para norte):
##   z 402  o começo; o desmoronamento atrás; o marco de pedra;
##   z 350  a carroça tombada (pista e bandagem); pegadas até o cavalo morto;
##   z 300  um desertor sozinho; depois o abrigo com bandagens;
##   z 262  o acampamento: fogueira (descanso e atributos) e três pessoas, cada
##          uma com uma ideia sobre a ponte; um pedido (ajudar, seguir, tomar);
##   z 235  desvio a oeste: a caixa de mapas de um cartógrafo do exército;
##   z 205  dois desertores;
##   z 160  o mirante (a leste): a vista do vale até os campos;
##   z 110  a torre caída (a oeste), com um baú;
##   z  70  restos da defesa da ponte: flechas, estandarte, lanças;
##   z  40  a ponte natural sobre a ravina, para os Campos de Veyr.
## Depois de Garran, Brenna (do acampamento) aparece atravessando a ponte.
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Borders := preload("res://world/props/borders.gd")
const Interactable := preload("res://world/props/interactable.gd")
const LightBeacon := preload("res://world/props/light_beacon.gd")
const Brain := preload("res://actors/enemies/desertor/brain.gd")

const X_HALF := 56.0
const Z0 := 36.0
const Z1 := 420.0
const STRIP := 32.0
const START_Z := 397.0
const SLIDE_Z := 409.0

const CAMP_Z := 262.0
const MIRANTE_Z := 160.0
const RUINA_Z := 110.0
const MAPAS_Z := 235.0
const CARROCA_Z := 350.0
const ABRIGO_Z := 292.0
const DEFESA_Z := 70.0
const MIRANTE_H := 4.5

const GROUND := Color(0.03, 0.075, 0.06)
const ROCK := Color(0.56, 0.51, 0.44)
const WOOD := Color(0.36, 0.27, 0.18)
const CLOTH := Color(0.42, 0.14, 0.11)
const M_GROUND := 5
const M_ROCK := 25

# ------------------------------------------------------------------ forma

static func road_x(z: float) -> float:
	var k := smoothstep(46.0, 72.0, z) * (1.0 - smoothstep(396.0, 404.0, z) * 0.6)
	return k * (sin(z * 0.018 + 0.6) * 11.0 + sin(z * 0.047 + 1.0) * 4.0)

static func camp() -> Vector2:
	return Vector2(road_x(CAMP_Z) - 9.0, CAMP_Z)

static func mirante() -> Vector2:
	return Vector2(road_x(MIRANTE_Z) + 14.0, MIRANTE_Z)

static func ruina() -> Vector2:
	return Vector2(road_x(RUINA_Z) - 13.0, RUINA_Z)

static func mapas() -> Vector2:
	return Vector2(road_x(MAPAS_Z) - 17.0, MAPAS_Z - 4.0)

static func start() -> Vector3:
	var x := road_x(START_Z)
	return Vector3(x, height(x, START_Z) + 1.2, START_Z)

static func in_region(x: float, z: float) -> bool:
	return z > Z0 + 2.0 and z < Z1 and absf(x) < X_HALF

static func height(x: float, z: float) -> float:
	var rx := road_x(z)
	var d := absf(x - rx)
	var n := Gen._fbm(x * 0.045, z * 0.045, 61) * 4.0 + Gen._fbm(x * 0.12, z * 0.12, 67) * 0.8
	# perto da beira sul o campo fica plano (a ravina por onde a estrada caiu)
	var h := n * smoothstep(3.0, 15.0, d) * (1.0 - smoothstep(SLIDE_Z - 14.0, SLIDE_Z - 4.0, z))
	# serras dos dois lados: relevo, não parede
	h += 18.0 * smoothstep(36.0, 48.0, absf(x))
	# ao sul, a ravina onde a estrada de onde Aren veio desmoronou (do lado
	# da câmera, como nos Campos: a queda não tapa a vista)
	var south := smoothstep(SLIDE_Z + 0.2, SLIDE_Z + 2.2, z) * (1.0 - smoothstep(36.0, 40.0, absf(x)))
	h = lerpf(h, -9.0, south)
	# clareiras: o acampamento e a torre caída
	var c := camp()
	h = lerpf(h, 0.05, 1.0 - smoothstep(7.0, 12.0, Vector2(x, z).distance_to(c)))
	var ru := ruina()
	h = lerpf(h, 0.6, 1.0 - smoothstep(5.0, 9.0, Vector2(x, z).distance_to(ru)))
	# o mirante: um outeiro de encosta mansa
	h += MIRANTE_H * (1.0 - smoothstep(2.5, 10.0, Vector2(x, z).distance_to(mirante())))
	# a ravina (z < 44): o fundo escuro, menos a ponte natural da estrada
	var rav := 1.0 - smoothstep(42.0, 45.0, z)
	var bridge := 1.0 - smoothstep(2.3, 3.1, absf(x))
	h = lerpf(h, lerpf(-8.0, 0.0, bridge), rav)
	return h

static func normal(x: float, z: float) -> Vector3:
	var e := 0.5
	return Vector3(-(height(x + e, z) - height(x - e, z)), 2.0 * e, -(height(x, z + e) - height(x, z - e))).normalized()

static func surface(x: float, z: float) -> String:
	if absf(x - road_x(z)) < 1.6 or z < 45.0:
		return "terra" if z >= 45.0 else "pedra"
	if normal(x, z).y < 0.8:
		return "pedra"
	return "grama"

## Altura para a grama (-1 = sem grama: estrada, rocha, fogueira, ravina).
func grass_height(p: Vector2) -> float:
	if not in_region(p.x, p.y) or p.y < 46.0 or p.y > SLIDE_Z - 1.0:
		return -1.0
	var wob := (Gen._vnoise(p.x * 0.45, p.y * 0.45, 17) - 0.5) * 1.3 + (Gen._vnoise(p.x * 2.3, p.y * 2.3, 19) - 0.5) * 0.4
	if absf(p.x - road_x(p.y)) < 1.25 + wob:
		return -1.0
	if p.distance_to(camp()) < 4.5:
		return -1.0
	# rocha (encosta acima de ~35°): sem grama; três amostras em vez de cinco
	var h := height(p.x, p.y)
	if absf(height(p.x + 0.8, p.y) - h) > 0.56 or absf(height(p.x, p.y + 0.8) - h) > 0.56:
		return -1.0
	return h

# ------------------------------------------------------------------ montagem

func build(w: Node3D) -> void:
	var root := Node3D.new()
	root.name = "EstradaVeyr"
	w.add_child(root)
	var z := Z0
	while z < Z1 - 0.01:
		_strip(root, z, minf(z + STRIP, Z1))
		z += STRIP
	_road(root)
	_natural_bridge(root)
	Borders.ravine(root, Vector3(-38.0, 0, SLIDE_Z), Vector3(38.0, 0, SLIDE_Z), Vector3(0, 0, 1), Color(0.27, 0.28, 0.31), 2, 43)
	Borders.rockslide(root, Vector3(road_x(SLIDE_Z - 1.2), 0.0, SLIDE_Z - 1.2), 4.0, Color(0.27, 0.28, 0.31), 2, 41)
	_marker(root)
	_cart(root)
	_horse(root)
	_shelter(root)
	_camp(root)
	_map_case(root)
	_mirante(root)
	_ruin(root)
	_defense(root)
	_trees(root)

func _strip(root: Node3D, z0: float, z1: float) -> void:
	var nx := int(X_HALF * 2.0) + 1
	var nz := int(z1 - z0) + 1
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			hs[iz * nx + ix] = height(-X_HALF + ix, z0 + iz)
	var g := SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := SurfaceTool.new()
	k.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gn := 0
	var kn := 0
	for iz in nz - 1:
		for ix in nx - 1:
			var x0 := -X_HALF + ix
			var za := z0 + iz
			var p00 := Vector3(x0, hs[iz * nx + ix], za)
			var p10 := Vector3(x0 + 1, hs[iz * nx + ix + 1], za)
			var p01 := Vector3(x0, hs[(iz + 1) * nx + ix], za + 1)
			var p11 := Vector3(x0 + 1, hs[(iz + 1) * nx + ix + 1], za + 1)
			for tri in [[p00, p01, p10], [p10, p01, p11]]:
				var a: Vector3 = tri[0]
				var b: Vector3 = tri[1]
				var c: Vector3 = tri[2]
				var nrm := (b - a).cross(c - a).normalized()
				if nrm.y < 0.0:
					nrm = -nrm
				if nrm.y < 0.8:
					var band := fposmod(floor((a.y + b.y + c.y) / 3.0 / 0.7), 3.0)
					var col := ROCK.darkened(0.08 * band + 0.3 * (1.0 - clampf((a.y + 8.0) / 16.0, 0.0, 1.0)))
					for v in [a, c, b]:
						k.set_color(col)
						k.set_normal(nrm)
						k.add_vertex(v)
					kn += 1
				else:
					for v in [a, c, b]:
						g.set_color(GROUND)
						g.set_normal(_grid_normal(hs, nx, nz, int(round(v.x + X_HALF)), int(round(v.z - z0))))
						g.add_vertex(v)
					gn += 1
	for pair in [[g, gn, M_GROUND], [k, kn, M_ROCK]]:
		if pair[1] == 0:
			continue
		var mi := MeshInstance3D.new()
		var m: ArrayMesh = (pair[0] as SurfaceTool).commit()
		m.surface_set_material(0, LowPoly.material())
		mi.mesh = m
		mi.set_meta("ascii_material", pair[2])
		mi.layers = 1 << (AsciiView.LAYER_SEM_REFLEXO - 1)
		root.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := HeightMapShape3D.new()
	sh.map_width = nx
	sh.map_depth = nz
	sh.map_data = hs
	cs.shape = sh
	body.add_child(cs)
	body.position = Vector3(0.0, 0.0, z0 + (nz - 1) * 0.5)
	root.add_child(body)

## Normal pelo próprio mapa de alturas (diferenças centrais, 1 m).
static func _grid_normal(hs: PackedFloat32Array, nx: int, nz: int, ix: int, iz: int) -> Vector3:
	var x0 := maxi(ix - 1, 0)
	var x1 := mini(ix + 1, nx - 1)
	var z0 := maxi(iz - 1, 0)
	var z1 := mini(iz + 1, nz - 1)
	var dx := (hs[iz * nx + x1] - hs[iz * nx + x0]) / float(x1 - x0)
	var dz := (hs[z1 * nx + ix] - hs[z0 * nx + ix]) / float(z1 - z0)
	return Vector3(-dx, 1.0, -dz).normalized()

## A estrada: terra batida mais estreita que a das Cinzas, com a grama comendo as bordas.
func _road(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := 45.0
	while z < SLIDE_Z - 0.5:
		var z1 := z + 1.0
		var x0 := road_x(z)
		var x1 := road_x(z1)
		var h0 := 1.2 + 0.25 * sin(z * 0.6)
		var h1 := 1.2 + 0.25 * sin(z1 * 0.6)
		var q := [Vector3(x0 - h0, height(x0 - h0, z) + 0.03, z), Vector3(x0 + h0, height(x0 + h0, z) + 0.03, z),
			Vector3(x1 + h1, height(x1 + h1, z1) + 0.03, z1), Vector3(x1 - h1, height(x1 - h1, z1) + 0.03, z1)]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_color(Gen.ROAD)
			st.set_normal(Vector3.UP)
			st.add_vertex(q[idx])
		z = z1
	var mi := MeshInstance3D.new()
	var m := st.commit()
	m.surface_set_material(0, LowPoly.material())
	mi.mesh = m
	mi.set_meta("ascii_material", 3)
	root.add_child(mi)

## A ponte natural de pedra sobre a ravina: lajes, pedras nas bordas (com corpo)
## e a face de rocha caindo dos dois lados.
func _natural_bridge(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	for k in 5:
		var z := 37.4 + k * 1.6
		Props._mesh(root, LowPoly.masonry(Vector3(4.6, 0.5, 1.7), ROCK.darkened(0.3 + 0.05 * k), 4410 + k, false), Vector3(0.0, -0.22, z), M_ROCK)
		for sx in [-1.0, 1.0]:
			var r := rng.randf_range(0.35, 0.6)
			var p := Vector3(sx * rng.randf_range(2.35, 2.7), r * 0.4, z + rng.randf_range(-0.5, 0.5))
			Props._mesh(root, LowPoly.rock(r, ROCK.darkened(rng.randf_range(0.2, 0.35)), 4420 + k * 2 + int(sx), 0.5), p, M_ROCK)
			Props._solid(root, p + Vector3(0, 0.3, 0), Vector3(r * 1.4, 1.0, r * 1.6))
	for sx in [-1.0, 1.0]:
		var face := Props._mesh(root, LowPoly.crag(Vector3(1.2, 7.5, 8.0), ROCK.darkened(0.25), 4430 + int(sx)), Vector3(sx * 2.9, -4.4, 40.5), M_ROCK)
		face.rotation.y = 0.0

func _interact(root: Node3D, knot: String, prompt: String, at: Vector3, reach := 1.6) -> void:
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Ver_" + knot
	it.knot = knot
	it.prompt = prompt
	it.reach = reach
	it.once = false
	it.position = at
	root.add_child(it)

func _ground(x: float, z: float) -> float:
	return height(x, z)

## O marco de pedra com as distâncias, logo depois do começo.
func _marker(root: Node3D) -> void:
	var p := Vector2(road_x(START_Z - 6.0) + 2.4, START_Z - 6.0)
	var y := _ground(p.x, p.y)
	Props._mesh(root, LowPoly.masonry(Vector3(0.5, 1.2, 0.35), Color(0.5, 0.48, 0.44), 4501), Vector3(p.x, y + 0.55, p.y), 2)
	Props._solid(root, Vector3(p.x, y + 0.6, p.y), Vector3(0.5, 1.2, 0.35))
	_interact(root, "veyr_marco", "ler o marco", Vector3(p.x - 0.8, y + 0.8, p.y))

## A carroça tombada: rodas, tábuas, barris; os sulcos saindo da estrada.
func _cart(root: Node3D) -> void:
	var p := Vector2(road_x(CARROCA_Z) + 3.0, CARROCA_Z)
	var y := _ground(p.x, p.y)
	var bed := Props._mesh(root, LowPoly.planks(Vector3(2.6, 0.5, 1.4), WOOD, 4601), Vector3(p.x, y + 0.6, p.y), 3, 0.4)
	bed.rotation.z = 1.25
	Props._solid(root, Vector3(p.x, y + 0.7, p.y), Vector3(1.0, 1.4, 2.6), 0.4)
	for k in 2:
		var wheel := Props._mesh(root, LowPoly.drums(0.55, 0.12, WOOD.darkened(0.2), 4602 + k, 10), Vector3(p.x + 1.3 + k * 0.9, y + 0.1, p.y + 0.8 - k * 1.8), 3)
		wheel.rotation.z = PI * 0.5 if k == 0 else 0.0
	for k in 3:
		Props._mesh(root, LowPoly.drums(0.28, 0.6, WOOD.lightened(0.05), 4605 + k, 8), Vector3(p.x - 1.4 + k * 0.5, y + 0.3, p.y - 1.2 + k * 0.3), 3)
	_interact(root, "veyr_carroca", "examinar a carroça", Vector3(p.x - 1.2, y + 0.8, p.y + 0.8))

## O desvio: pegadas saem da estrada até um cavalo morto com o alforje.
func _horse(root: Node3D) -> void:
	var p := Vector2(road_x(CARROCA_Z - 14.0) - 11.0, CARROCA_Z - 14.0)
	var y := _ground(p.x, p.y)
	Props._mesh(root, LowPoly.drums(0.42, 1.6, Color(0.24, 0.17, 0.12), 4701, 8), Vector3(p.x, y + 0.3, p.y), 7).rotation.z = PI * 0.5
	Props._mesh(root, LowPoly.rock(0.3, Color(0.22, 0.16, 0.11), 4702, 0.7), Vector3(p.x + 0.95, y + 0.25, p.y + 0.1), 7)
	Props._mesh(root, Props._box_mesh(Vector3(0.4, 0.3, 0.25), Color(0.32, 0.24, 0.15)), Vector3(p.x - 0.2, y + 0.55, p.y + 0.35), 16)
	# pegadas entre a estrada e o cavalo
	var a := Vector2(road_x(CARROCA_Z - 6.0) - 1.0, CARROCA_Z - 6.0)
	for k in 9:
		var q := a.lerp(p + Vector2(1.0, 0.8), (k + 0.5) / 9.0) + Vector2(0.18 * (1 if k % 2 == 0 else -1), 0)
		var fp := Props._mesh(root, Props._box_mesh(Vector3(0.12, 0.01, 0.2), Color(0.16, 0.12, 0.08)), Vector3(q.x, _ground(q.x, q.y) + 0.02, q.y), 2)
		fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_interact(root, "veyr_cavalo", "examinar o alforje", Vector3(p.x, y + 0.8, p.y + 1.0))

## O abrigo de lona depois do primeiro desertor: bandagens numa caixa.
func _shelter(root: Node3D) -> void:
	var p := Vector2(road_x(ABRIGO_Z) + 4.0, ABRIGO_Z)
	var y := _ground(p.x, p.y)
	for sx in [-1.0, 1.0]:
		Props._mesh(root, LowPoly.drums(0.06, 1.8, WOOD, 4801 + int(sx), 5), Vector3(p.x + sx * 1.1, y + 0.9, p.y - 0.6), 3)
	var tarp := Props._mesh(root, Props._box_mesh(Vector3(2.6, 0.04, 1.8), Color(0.36, 0.34, 0.28)), Vector3(p.x, y + 1.4, p.y), 12)
	tarp.rotation.x = 0.5
	Props._mesh(root, LowPoly.planks(Vector3(0.7, 0.45, 0.5), WOOD.lightened(0.08), 4803), Vector3(p.x + 0.4, y + 0.22, p.y - 0.3), 3)
	_interact(root, "veyr_abrigo", "abrir a caixa", Vector3(p.x + 0.4, y + 0.6, p.y + 0.6))

## O acampamento: fogueira (descanso e atributos), barracas, carroça, lenha.
func _camp(root: Node3D) -> void:
	var c := camp()
	var y := _ground(c.x, c.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4901
	for i in 8:
		var a := i * TAU / 8.0
		Props._mesh(root, LowPoly.rock(0.16, Color(0.3, 0.3, 0.32), 4910 + i, 0.6), Vector3(c.x + cos(a) * 0.6, y + 0.05, c.y + sin(a) * 0.6), 2)
	for i in 4:
		var e := Props._mesh(root, Props._box_mesh(Vector3(0.12, 0.08, 0.12), Color(1.0, 0.45, 0.15)), Vector3(c.x + rng.randf_range(-0.25, 0.25), y + 0.06, c.y + rng.randf_range(-0.25, 0.25)), 17)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 0.8
	fire.omni_range = 6.0
	fire.position = Vector3(c.x, y + 0.6, c.y)
	root.add_child(fire)
	var lb := Node3D.new()
	lb.set_script(LightBeacon)
	lb.owner_id = "acampamento_veyr"
	lb.known = true
	lb.energy = 0.5
	lb.light_range = 5.0
	lb.position = Vector3(c.x, y + 0.5, c.y)
	root.add_child(lb)
	var rp := Node3D.new()
	rp.set_script(load("res://world/props/rest_point.gd"))
	rp.name = "DescansoVeyr"
	rp.position = Vector3(c.x, y, c.y)
	root.add_child(rp)
	# barracas e a carroça dos refugiados (do lado da serra, longe da câmera)
	for t in [[Vector2(-3.5, -3.0), 0.3], [Vector2(2.8, -3.6), -0.4]]:
		var tp: Vector2 = c + t[0]
		Props._mesh(root, LowPoly.gable_roof(Vector3(1.9, 1.1, 1.8), Color(0.6, 0.55, 0.44), 4920 + int(tp.x)), Vector3(tp.x, _ground(tp.x, tp.y) + 0.55, tp.y), 12, t[1])
		Props._solid(root, Vector3(tp.x, _ground(tp.x, tp.y) + 0.55, tp.y), Vector3(1.8, 1.1, 1.6), t[1])
	var cart := c + Vector2(-5.5, 0.5)
	Props._mesh(root, LowPoly.planks(Vector3(2.2, 0.6, 1.2), WOOD, 4930), Vector3(cart.x, _ground(cart.x, cart.y) + 0.6, cart.y), 3, 1.2)
	Props._solid(root, Vector3(cart.x, _ground(cart.x, cart.y) + 0.6, cart.y), Vector3(2.2, 1.2, 1.2), 1.2)
	for k in 2:
		var lg := Props._mesh(root, LowPoly.drums(0.15, 1.2, Color(0.25, 0.18, 0.12), 4940 + k, 7), Vector3(c.x - 1.3 + k * 2.4, y + 0.15, c.y + 0.9 - k * 1.9), 3)
		lg.rotation.z = PI * 0.5
		lg.rotation.y = 0.4 + k
	Sound.add_point.call_deferred(root, "fogo", Vector3(c.x, y, c.y), 0.5)

## O desvio da caixa de mapas: um cartógrafo do exército que não chegou.
func _map_case(root: Node3D) -> void:
	var p := mapas()
	var y := _ground(p.x, p.y)
	Props._mesh(root, LowPoly.rock(0.9, Color(0.4, 0.39, 0.36), 5001, 0.5), Vector3(p.x - 0.8, y + 0.2, p.y - 0.6), 2)
	Props._mesh(root, LowPoly.drums(0.12, 0.8, Color(0.35, 0.26, 0.16), 5002, 8), Vector3(p.x, y + 0.12, p.y), 16).rotation.z = PI * 0.5
	_interact(root, "veyr_mapas", "abrir o tubo de mapas", Vector3(p.x + 0.6, y + 0.6, p.y + 0.6))

## O mirante: pedras no alto do outeiro, um banco de tronco.
func _mirante(root: Node3D) -> void:
	var p := mirante()
	var y := _ground(p.x, p.y)
	for k in 3:
		var a := k * 2.1 + 0.4
		Props._mesh(root, LowPoly.rock(0.5 + 0.2 * k, Color(0.46, 0.44, 0.4), 5101 + k, 0.4), Vector3(p.x + cos(a) * 2.4, _ground(p.x + cos(a) * 2.4, p.y + sin(a) * 2.4) + 0.1, p.y + sin(a) * 2.4), 2)
	var bench := Props._mesh(root, LowPoly.drums(0.18, 1.4, Color(0.25, 0.18, 0.12), 5110, 7), Vector3(p.x - 0.6, y + 0.18, p.y + 0.9), 3)
	bench.rotation.z = PI * 0.5

## A torre caída: base de pedra, um lance de escada, o baú.
func _ruin(root: Node3D) -> void:
	var p := ruina()
	var y := _ground(p.x, p.y)
	Props._mesh(root, LowPoly.masonry(Vector3(3.6, 2.2, 3.6), Color(0.48, 0.46, 0.42), 5201), Vector3(p.x - 1.5, y + 1.0, p.y - 1.8), 11)
	Props._solid(root, Vector3(p.x - 1.5, y + 1.1, p.y - 1.8), Vector3(3.6, 2.2, 3.6))
	for k in 6:
		var b := Props._mesh(root, LowPoly.masonry(Vector3(0.9, 0.7, 0.7), Color(0.46, 0.44, 0.4), 5210 + k), Vector3(p.x + 1.6 + k * 0.7, y + 0.3, p.y + 0.4 - k * 0.5), 11, 0.3 * k)
		b.rotation.x = 0.2
	Props._mesh(root, LowPoly.planks(Vector3(0.9, 0.55, 0.6), WOOD.darkened(0.1), 5220), Vector3(p.x + 0.4, y + 0.28, p.y + 0.6), 16)
	_interact(root, "veyr_ruina", "abrir o baú", Vector3(p.x + 0.4, y + 0.7, p.y + 1.4))

## Restos da defesa da ponte: flechas cravadas, lanças, um estandarte rasgado.
func _defense(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5301
	for k in 22:
		var z := rng.randf_range(DEFESA_Z - 14.0, DEFESA_Z + 10.0)
		var x := road_x(z) + rng.randf_range(-7.0, 7.0)
		if absf(x - road_x(z)) < 1.4:
			continue
		var len := rng.randf_range(0.5, 1.4)
		var s := Props._mesh(root, LowPoly.drums(0.025, len, WOOD.darkened(0.25), 5310 + k, 5), Vector3(x, _ground(x, z) + len * 0.35, z), 3)
		s.rotation = Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
	var bp := Vector2(road_x(DEFESA_Z) - 3.2, DEFESA_Z - 2.0)
	Props._mesh(root, LowPoly.drums(0.06, 3.0, WOOD, 5350, 6), Vector3(bp.x, _ground(bp.x, bp.y) + 1.5, bp.y), 3)
	var flag := Props._mesh(root, Props._box_mesh(Vector3(0.8, 1.1, 0.04), CLOTH), Vector3(bp.x + 0.45, _ground(bp.x, bp.y) + 2.4, bp.y), 12)
	flag.rotation.z = -0.1
	_interact(root, "veyr_defesa", "examinar o estandarte", Vector3(bp.x + 0.5, _ground(bp.x, bp.y) + 0.9, bp.y + 0.9))

## Pinheiros nas encostas (longe da estrada; ao sul da estrada, só baixos).
func _trees(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5401
	for i in 260:
		var z := rng.randf_range(48.0, SLIDE_Z - 4.0)
		var x := rng.randf_range(-X_HALF + 6.0, X_HALF - 6.0)
		var d := x - road_x(z)
		if absf(d) < 5.0 or normal(x, z).y < 0.86 or Vector2(x, z).distance_to(camp()) < 10.0 or Vector2(x, z).distance_to(mirante()) < 6.0 \
				or Vector2(x, z).distance_to(ruina()) < 7.0 or Vector2(x, z).distance_to(mapas()) < 3.0:
			continue
		var h := height(x, z)
		if rng.randf() < 0.55:
			var mi := Props._mesh(root, LowPoly.pine(rng.randf_range(4.0, 7.5), Color(0.2, 0.42, 0.22).darkened(rng.randf_range(0.0, 0.2)), rng.randi()), Vector3(x, h - 0.1, z), 10)
			mi.rotation.y = rng.randf() * TAU
			Props._solid(root, Vector3(x, h + 1.0, z), Vector3(0.5, 2.0, 0.5))
		else:
			if rng.randf() < 0.6:
				load("res://world/props/bush.gd").build(root, Vector3(x, h, z), rng.randf_range(0.7, 1.4), rng)
			else:
				Props._mesh(root, LowPoly.rock(rng.randf_range(0.3, 0.8), Color(0.45, 0.43, 0.4), rng.randi(), 0.35), Vector3(x, h - 0.05, z), 2)

# ------------------------------------------------------------------ pessoas

static func _civ(c: Color, hat := false) -> Dictionary:
	return {"material": 24, "elmo": "chapeu" if hat else "nenhum", "cruz": false, "carta": false, "escudo_costas": false, "capa": false, "ombreiras": false,
		"cores": {"WHITE": c, "MAIL": c.darkened(0.2), "PLATE": c.darkened(0.4)}}

## As três pessoas do acampamento, os desertores do caminho e (depois de
## Garran) Brenna atravessando a ponte. `scene` dá _fighter; `streamer`, _npc.
func spawn_people(w: Node3D, scene: Node, streamer: Node) -> void:
	var c := camp()
	var after: bool = NarrativeState.get_flag("cap1.garran_fim", null) != null
	var people := [
		["Odile", c + Vector2(1.6, 1.4), -2.4, "veyr_odile", "falar com a curandeira", _civ(Color(0.34, 0.4, 0.36))],
		["Calo", c + Vector2(-1.8, 1.0), 2.0, "veyr_calo", "falar com o desertor", _civ(Color(0.4, 0.36, 0.3), true)],
	]
	if not after:
		people.append(["Brenna", c + Vector2(0.4, -1.8), PI, "veyr_brenna", "falar com a mulher", _civ(Color(0.4, 0.24, 0.22))])
	for p in people:
		var q: Vector2 = p[1]
		streamer._npc(w, p[0], Vector3(q.x, height(q.x, q.y) + 1.2, q.y), p[2], p[3], p[4], p[5])
	if after:
		# a ponte está livre: Brenna atravessa (mudança visível depois do chefe)
		streamer._npc(w, "Brenna", Vector3(0.6, 0.3 + 1.2, -2.0), PI, "veyr_brenna", "falar com a mulher", _civ(Color(0.4, 0.24, 0.22)))
	# desertores: um sozinho, depois dois
	var desertor := {
		"material": 18, "cruz": false, "carta": false, "escudo_costas": false, "elmo": "chapeu",
		"capa_comprimento": [0.3, 0.28, 0.22, 0.16],
		"cores": {"WHITE": Color(0.42, 0.38, 0.3), "CAPE": Color(0.3, 0.26, 0.2), "PLATE": Color(0.28, 0.27, 0.25)},
	}
	var atks := ["desertor_corte", "desertor_estocada", "desertor_chute"]
	var st := {"vida_max": 80.0, "equilibrio_max": 35.0, "estamina_max": 0.0}
	var spots := [Vector2(road_x(306.0) + 2.0, 306.0), Vector2(road_x(208.0) - 2.5, 208.0), Vector2(road_x(203.0) + 2.5, 203.0)]
	for i in spots.size():
		var q: Vector2 = spots[i]
		var d: CharacterBody3D = scene._fighter(w, "DesertorVeyr%d" % i, Vector3(q.x, height(q.x, q.y) + 1.2, q.y), desertor, atks, st)
		d.rotation.y = randf() * TAU
		var b := Node.new()
		b.set_script(Brain)
		# o primeiro ensina (espadachim); a dupla mistura um lanceiro
		b.tipo = "lanceiro" if i == 1 else "espadachim"
		b.name = "Cerebro"
		b.add_to_group("cerebro_inimigo")
		d.add_child(b)

static func places() -> Array:
	return [
		{"id": "veyr_sul", "nome": "Estrada de Veyr", "p": Vector2(road_x(START_Z), START_Z)},
		{"id": "carroca_tombada", "nome": "A carroça tombada", "p": Vector2(road_x(CARROCA_Z) + 3.0, CARROCA_Z)},
		{"id": "acampamento", "nome": "O acampamento", "p": camp() + Vector2(4.5, 0.0)},
		{"id": "mirante", "nome": "O mirante", "p": mirante()},
		{"id": "torre_caida", "nome": "A torre caída", "p": ruina()},
		{"id": "defesa", "nome": "A defesa da ponte", "p": Vector2(road_x(DEFESA_Z), DEFESA_Z)},
	]
