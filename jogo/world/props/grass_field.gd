## Campo de grama em traços finos (MultiMesh em blocos, com distância de corte).
## Desenhada pelo filtro no modo "passagem": o pixel passa direto, com a paleta.
extends Node3D

const GRASS_SHADER := preload("res://world/props/grass.gdshader")

## Área coberta, em x/z.
@export var area := Rect2(-40, 7.5, 80, 29)
## Retângulos (x/z) sem grama: caminhos, base da ponte.
@export var exclude: Array[Rect2] = []
## Lâminas por metro quadrado.
@export var density := 26.0
@export var chunk_size := 8.0
## Blocos além desta distância da câmera não são desenhados.
@export var cut_distance := 42.0
@export var blade_length := Vector2(0.28, 0.62)
## Inclinação máxima em radianos.
@export var max_lean := 0.55
## Quem limpa a grama em volta (Aren).
@export var clear_target: Node3D
@export var seed := 11

const COLORS := [
	Color(0.20, 0.55, 0.50), Color(0.25, 0.62, 0.42), Color(0.45, 0.62, 0.32),
	Color(0.18, 0.46, 0.58), Color(0.30, 0.66, 0.58),
]

var instance_count := 0

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mesh := _blade_mesh()
	var smat := ShaderMaterial.new()
	smat.shader = GRASS_SHADER
	var nx := ceili(area.size.x / chunk_size)
	var nz := ceili(area.size.y / chunk_size)
	for cz in nz:
		for cx in nx:
			var r := Rect2(area.position + Vector2(cx, cz) * chunk_size, Vector2.ONE * chunk_size).intersection(area)
			var xf: Array[Transform3D] = []
			var cols: Array[Color] = []
			var n := int(r.get_area() * density)
			for i in n:
				var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
				if _excluded(p):
					continue
				# eixo Y da instância = lâmina (direção e comprimento)
				var lean := rng.randf_range(-max_lean, max_lean)
				var tilt := rng.randf_range(-max_lean, max_lean) * 0.5
				var up := Vector3(sin(lean), cos(lean), sin(tilt)).normalized() * rng.randf_range(blade_length.x, blade_length.y)
				var b := Basis(Vector3(0.05, 0, 0), up, Vector3(0, 0, 0.05))
				xf.append(Transform3D(b, Vector3(p.x - r.get_center().x, 0.0, p.y - r.get_center().y)))
				var c: Color = COLORS[rng.randi() % COLORS.size()]
				cols.append(c * rng.randf_range(0.45, 1.0))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = mesh
			mm.instance_count = xf.size()
			for i in xf.size():
				mm.set_instance_transform(i, xf[i])
				mm.set_instance_custom_data(i, cols[i])
			instance_count += xf.size()
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = smat
			mmi.position = Vector3(r.get_center().x, 0.0, r.get_center().y)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = cut_distance
			mmi.set_meta("ascii_no_twin", true)
			mmi.custom_aabb = AABB(Vector3(-r.size.x * 0.5 - 1, -0.1, -r.size.y * 0.5 - 1), Vector3(r.size.x + 2, 1.2, r.size.y + 2))
			add_child(mmi)

func _excluded(p: Vector2) -> bool:
	for e in exclude:
		if e.has_point(p):
			return true
	return false

func _process(_delta: float) -> void:
	if clear_target:
		RenderingServer.global_shader_parameter_set("ascii_clear_center", clear_target.global_position)

## Traço (4 vértices) + ponto na ponta (4 vértices). UV = (lado, altura) do traço;
## UV2 = canto do ponto. As posições só servem para o AABB e o passe de ID.
func _blade_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for t in [0.0, 1.0]:
		for side in [-1.0, 1.0]:
			v.append(Vector3(side * 0.01, t, 0))
			uv.append(Vector2(side, t))
			uv2.append(Vector2.ZERO)
	idx.append_array([0, 1, 2, 1, 3, 2])
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		v.append(Vector3(c.x * 0.02, 1.0 + c.y * 0.02, 0))
		uv.append(Vector2(0, 1))
		uv2.append(c)
	idx.append_array([4, 5, 6, 5, 7, 6])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
