## Corvos no campo de batalha: pousados, bicam o chão; quando Aren chega perto
## levantam voo, rodeiam alto e pousam de novo longe dele.
extends Node3D

@export var spots: Array[Vector2] = []
@export var count := 6

var _birds: Array = []   # [MeshInstance3D, estado, alvo: Vector3, t]
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 91
	for i in count:
		var mi := MeshInstance3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_color(Color(0.05, 0.05, 0.06))
		st.set_normal(Vector3.UP)
		# corpo e asas (losango achatado)
		for v in [Vector3(0, 0.12, -0.18), Vector3(0.22, 0.1, 0.0), Vector3(0, 0.12, 0.16), Vector3(0, 0.12, -0.18), Vector3(0, 0.12, 0.16), Vector3(-0.22, 0.1, 0.0)]:
			st.add_vertex(v)
		var m := st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(0, mat)
		mi.mesh = m
		var p: Vector2 = spots[i % spots.size()] + Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5))
		mi.position = Vector3(p.x, 0.02, p.y)
		mi.set_meta("ascii_material", 9)
		add_child(mi)
		_birds.append([mi, "chao", mi.position, _rng.randf()])

func _process(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("jogador") as Node3D
	for b in _birds:
		var mi: MeshInstance3D = b[0]
		b[3] += delta
		match b[1]:
			"chao":
				# bicadas: pulinhos curtos
				mi.position.y = 0.02 + absf(sin(b[3] * 3.0)) * 0.04 * float(int(b[3]) % 3 == 0)
				if pl and Vector2(pl.global_position.x - mi.position.x, pl.global_position.z - mi.position.z).length() < 4.5:
					b[1] = "voo"
					b[3] = 0.0
					var far: Vector2 = spots[_rng.randi() % spots.size()] + Vector2(_rng.randf_range(-2, 2), _rng.randf_range(-2, 2))
					b[2] = Vector3(far.x, 0.02, far.y)
					Sound.play("corvo", mi.position, -4.0, 0.1)
			"voo":
				var t: float = clampf(b[3] / 4.0, 0.0, 1.0)
				var start := mi.position
				var dest: Vector3 = b[2]
				var flat := Vector3(start.x, 0, start.z).lerp(Vector3(dest.x, 0, dest.z), delta * 0.5)
				mi.position = Vector3(flat.x, 0.02 + sin(t * PI) * 5.0, flat.z)
				mi.scale = Vector3(1.0 + 0.4 * absf(sin(b[3] * 14.0)), 1.0, 1.0)   # bater de asas
				if t >= 1.0:
					b[1] = "chao"
					mi.scale = Vector3.ONE
					mi.position = dest
