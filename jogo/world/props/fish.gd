## Peixes da Lagoa Parada: sombras escuras logo abaixo da superfície.
## Vagam devagar; se Aren chega perto andando ou correndo, fogem num disparo;
## se ele fica parado na beira ou no píer, alguns chegam perto, curiosos.
## Só aparecem com Aren a menos de SHOW_DIST (de longe a lagoa é só espelho).
extends Node3D

const LowPoly := preload("res://world/props/lowpoly.gd")
const SHOW_DIST := 11.0

@export var area := Rect2()
@export var surface_y := 0.0
## Retângulo onde não nadam (debaixo do píer).
@export var avoid := Rect2()
@export var count := 7

var _fish: Array = []    # [MeshInstance3D, vel: Vector2, target: Vector2, flee_t, size]
var _rng := RandomNumberGenerator.new()
var _still_t := 0.0
var _alpha := 0.0

func _ready() -> void:
	_rng.seed = 71
	for i in count:
		var mi := MeshInstance3D.new()
		var size := _rng.randf_range(0.5, 0.85)
		mi.mesh = _fish_mesh(size, i)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("ascii_material", 22)
		var p := _random_point()
		mi.position = Vector3(p.x, surface_y, p.y)
		add_child(mi)
		_fish.append([mi, Vector2.ZERO, _random_point(), 0.0, size])

## Peixe baixo e escuro: corpo em losango alongado e cauda em V, achatados.
func _fish_mesh(size: float, seed: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# um pouco mais claros que a água escura: de noite leem como lampejos
	var c := Color(0.62, 0.64, 0.58).lerp(Color(0.85, 0.62, 0.25), _rng.randf())
	st.set_color(c)
	st.set_normal(Vector3.UP)
	var L := size
	var W := size * 0.28
	var body := [Vector3(0, 0, -L * 0.5), Vector3(W * 0.5, 0, -L * 0.05), Vector3(0, 0, L * 0.32), Vector3(-W * 0.5, 0, -L * 0.05)]
	for t in [[0, 1, 2], [0, 2, 3]]:
		for k in t:
			st.add_vertex(body[k])
	var tail := [Vector3(0, 0, L * 0.28), Vector3(W * 0.55, 0, L * 0.55), Vector3(-W * 0.55, 0, L * 0.55)]
	for v in tail:
		st.add_vertex(v)
	var m := st.commit()
	m.surface_set_material(0, LowPoly.material())
	return m

func _random_point() -> Vector2:
	for i in 20:
		var p := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		if not avoid.has_point(p):
			return p
	return area.get_center()

func _process(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as CharacterBody3D
	var pp := Vector2(pl.global_position.x, pl.global_position.z) if pl else Vector2(INF, INF)
	var moving := pl != null and Vector2(pl.velocity.x, pl.velocity.z).length() > 0.6
	var dist_pond := Vector2(clampf(pp.x, area.position.x, area.end.x), clampf(pp.y, area.position.y, area.end.y)).distance_to(pp)
	_still_t = 0.0 if moving or dist_pond > 2.5 else _still_t + delta
	_alpha = move_toward(_alpha, 1.0 if dist_pond < SHOW_DIST else 0.0, delta)
	visible = _alpha > 0.01
	if not visible:
		return
	for f in _fish:
		var mi: MeshInstance3D = f[0]
		var p := Vector2(mi.position.x, mi.position.z)
		var vel: Vector2 = f[1]
		var target: Vector2 = f[2]
		var to_pl := p - pp
		var speed := 0.35
		if moving and to_pl.length() < 3.0:
			f[3] = _rng.randf_range(0.8, 1.4)    # disparo para longe
		if f[3] > 0.0:
			f[3] -= delta
			target = p + to_pl.normalized() * 3.0
			speed = 2.4
		elif _still_t > 3.0 and to_pl.length() > 1.3 and f[4] < 0.7:
			target = pp + (p - pp).normalized() * 1.2    # curiosos
			speed = 0.9
		elif p.distance_to(target) < 0.4:
			f[2] = _random_point()
		var want := (target - p).normalized() * speed if p.distance_to(target) > 0.05 else Vector2.ZERO
		vel = vel.lerp(want, clampf(delta * (4.0 if f[3] > 0.0 else 1.2), 0.0, 1.0))
		var np := p + vel * delta
		np.x = clampf(np.x, area.position.x, area.end.x)
		np.y = clampf(np.y, area.position.y, area.end.y)
		if avoid.has_point(np):
			np = p
			f[2] = _random_point()
		f[1] = vel
		mi.position = Vector3(np.x, surface_y, np.y)
		if vel.length() > 0.02:
			mi.rotation.y = atan2(-vel.x, -vel.y)
		# nada ondulando
		mi.rotation.z = sin(Time.get_ticks_msec() * 0.008 + f[4] * 20.0) * 0.08
