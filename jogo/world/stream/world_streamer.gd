## Mundo contínuo em chunks (tecnico/arquitetura.md §8). Carrega, em segundo
## plano, os chunks de terreno em volta de Aren e solta os que ficaram longe.
## Cada chunk é montado inteiro numa thread (WorkerThreadPool): alturas, malhas
## (chão e rocha), estrada, colisão, grama, árvores, pedras e os gêmeos de ID
## do filtro ASCII. A thread principal só põe na árvore um chunk pronto por
## quadro (sem tela de load e sem soluço).
## O estado que importa (baús, variantes) vive nas flags globais, então soltar
## um chunk não perde nada.
extends Node3D

const Gen := preload("res://world/stream/terrain_gen.gd")
const LowPoly := preload("res://world/props/lowpoly.gd")
const GrassField := preload("res://world/props/grass_field.gd")

## Carrega chunks cujo centro está a menos disto de Aren; solta além de unload.
@export var load_radius := 58.0
@export var unload_radius := 84.0
@export var max_builds := 2

## Material ASCII de cada parte (ids de materials.tres).
const MID_GROUND := 5
const MID_ROCK := 25
const MID_ROAD := 3
const MID_TREE := 10
const MID_STONE := 2

var loaded := {}          # Vector2i -> Node3D
var _pending := {}        # Vector2i -> task id
var _ready_q: Array = []  # [Vector2i, Node3D]
var _mutex := Mutex.new()
var view: Node            # AsciiView (gêmeos de ID)
var stats := {"montados": 0, "soltos": 0, "max_ms_anexar": 0.0}
var _announced := false

func _process(_delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	if pl == null:
		return
	if view == null:
		view = get_tree().get_first_node_in_group("ascii_view")
	var p := Vector2(pl.global_position.x, pl.global_position.z)
	var c := Gen.chunk_of(p.x, p.y)
	if Gen.in_domain(p.x, p.y) and p.x > 44.0 and not _announced:
		_announced = true
		Events.place_discovered.emit("estrada_lumen", "Estrada para Lúmen")
	# 0) Aren apareceu dentro do domínio sem chão (início, save): monta já o chunk
	#    sob os pés, nesta thread (um soluço só, no instante em que ele aparece)
	if Gen.in_domain(p.x, p.y) and not loaded.has(c):
		if _pending.has(c):
			WorkerThreadPool.wait_for_task_completion(_pending[c])
		else:
			_build(c)
			_pending[c] = -1
		_attach_key(c)
	# 1) pedir os que faltam (mais perto primeiro)
	var reach := int(ceil(load_radius / Gen.CHUNK)) + 1
	var want: Array = []
	for di in range(-reach, reach + 1):
		for dk in range(-reach, reach + 1):
			var key := Vector2i(c.x + di, c.y + dk)
			if key.x < 0 or key.y < 0:
				continue
			var d := Gen.chunk_rect(key.x, key.y).get_center().distance_to(p)
			if d < load_radius and not loaded.has(key) and not _pending.has(key):
				want.append([d, key])
	want.sort_custom(func(a, b): return a[0] < b[0])
	for w in want:
		if _pending.size() >= max_builds:
			break
		var key: Vector2i = w[1]
		_pending[key] = WorkerThreadPool.add_task(_build.bind(key))
	# 2) pôr na árvore no máximo um pronto por quadro
	_mutex.lock()
	var item = _ready_q.pop_front() if not _ready_q.is_empty() else null
	_mutex.unlock()
	if item != null:
		_attach(item)
	# 3) soltar os longe
	for key3 in loaded.keys():
		if Gen.chunk_rect(key3.x, key3.y).get_center().distance_to(p) > unload_radius:
			loaded[key3].queue_free()
			loaded.erase(key3)
			stats.soltos += 1

func _attach(item: Array) -> void:
	var key: Vector2i = item[0]
	if _pending.has(key) and _pending[key] >= 0:
		WorkerThreadPool.wait_for_task_completion(_pending[key])
	_pending.erase(key)
	if loaded.has(key):
		(item[1] as Node).free()
		return
	var t0 := Time.get_ticks_usec()
	add_child(item[1])
	loaded[key] = item[1]
	stats.montados += 1
	stats.max_ms_anexar = maxf(stats.max_ms_anexar, (Time.get_ticks_usec() - t0) / 1000.0)

## Tira da fila e põe na árvore o chunk `key` (já montado).
func _attach_key(key: Vector2i) -> void:
	_mutex.lock()
	var found = null
	for i in _ready_q.size():
		if _ready_q[i][0] == key:
			found = _ready_q[i]
			_ready_q.remove_at(i)
			break
	_mutex.unlock()
	if found != null:
		_attach(found)

func _exit_tree() -> void:
	for key in _pending:
		if _pending[key] >= 0:
			WorkerThreadPool.wait_for_task_completion(_pending[key])
	_pending.clear()
	for item in _ready_q:
		(item[1] as Node).free()
	_ready_q.clear()

# ------------------------------------------------------------------ montagem (thread)

func _build(key: Vector2i) -> void:
	var r := Gen.chunk_rect(key.x, key.y)
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [key.x, key.y]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var n := int(Gen.CHUNK) + 1
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	for iz in n:
		for ix in n:
			hs[iz * n + ix] = Gen.height(r.position.x + ix, r.position.y + iz)
	_terrain(root, r, hs, n)
	_road(root, r)
	_collision(root, r, hs, n)
	_scatter(root, r, rng)
	_grass(root, r, key)
	if view and view.has_method("_make_id_twins"):
		view._make_id_twins(root, MID_GROUND)
	_mutex.lock()
	_ready_q.append([key, root])
	_mutex.unlock()

## Chão (liso, cor do chão sob a grama) e encostas íngremes (rocha em estratos,
## facetada), em malhas separadas: cada uma com seu material no filtro.
func _terrain(root: Node3D, r: Rect2, hs: PackedFloat32Array, n: int) -> void:
	var g := SurfaceTool.new()
	g.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := SurfaceTool.new()
	k.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gn := 0
	var kn := 0
	for iz in n - 1:
		for ix in n - 1:
			var p00 := Vector3(r.position.x + ix, hs[iz * n + ix], r.position.y + iz)
			var p10 := Vector3(r.position.x + ix + 1, hs[iz * n + ix + 1], r.position.y + iz)
			var p01 := Vector3(r.position.x + ix, hs[(iz + 1) * n + ix], r.position.y + iz + 1)
			var p11 := Vector3(r.position.x + ix + 1, hs[(iz + 1) * n + ix + 1], r.position.y + iz + 1)
			for tri in [[p00, p01, p10], [p10, p01, p11]]:
				var a: Vector3 = tri[0]
				var b: Vector3 = tri[1]
				var c: Vector3 = tri[2]
				var nrm := (b - a).cross(c - a).normalized()
				if nrm.y < 0.0:
					nrm = -nrm
				if nrm.y < 0.8:
					# rocha: faixas pela altura (estratos) e mais escura embaixo
					var band := fposmod(floor((a.y + b.y + c.y) / 3.0 / 0.7), 3.0)
					var col := Gen.ROCK.darkened(0.08 * band + 0.25 * (1.0 - clampf(a.y / 8.0, 0.0, 1.0)))
					for v in [a, b, c]:
						k.set_color(col)
						k.set_normal(nrm)
						k.add_vertex(v)
					kn += 1
				else:
					for v in [a, b, c]:
						g.set_color(Gen.GROUND)
						g.set_normal(Gen.normal(v.x, v.z))
						g.add_vertex(v)
					gn += 1
	if gn > 0:
		var mi := MeshInstance3D.new()
		var m := g.commit()
		m.surface_set_material(0, LowPoly.material())
		mi.mesh = m
		mi.set_meta("ascii_material", MID_GROUND)
		root.add_child(mi)
	if kn > 0:
		var mk := MeshInstance3D.new()
		var mm := k.commit()
		mm.surface_set_material(0, LowPoly.material())
		mk.mesh = mm
		mk.set_meta("ascii_material", MID_ROCK)
		root.add_child(mk)

## Faixa de terra da estrada, colada no chão.
func _road(root: Node3D, r: Rect2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := 1.3
	var any := false
	var x := r.position.x
	while x < r.end.x - 0.01:
		var x1 := minf(x + 1.0, r.end.x)
		var z0 := Gen.road_z(x)
		var z1 := Gen.road_z(x1)
		if (z0 > r.position.y - 2.0 and z0 < r.end.y + 2.0) or (z1 > r.position.y - 2.0 and z1 < r.end.y + 2.0):
			any = true
			var q := [Vector3(x, Gen.height(x, z0 - half) + 0.03, z0 - half), Vector3(x1, Gen.height(x1, z1 - half) + 0.03, z1 - half),
				Vector3(x1, Gen.height(x1, z1 + half) + 0.03, z1 + half), Vector3(x, Gen.height(x, z0 + half) + 0.03, z0 + half)]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(Gen.ROAD)
				st.set_normal(Vector3.UP)
				st.add_vertex(q[idx])
		x = x1
	if any:
		var mi := MeshInstance3D.new()
		var m := st.commit()
		m.surface_set_material(0, LowPoly.material())
		mi.mesh = m
		mi.set_meta("ascii_material", MID_ROAD)
		root.add_child(mi)

func _collision(root: Node3D, r: Rect2, hs: PackedFloat32Array, n: int) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := HeightMapShape3D.new()
	sh.map_width = n
	sh.map_depth = n
	sh.map_data = hs
	cs.shape = sh
	body.add_child(cs)
	body.position = Vector3(r.position.x + Gen.CHUNK * 0.5, 0.0, r.position.y + Gen.CHUNK * 0.5)
	root.add_child(body)

## Pinheiros, pedras e alguns arbustos, longe da estrada e fora da rocha.
func _scatter(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	for i in 34:
		var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
		if Gen.road_dist(p.x, p.y) < 4.0 or Gen.normal(p.x, p.y).y < 0.85:
			continue
		# entre a estrada e a câmera (ao sul) só pedras baixas: árvore ali tapa Aren
		var south := p.y - Gen.road_z(p.x)
		var near_cam := south > 0.0 and south < 11.0
		var h := Gen.height(p.x, p.y)
		var roll := rng.randf()
		if near_cam and roll < 0.32:
			roll = 0.4
		if roll < 0.32:
			var mi := MeshInstance3D.new()
			mi.mesh = LowPoly.pine(rng.randf_range(4.0, 7.5), Color(0.14, 0.24, 0.15).darkened(rng.randf_range(0.0, 0.2)), rng.randi())
			mi.position = Vector3(p.x, h - 0.1, p.y)
			mi.rotation.y = rng.randf() * TAU
			mi.set_meta("ascii_material", MID_TREE)
			root.add_child(mi)
			var b := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.5, 2.0, 0.5)
			cs.shape = sh
			b.add_child(cs)
			b.position = mi.position + Vector3(0, 1.0, 0)
			root.add_child(b)
		elif roll < 0.5:
			var rk := MeshInstance3D.new()
			var rad := rng.randf_range(0.3, 0.9)
			rk.mesh = LowPoly.rock(rad, Color(0.45, 0.43, 0.4), rng.randi(), 0.35)
			rk.position = Vector3(p.x, h - 0.05, p.y)
			rk.rotation.y = rng.randf() * TAU
			rk.set_meta("ascii_material", MID_STONE)
			root.add_child(rk)

func _grass(root: Node3D, r: Rect2, key: Vector2i) -> void:
	var g := Node3D.new()
	g.set_script(GrassField)
	g.name = "Grama"
	g.area = r
	g.density = 16.0
	g.trample = false
	g.seed = hash(key) & 0xFFFF
	g.height_fn = func(p: Vector2) -> float: return Gen.grass_height(p)
	g.set_meta("ascii_material", MID_GROUND)
	g.build()
	root.add_child(g)
