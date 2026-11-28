## Rastros na água (M8): quem anda no raso do rio ou numa poça deixa anéis que
## se abrem e somem; no rio eles descem com a correnteza. A cena diz onde há
## superfície de água (water_surface(pés) → altura, ou NAN) e a correnteza.
## Os anéis são do material da água por onde passam (rio 4, poça 22), mais
## claros: no filtro viram um círculo de glifos claros.
extends Node3D

const POOL := 40
const LIFE := 1.5

## Correnteza do rio (m/s) para os anéis no rio; poças ficam paradas.
@export var drift := Vector2(0.25, 0.0)

var _rings: Array = []     # [MeshInstance3D, StandardMaterial3D, idade, raio final, drift: Vector2]
var _next := 0
var _t := {}               # por ator: segundos até o próximo anel
var _mesh: ArrayMesh

func _ready() -> void:
	_mesh = _ring_mesh()
	for i in POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.75, 0.85, 0.95, 0.0)
		m.no_depth_test = false
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_rings.append([mi, m, LIFE, 1.0, Vector2.ZERO])

## Anel fino (coroa circular) de raio 1, deitado.
func _ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var r0 := 0.86
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(a0), 0, sin(a0))
		var p1 := Vector3(cos(a1), 0, sin(a1))
		for v in [p0 * r0, p0, p1, p0 * r0, p1, p1 * r0]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()

## Um anel em `at` (y = superfície). size: raio final. mid: material ASCII.
func spawn(at: Vector3, size: float, mid: int, flows: bool) -> void:
	var r: Array = _rings[_next]
	_next = (_next + 1) % POOL
	var mi: MeshInstance3D = r[0]
	mi.global_position = at + Vector3(0, 0.012, 0)
	mi.scale = Vector3.ONE * 0.08
	mi.visible = true
	mi.set_meta("ascii_material", mid)
	r[2] = 0.0
	r[3] = size
	r[4] = drift if flows else Vector2.ZERO

func _process(delta: float) -> void:
	for r in _rings:
		if r[2] >= LIFE:
			continue
		r[2] += delta
		var mi: MeshInstance3D = r[0]
		var k: float = clampf(r[2] / LIFE, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 2.2)
		mi.scale = Vector3.ONE * lerpf(0.08, r[3], e)
		var d: Vector2 = r[4]
		mi.global_position += Vector3(d.x, 0, d.y) * delta
		(r[1] as StandardMaterial3D).albedo_color.a = (1.0 - k) * 0.85
		if r[2] >= LIFE:
			mi.visible = false
	var sc := get_tree().current_scene
	if sc == null or not sc.has_method("water_surface"):
		return
	for actor in get_tree().get_nodes_in_group("jogador") + get_tree().get_nodes_in_group("inimigo"):
		var body := actor as CharacterBody3D
		if body == null or body.has_meta("ilusao"):
			continue   # a ilusão não tem corpo: não mexe a água
		var scale_y: float = body.get("model_scale") if body.get("model_scale") != null else 1.0
		var feet := body.global_position - Vector3(0, 0.88 * scale_y, 0)
		var info: Array = sc.water_surface(feet)
		if info.is_empty():
			continue
		var spd := Vector2(body.velocity.x, body.velocity.z).length()
		var left: float = _t.get(body, 0.0) - delta
		if left <= 0.0:
			var moving := spd > 0.3
			spawn(Vector3(feet.x, info[0], feet.z), (0.6 if moving else 0.35) + spd * 0.12, info[1], info[2])
			left = 0.16 if spd > 3.0 else (0.28 if moving else 1.4)
		_t[body] = left
