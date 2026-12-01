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
		# corvo (antes um losango chato, que no ar parecia uma placa cinza
		# boiando): corpo, cabeça com bico, cauda em leque e duas asas que batem
		var mi := MeshInstance3D.new()
		mi.mesh = _body_mesh()
		for side in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			w.name = "Asa"
			w.mesh = _wing_mesh(side)
			w.position = Vector3(side * 0.04, 0.12, -0.02)
			w.set_meta("ascii_material", 9)
			mi.add_child(w)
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
				# asas batendo, corpo virado para onde voa
				var flap := sin(b[3] * 14.0) * 0.7
				for w in mi.get_children():
					if w.name.begins_with("Asa"):
						(w as Node3D).rotation.z = flap * (1.0 if (w as Node3D).position.x > 0.0 else -1.0)
				var dir := Vector3(dest.x - start.x, 0, dest.z - start.z)
				if dir.length() > 0.01:
					mi.rotation.y = atan2(-dir.x, -dir.z)
				if t >= 1.0:
					b[1] = "chao"
					for w in mi.get_children():
						if w.name.begins_with("Asa"):
							(w as Node3D).rotation.z = 0.0
					mi.position = dest


static func _mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.04, 0.04, 0.05)
	mat.roughness = 0.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

## Corpo do corvo (frente = -Z): tronco, cabeça, bico e cauda em leque.
static func _body_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := CapsuleMesh.new()
	body.radius = 0.05
	body.height = 0.26
	body.radial_segments = 6
	body.rings = 2
	st.append_from(body, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.12, 0.0)))
	var head := SphereMesh.new()
	head.radius = 0.04
	head.height = 0.08
	head.radial_segments = 6
	head.rings = 3
	st.append_from(head, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, -0.13)))
	var beak := CylinderMesh.new()
	beak.top_radius = 0.0
	beak.bottom_radius = 0.015
	beak.height = 0.06
	beak.radial_segments = 4
	st.append_from(beak, 0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.145, -0.18)))
	var tail := BoxMesh.new()
	tail.size = Vector3(0.09, 0.01, 0.1)
	st.append_from(tail, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.11, 0.17)))
	var m := st.commit()
	m.surface_set_material(0, _mat())
	return m

## Asa: pena larga que afina na ponta (dobradiça no ombro, em x = 0).
static func _wing_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var pts := [Vector3(0, 0, -0.05), Vector3(side * 0.26, 0, -0.01), Vector3(side * 0.3, 0, 0.05),
		Vector3(0, 0, -0.05), Vector3(side * 0.3, 0, 0.05), Vector3(0, 0, 0.07)]
	for v in pts:
		st.add_vertex(v)
	var m := st.commit()
	m.surface_set_material(0, _mat())
	return m
