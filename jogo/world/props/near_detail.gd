## Detalhe perto de Aren (pedido do usuário: o que o jogador não vê não precisa
## existir; o orçamento vai para onde ele olha). Ladrilhos de 16 m num raio de
## ~26 m em volta de Aren ganham uma camada extra, montada em segundo plano e
## solta quando ele se afasta:
##   pedrinhas no chão e nas estradas (mais nas estradas);
##   gravetos e folhas caídas (marrom, ocre, vermelho);
##   cogumelos em grupos;
##   poças nas estradas de terra (água parada que reflete o céu e mexe quando
##   Aren pisa: grupo "poca").
## Cada tipo é um MultiMesh (um objeto por ladrilho). Vale nos Campos, na
## Estrada de Veyr e no mundo contínuo (cada um com o seu relevo).
extends Node3D

const Gen := preload("res://world/stream/terrain_gen.gd")
const EV := preload("res://world/greybox/estrada_veyr.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const WATER_SHADER := preload("res://world/props/water.gdshader")

const TILE := 16.0
const LOAD_R := 26.0
const FREE_R := 44.0
const MAX_PENDING := 2

var target: Node3D
## Altura do chão nos Campos (a cena dá: ponte_arken.ground_height).
var campos_height: Callable
var _tiles := {}      # Vector2i -> Node3D
var _pending := {}    # Vector2i -> [task, Node3D]
var _meshes := {}

func _ready() -> void:
	_meshes.pebble = LowPoly.rock(0.07, Color(1, 1, 1), 31, 0.5)
	_meshes.twig = _twig_mesh()
	_meshes.leaf = _leaf_mesh()
	_meshes.shroom = _shroom_mesh()

func _twig_mesh() -> ArrayMesh:
	var bm := BoxMesh.new()
	bm.size = Vector3(0.36, 0.025, 0.03)
	return _to_array(bm)

func _leaf_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for v in [Vector3(-0.07, 0, 0), Vector3(0, 0.005, -0.05), Vector3(0.07, 0, 0), Vector3(-0.07, 0, 0), Vector3(0.07, 0, 0), Vector3(0, 0.005, 0.05)]:
		st.add_vertex(v)
	return st.commit()

func _shroom_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	var stem := CylinderMesh.new()
	stem.top_radius = 0.018
	stem.bottom_radius = 0.022
	stem.height = 0.08
	stem.radial_segments = 6
	var cap := SphereMesh.new()
	cap.radius = 0.055
	cap.height = 0.06
	cap.radial_segments = 8
	cap.rings = 3
	cap.is_hemisphere = true
	st.append_from(stem, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)))
	st.append_from(cap, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.075, 0)))
	return st.commit()

static func _to_array(pm: PrimitiveMesh) -> ArrayMesh:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pm.get_mesh_arrays())
	return am

# ------------------------------------------------------------------ relevo

## [altura, chão: "grama" | "estrada" | "rocha" | ""] num ponto do mundo.
func _ground(p: Vector2) -> Array:
	if Gen.in_domain(p.x, p.y):
		var h := Gen.height(p.x, p.y)
		if Gen.road_dist(p.x, p.y) < 1.4 or Gen.old_road_dist(p.x, p.y) < 1.2:
			return [h, "estrada"]
		if Gen.normal(p.x, p.y).y < 0.8:
			return [h, "rocha"]
		if (p.x > Gen.LUMEN_X - 2.0 and p.x < 356.0) or (p.x > Gen.PORTO_X0 - 8.0 and p.y > -110.0):
			return [h, "pedra"]
		return [h, "grama"]
	if EV.in_region(p.x, p.y):
		var h2 := EV.height(p.x, p.y)
		if p.y < 45.0:
			return [h2, ""]
		if absf(p.x - EV.road_x(p.y)) < 1.2:
			return [h2, "estrada"]
		return [h2, "grama" if EV.normal(p.x, p.y).y > 0.8 else "rocha"]
	if absf(p.x) < 39.0 and p.y > 8.0 and p.y < 36.0 and campos_height.is_valid():
		var h3: float = campos_height.call(p)
		if h3 < -0.5:
			return [0.0, ""]
		if absf(p.x - sin(p.y * 0.11) * 0.8) < 1.2:
			return [h3, "estrada"]
		return [h3, "grama"]
	return [0.0, ""]

# ------------------------------------------------------------------ montagem (thread)

func _build(key: Vector2i, root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = key.x * 92821 + key.y * 68903 + 7
	var o := Vector2(key) * TILE
	var lists := {"pebble": [], "twig": [], "leaf": [], "shroom": []}
	var puddles := []
	# pedrinhas: espalhadas, mais nas estradas e na rocha
	for i in 260:
		var p := o + Vector2(rng.randf() * TILE, rng.randf() * TILE)
		var g := _ground(p)
		if g[1] == "" or g[1] == "pedra":
			continue
		if g[1] == "grama" and rng.randf() < 0.6:
			continue
		var s := rng.randf_range(0.6, 1.8) * (1.4 if g[1] == "rocha" else 1.0)
		var c := Color(0.78, 0.75, 0.7).lerp(Color(0.6, 0.57, 0.52), rng.randf()).lerp(Color(0.8, 0.68, 0.5), rng.randf() * 0.4)
		lists.pebble.append([Vector3(p.x, g[0] + 0.01, p.y), s, rng.randf() * TAU, c])
	# gravetos e folhas caídas na grama
	for i in 140:
		var p := o + Vector2(rng.randf() * TILE, rng.randf() * TILE)
		var g := _ground(p)
		if g[1] != "grama" and g[1] != "estrada":
			continue
		if rng.randf() < 0.3:
			lists.twig.append([Vector3(p.x, g[0] + 0.02, p.y), rng.randf_range(0.7, 1.4), rng.randf() * TAU, Color(0.42, 0.32, 0.22).darkened(rng.randf() * 0.3)])
		else:
			var lc: Color = [Color(0.62, 0.42, 0.18), Color(0.7, 0.28, 0.14), Color(0.5, 0.46, 0.2), Color(0.45, 0.3, 0.16)][rng.randi() % 4]
			lists.leaf.append([Vector3(p.x, g[0] + 0.025, p.y), rng.randf_range(0.8, 1.4), rng.randf() * TAU, lc])
	# cogumelos em grupos de 3 a 7
	for k in rng.randi_range(0, 3):
		var c0 := o + Vector2(rng.randf() * TILE, rng.randf() * TILE)
		var g0 := _ground(c0)
		if g0[1] != "grama":
			continue
		var cc: Color = [Color(0.85, 0.8, 0.7), Color(0.72, 0.3, 0.2), Color(0.8, 0.62, 0.36)][rng.randi() % 3]
		for j in rng.randi_range(3, 7):
			var p := c0 + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))
			var g := _ground(p)
			lists.shroom.append([Vector3(p.x, g[0], p.y), rng.randf_range(0.7, 1.5), rng.randf() * TAU, cc.darkened(rng.randf() * 0.2)])
	# poças nas estradas de terra
	for k in 3:
		var p := o + Vector2(rng.randf() * TILE, rng.randf() * TILE)
		var g := _ground(p)
		if g[1] == "estrada" and rng.randf() < 0.55:
			puddles.append([Vector3(p.x, g[0] + 0.035, p.y), rng.randf_range(0.35, 0.75), rng.randf() * TAU])
	var mats := {"pebble": 2, "twig": 3, "leaf": 21, "shroom": 7}
	for kind in lists:
		var arr: Array = lists[kind]
		if arr.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _meshes[kind]
		mm.instance_count = arr.size()
		for i in arr.size():
			var it: Array = arr[i]
			var b := Basis(Vector3.UP, it[2]).scaled(Vector3.ONE * it[1])
			mm.set_instance_transform(i, Transform3D(b, it[0]))
			mm.set_instance_color(i, it[3])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9
		if kind == "leaf":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("ascii_material", mats[kind])
		root.add_child(mi)
	for pd in puddles:
		var pw := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = pd[1]
		cm.bottom_radius = pd[1]
		cm.height = 0.01
		cm.radial_segments = 12
		pw.mesh = cm
		var sm := ShaderMaterial.new()
		sm.shader = WATER_SHADER
		sm.set_shader_parameter("flow", Vector2.ZERO)
		sm.set_shader_parameter("sparkle_density", 0.08)
		pw.material_override = sm
		pw.position = pd[0]
		pw.scale = Vector3(1.6, 1.0, 0.9)
		pw.rotation.y = pd[2]
		pw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pw.set_meta("ascii_material", 22)
		pw.set_meta("raio", pd[1])
		pw.add_to_group("poca")
		root.add_child(pw)

# ------------------------------------------------------------------ fluxo

func _process(_delta: float) -> void:
	if target == null:
		target = get_tree().get_first_node_in_group("jogador") as Node3D
		if target == null:
			return
	var p := Vector2(target.global_position.x, target.global_position.z)
	var c := Vector2i(floori(p.x / TILE), floori(p.y / TILE))
	var reach := int(ceil(LOAD_R / TILE))
	for dx in range(-reach, reach + 1):
		for dz in range(-reach, reach + 1):
			var key := c + Vector2i(dx, dz)
			if _tiles.has(key) or _pending.has(key) or _pending.size() >= MAX_PENDING:
				continue
			var center := (Vector2(key) + Vector2(0.5, 0.5)) * TILE
			if center.distance_to(p) > LOAD_R + TILE * 0.5:
				continue
			var root := Node3D.new()
			root.name = "Detalhe_%d_%d" % [key.x, key.y]
			_pending[key] = [WorkerThreadPool.add_task(_build.bind(key, root)), root]
	for key in _pending.keys():
		var it: Array = _pending[key]
		if WorkerThreadPool.is_task_completed(it[0]):
			WorkerThreadPool.wait_for_task_completion(it[0])
			_pending.erase(key)
			add_child(it[1])
			_tiles[key] = it[1]
			var view := get_tree().get_first_node_in_group("ascii_view")
			if view and view.has_method("_make_id_twins"):
				view._make_id_twins(it[1], 2)
			break
	for key in _tiles.keys():
		var center := (Vector2(key) + Vector2(0.5, 0.5)) * TILE
		if center.distance_to(p) > FREE_R:
			_tiles[key].queue_free()
			_tiles.erase(key)

func _exit_tree() -> void:
	for key in _pending:
		WorkerThreadPool.wait_for_task_completion(_pending[key][0])
		(_pending[key][1] as Node).free()
	_pending.clear()
