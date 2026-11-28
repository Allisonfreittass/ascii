## A estrada antiga da costa (roteiro, Cap. 7, Cena 1). Montada nos chunks,
## a oeste da vila de Salmar. Parecida com a estrada do prólogo, mas a
## vegetação cresceu: a estrada é estreita, com grama nas bordas; a árvore
## parecida com a dos dois, derrubada pela metade; uma placa militar e as
## marcas de combate em volta; poças nos sulcos (a figura não aparece nelas).
## Depois da luta, a armadura fica na estrada (e a insígnia, se Aren a deixou
## ou enterrou).
extends RefCounted

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const Props := preload("res://world/stream/cinzas_props.gd")
const Interactable := preload("res://world/props/interactable.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")
const FOLIAGE_SHADER := preload("res://world/props/foliage.gdshader")

const TREE := Vector2(405.0, -148.5)
const SIGN := Vector2(397.0, -145.6)
const ROAD_COL := Color(0.3, 0.26, 0.19)
const WOOD := Color(0.34, 0.26, 0.18)
const IRON := Color(0.3, 0.3, 0.32)
const PUDDLES := [Vector2(394.0, 0.4), Vector2(388.5, -0.5), Vector2(399.5, 0.2)]   # x, desvio da estrada

static func places() -> Array:
	return [{"id": "estrada_antiga", "nome": "A estrada antiga", "p": Gen.ANTIGA}]

static func build(root: Node3D, r: Rect2) -> void:
	if r.end.x < Gen.OLD_ROAD_X0 - 2.0 or r.position.x > Gen.OLD_ROAD_X1 + 2.0 or r.end.y < -160.0 or r.position.y > -120.0:
		return
	_road(root, r)
	if r.has_point(TREE):
		_fallen_tree(root)
	if r.has_point(SIGN):
		_sign(root)
		_battle_marks(root)
	for pd in PUDDLES:
		var q := Vector2(pd.x, Gen.old_road_z(pd.x) + pd.y)
		if r.has_point(q):
			_puddle(root, q, 0.7 + absf(pd.y))
	if r.has_point(Gen.ANTIGA):
		_after_fight(root)
	_bushes(root, r)

## Faixa de terra estreita, com grama avançando pelas bordas.
static func _road(root: Node3D, r: Rect2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var x := maxf(r.position.x, Gen.OLD_ROAD_X0)
	var x_end := minf(r.end.x, Gen.OLD_ROAD_X1)
	while x < x_end - 0.01:
		var x1 := minf(x + 1.0, x_end)
		var z0 := Gen.old_road_z(x)
		var z1 := Gen.old_road_z(x1)
		if z0 > r.position.y - 2.0 and z0 < r.end.y + 2.0:
			any = true
			# a largura muda: a grama comeu trechos
			var h0 := 0.8 + 0.3 * sin(x * 0.7)
			var h1 := 0.8 + 0.3 * sin(x1 * 0.7)
			var q := [Vector3(x, Gen.height(x, z0 - h0) + 0.03, z0 - h0), Vector3(x1, Gen.height(x1, z1 - h1) + 0.03, z1 - h1),
				Vector3(x1, Gen.height(x1, z1 + h1) + 0.03, z1 + h1), Vector3(x, Gen.height(x, z0 + h0) + 0.03, z0 + h0)]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(ROAD_COL)
				st.set_normal(Vector3.UP)
				st.add_vertex(q[idx])
		x = x1
	if any:
		var mi := MeshInstance3D.new()
		var m := st.commit()
		m.surface_set_material(0, LowPoly.material())
		mi.mesh = m
		mi.set_meta("ascii_material", 3)
		root.add_child(mi)

## A árvore parecida com a dos dois, derrubada pela metade: o tronco deitado
## num ângulo, apoiado no chão; as raízes de um lado ainda presas.
static func _fallen_tree(root: Node3D) -> void:
	var y := Gen.height(TREE.x, TREE.y)
	var tree := Node3D.new()
	tree.position = Vector3(TREE.x, y, TREE.y)
	tree.rotation.y = 0.5
	root.add_child(tree)
	var tilt := Node3D.new()
	tilt.rotation.z = deg_to_rad(58.0)   # caiu para o lado, sem cair de todo
	tree.add_child(tilt)
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.34
	cm.height = 3.4
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.22, 0.17, 0.12)
	cm.material = tm
	trunk.mesh = cm
	trunk.position.y = 1.7
	trunk.set_meta("ascii_material", 3)
	tilt.add_child(trunk)
	for k in 3:
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.2 if k == 0 else 0.8
		sm.height = sm.radius * 1.4
		crown.mesh = sm
		var fm := ShaderMaterial.new()
		fm.shader = FOLIAGE_SHADER
		fm.set_shader_parameter("albedo", Color(0.13, 0.24, 0.15) if k > 0 else Color(0.08, 0.15, 0.11))
		fm.set_shader_parameter("sway", 0.08)
		crown.material_override = fm
		crown.position = Vector3(0.4 * k - 0.4, 3.4 + 0.3 * k, 0.6 * (k - 1))
		crown.set_meta("ascii_material", 10 if k == 0 else 21)
		crown.set_meta("ascii_sway", 0.08)
		tilt.add_child(crown)
	# o torrão das raízes levantado do lado de cima
	var roots := Props._mesh(root, LowPoly.rock(0.7, Color(0.24, 0.19, 0.13), 7101, 0.6), Vector3(TREE.x, y + 0.25, TREE.y), 3)
	roots.rotation.x = 0.8
	# o tronco deitado tem corpo: dá para encostar, não para atravessar
	var dir := Vector3(-cos(0.5), 0.0, sin(0.5))
	for k in 3:
		var at := Vector3(TREE.x, y, TREE.y) + dir * (0.6 + 0.85 * k)
		Props._solid(root, at + Vector3(0, 0.55 + 0.35 * (2 - k), 0), Vector3(0.6, 0.7, 0.6))
	_interact(root, "cap7_arvore", "examinar a árvore", Vector3(TREE.x + 0.8, y + 1.0, TREE.y + 1.0))
	Sound.add_point.call_deferred(root, "folhas", Vector3(TREE.x, y + 2.0, TREE.y), 2.0)

## A placa militar no poste, torta.
static func _sign(root: Node3D) -> void:
	var y := Gen.height(SIGN.x, SIGN.y)
	var post := Props._mesh(root, LowPoly.drums(0.08, 2.2, WOOD, 7201, 6), Vector3(SIGN.x, y + 1.1, SIGN.y), 3)
	post.rotation.z = 0.12
	var board := Props._mesh(root, LowPoly.planks(Vector3(1.3, 0.6, 0.06), WOOD.lightened(0.1), 7202), Vector3(SIGN.x + 0.12, y + 1.8, SIGN.y + 0.06), 3)
	board.rotation.z = 0.2
	# a cruz desbotada na placa e a seta
	var cr := Props._mesh(root, Props._box_mesh(Vector3(0.08, 0.4, 0.02), Color(0.45, 0.14, 0.1)), Vector3(SIGN.x - 0.2, y + 1.84, SIGN.y + 0.1), 14)
	cr.rotation.z = 0.2
	var cr2 := Props._mesh(root, Props._box_mesh(Vector3(0.28, 0.08, 0.02), Color(0.45, 0.14, 0.1)), Vector3(SIGN.x - 0.19, y + 1.9, SIGN.y + 0.1), 14)
	cr2.rotation.z = 0.2
	Props._solid(root, Vector3(SIGN.x, y + 1.0, SIGN.y), Vector3(0.25, 2.0, 0.25))
	_interact(root, "cap7_placa", "ler a placa", Vector3(SIGN.x, y + 1.0, SIGN.y + 1.0))

## Marcas de combate: lanças quebradas fincadas, um escudo amassado, um elmo
## com grama por dentro, manchas de queimado.
static func _battle_marks(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301
	for k in 5:
		var p := SIGN + Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-2.5, -0.5))
		var y := Gen.height(p.x, p.y)
		var len := rng.randf_range(0.9, 1.7)
		var sp := Props._mesh(root, LowPoly.drums(0.035, len, WOOD.darkened(0.2), 7310 + k, 5), Vector3(p.x, y + len * 0.4, p.y), 3)
		sp.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
	var sh_p := SIGN + Vector2(2.4, 0.4)
	var shield := Props._mesh(root, LowPoly.drums(0.42, 0.06, IRON, 7320, 8), Vector3(sh_p.x, Gen.height(sh_p.x, sh_p.y) + 0.06, sh_p.y), 8)
	shield.rotation.x = 0.15
	var hm_p := SIGN + Vector2(-2.8, -0.6)
	var helm := Props._mesh(root, LowPoly.drums(0.16, 0.3, IRON.darkened(0.2), 7321, 7), Vector3(hm_p.x, Gen.height(hm_p.x, hm_p.y) + 0.12, hm_p.y), 8)
	helm.rotation.z = 1.4
	for k in 3:
		var p := SIGN + Vector2(rng.randf_range(-7.0, 7.0), rng.randf_range(0.5, 3.0))
		var burn := Props._mesh(root, Props._box_mesh(Vector3(rng.randf_range(1.0, 2.0), 0.01, rng.randf_range(0.6, 1.2)), Color(0.05, 0.045, 0.04)),
			Vector3(p.x, Gen.height(p.x, p.y) + 0.02, p.y), 9, rng.randf() * TAU)
		burn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Poça parada num sulco da estrada (espelho; a figura não aparece nela).
static func _puddle(root: Node3D, q: Vector2, rad: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = 0.01
	cm.radial_segments = 12
	mi.mesh = cm
	var sm := ShaderMaterial.new()
	sm.shader = WATER_SHADER
	sm.set_shader_parameter("flow", Vector2.ZERO)
	sm.set_shader_parameter("sparkle_density", 0.1)
	mi.material_override = sm
	mi.position = Vector3(q.x, Gen.height(q.x, q.y) + 0.045, q.y)
	mi.scale = Vector3(1.6, 1, 0.8)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("ascii_material", 22)
	mi.set_meta("raio", rad)
	mi.add_to_group("poca")
	root.add_child(mi)

## Moitas baixas nas bordas: a vegetação cresceu (nada alto ao sul, para não
## tapar Aren).
static func _bushes(root: Node3D, r: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r.position.x * 13.0 + r.position.y)
	for k in 14:
		var x := rng.randf_range(maxf(r.position.x, Gen.OLD_ROAD_X0), minf(r.end.x, Gen.OLD_ROAD_X1))
		var side := -1.0 if rng.randf() < 0.7 else 1.0
		var z := Gen.old_road_z(x) + side * rng.randf_range(1.6, 3.2)
		if not r.has_point(Vector2(x, z)) or Vector2(x, z).distance_to(Gen.ANTIGA) < 5.0 or Vector2(x, z).distance_to(SIGN) < 2.0:
			continue
		var b := Props._mesh(root, LowPoly.rock(rng.randf_range(0.3, 0.6), Color(0.12, 0.2, 0.12), rng.randi(), 0.55), Vector3(x, Gen.height(x, z), z), 21)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a oeste, algumas árvores altas do lado da serra
	for k in 3:
		var x2 := rng.randf_range(maxf(r.position.x, Gen.OLD_ROAD_X0), minf(r.end.x, Gen.OLD_ROAD_X1))
		var z2 := Gen.old_road_z(x2) - rng.randf_range(6.0, 12.0)
		if not r.has_point(Vector2(x2, z2)) or Vector2(x2, z2).distance_to(TREE) < 4.0:
			continue
		var mi := Props._mesh(root, LowPoly.pine(rng.randf_range(4.5, 7.0), Color(0.14, 0.24, 0.15), rng.randi()), Vector3(x2, Gen.height(x2, z2) - 0.1, z2), 10)
		mi.rotation.y = rng.randf() * TAU
		Props._solid(root, Vector3(x2, Gen.height(x2, z2) + 1.0, z2), Vector3(0.5, 2.0, 0.5))

## Depois da luta: a armadura antiga fica na estrada; a insígnia, se Aren a
## deixou, está na grama ao lado; se enterrou, um montinho de terra na placa.
static func _after_fight(root: Node3D) -> void:
	if str(NarrativeState.get_flag("cap7.luta", "")) != "fim":
		return
	var p := Gen.ANTIGA + Vector2(0.6, 0.3)
	var y := Gen.height(p.x, p.y)
	var chest := Props._mesh(root, LowPoly.drums(0.28, 0.6, IRON, 7401, 8), Vector3(p.x, y + 0.22, p.y), 15)
	chest.rotation.z = PI * 0.5
	var helm := Props._mesh(root, LowPoly.drums(0.17, 0.32, IRON.darkened(0.15), 7402, 7), Vector3(p.x + 0.7, y + 0.14, p.y + 0.2), 15)
	helm.rotation.x = 1.3
	var sword := Props._mesh(root, Props._box_mesh(Vector3(1.0, 0.02, 0.07), Color(0.6, 0.6, 0.62)), Vector3(p.x - 0.4, y + 0.03, p.y + 0.6), 8, 0.4)
	sword.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match str(NarrativeState.get_flag("cap7.insignia", "")):
		"deixou":
			Props._mesh(root, LowPoly.drums(0.06, 0.02, Color(0.55, 0.15, 0.1), 7403, 6), Vector3(p.x - 0.9, y + 0.03, p.y + 0.9), 14)
		"enterrou":
			Props._mesh(root, LowPoly.rock(0.35, Color(0.2, 0.16, 0.11), 7404, 0.3), Vector3(SIGN.x + 0.5, Gen.height(SIGN.x, SIGN.y) + 0.02, SIGN.y + 0.4), 5)

static func _interact(root: Node3D, knot: String, prompt: String, at: Vector3) -> void:
	var it := Node3D.new()
	it.set_script(Interactable)
	it.name = "Ver_" + knot
	it.knot = knot
	it.prompt = prompt
	it.reach = 1.6
	it.once = false
	it.position = at
	root.add_child(it)
