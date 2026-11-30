## Bandos de pássaros (vida no mundo): de tempos em tempos um bando de 4 a 9
## pássaros cruza o céu sobre Aren, batendo as asas, em V solto; a sombra
## deles passa pelo chão e a água reflete. Segue Aren (vale no mundo inteiro).
extends Node3D

@export var interval := Vector2(14.0, 30.0)   # segundos entre bandos
@export var height := Vector2(9.0, 15.0)

var _rng := RandomNumberGenerator.new()
var _wait := 4.0
var _birds: Array = []      # [MeshInstance3D, velocidade, fase]
var _mesh: ArrayMesh
var _alive := 0.0

func _ready() -> void:
	_rng.randomize()
	_mesh = _bird_mesh()

## Pássaro: um "v" de duas asas (o filtro vira um glifo escuro que pisca).
func _bird_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.06, 0.06, 0.07))
	st.set_normal(Vector3.UP)
	for v in [Vector3(0, 0, 0.08), Vector3(-0.34, 0.08, -0.06), Vector3(-0.3, 0.06, 0.04),
			Vector3(0, 0, 0.08), Vector3(0.3, 0.06, 0.04), Vector3(0.34, 0.08, -0.06),
			Vector3(0, 0, 0.12), Vector3(-0.05, 0, -0.12), Vector3(0.05, 0, -0.12)]:
		st.add_vertex(v)
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	return m

func _spawn() -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	if pl == null:
		return
	var dir := Vector2.from_angle(_rng.randf() * TAU)
	var side := Vector2(-dir.y, dir.x)
	var start := Vector2(pl.global_position.x, pl.global_position.z) - dir * 34.0 + side * _rng.randf_range(-10.0, 10.0)
	var h := _rng.randf_range(height.x, height.y) + pl.global_position.y
	var n := _rng.randi_range(4, 9)
	var speed := _rng.randf_range(5.0, 7.5)
	for i in n:
		var row := (i + 1) / 2
		var lr := -1.0 if i % 2 == 0 else 1.0
		var off := -dir * row * 1.3 + side * lr * row * 1.1 + Vector2(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.4, 0.4))
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh
		mi.position = Vector3(start.x + off.x, h + _rng.randf_range(-0.6, 0.6), start.y + off.y)
		mi.rotation.y = atan2(dir.x, dir.y)
		mi.scale = Vector3.ONE * _rng.randf_range(0.9, 1.3)
		mi.set_meta("ascii_material", 9)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		_birds.append([mi, Vector3(dir.x, 0, dir.y) * speed, _rng.randf() * TAU])
	_alive = 70.0 / speed

func _process(delta: float) -> void:
	if _birds.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(interval.x, interval.y)
			_spawn()
		return
	_alive -= delta
	var t := Time.get_ticks_msec() / 1000.0
	for b in _birds:
		var mi: MeshInstance3D = b[0]
		mi.position += b[1] * delta
		# bater de asas: o "v" abre e fecha; de vez em quando plana
		var flap := sin(t * 11.0 + b[2])
		mi.scale.y = 1.0 + 2.2 * flap * (0.5 + 0.5 * sin(t * 0.7 + b[2]))
		mi.position.y += sin(t * 2.0 + b[2]) * 0.004
	if _alive <= 0.0:
		for b in _birds:
			(b[0] as Node).queue_free()
		_birds.clear()
