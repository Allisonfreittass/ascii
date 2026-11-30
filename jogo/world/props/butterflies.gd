## Borboletas de dia (vida no mundo): algumas voam em volta de Aren, perto do
## chão, mudando de rumo, pousando de vez em quando; somem à noite (os
## vaga-lumes tomam o lugar) e com chuva. Asas que abrem e fecham.
extends Node3D

const COUNT := 7
const COLORS := [Color(0.98, 0.92, 0.5), Color(0.98, 0.98, 0.95), Color(0.95, 0.55, 0.2), Color(0.6, 0.72, 1.0)]

var _b: Array = []     # [MeshInstance3D, alvo: Vector3, pouso: float, fase]
var _rng := RandomNumberGenerator.new()

func _wing_mesh(c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(c)
	st.set_normal(Vector3.UP)
	for v in [Vector3(0, 0, -0.03), Vector3(-0.09, 0, -0.06), Vector3(-0.08, 0, 0.05),
			Vector3(0, 0, -0.03), Vector3(0.08, 0, 0.05), Vector3(0.09, 0, -0.06)]:
		st.add_vertex(v)
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	return m

func _ready() -> void:
	_rng.randomize()
	for i in COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = _wing_mesh(COLORS[i % COLORS.size()])
		mi.set_meta("ascii_material", 16)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_b.append([mi, Vector3.ZERO, 0.0, _rng.randf() * TAU])

func _process(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	if pl == null:
		return
	var sky := get_tree().get_first_node_in_group("tempo")
	var day: bool = sky == null or (sky.hour > 7.0 and sky.hour < 18.5)
	var clima := get_tree().current_scene.find_child("Clima", false, false) if get_tree().current_scene else null
	var rain: float = clima.rain if clima and clima.get("rain") != null else 0.0
	# nos Campos de Veyr (o campo de batalha) só corvos
	var in_campos := absf(pl.global_position.x) < 40.0 and pl.global_position.z > 7.0 and pl.global_position.z < 37.0
	var on := day and rain < 0.2 and not in_campos
	var t := Time.get_ticks_msec() / 1000.0
	for b in _b:
		var mi: MeshInstance3D = b[0]
		if not on:
			mi.visible = false
			continue
		var far := Vector2(mi.global_position.x - pl.global_position.x, mi.global_position.z - pl.global_position.z).length()
		if not mi.visible or far > 11.0:
			var a := _rng.randf() * TAU
			mi.global_position = pl.global_position + Vector3(cos(a) * _rng.randf_range(3.0, 8.0), -0.4, sin(a) * _rng.randf_range(3.0, 8.0))
			b[1] = mi.global_position
			mi.visible = true
		if b[2] > 0.0:
			# pousada: asas abrem devagar
			b[2] -= delta
			mi.scale = Vector3(0.5 + 0.5 * absf(sin(t * 1.5 + b[3])), 1, 1)
			continue
		if mi.global_position.distance_to(b[1]) < 0.3:
			if _rng.randf() < 0.25:
				b[2] = _rng.randf_range(1.5, 4.0)
				b[1].y = pl.global_position.y - 0.75
			else:
				b[1] = mi.global_position + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-2.5, 2.5))
				b[1].y = pl.global_position.y - 0.5 + _rng.randf_range(0.0, 1.2)
		var dir: Vector3 = (b[1] - mi.global_position)
		var step := minf(dir.length(), delta * 1.6)
		mi.global_position += dir.normalized() * step + Vector3(0, sin(t * 7.0 + b[3]) * 0.01, 0)
		mi.rotation.y = atan2(dir.x, dir.z)
		mi.scale = Vector3(0.25 + 0.75 * absf(sin(t * 14.0 + b[3])), 1, 1)   # bate as asas
