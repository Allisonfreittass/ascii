## Campo de grama em traços finos (MultiMesh em blocos, com distância de corte).
## Desenhada pelo filtro no modo "passagem": o pixel passa direto, com a paleta.
extends Node3D

const GRASS_SHADER := preload("res://world/props/grass.gdshader")
const TRAIL_SHADER := preload("res://world/props/trail_stamp.gdshader")
## Texels por metro do mapa de pisoteio.
const TRAIL_RES := 6.0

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
## Segundos para a grama pisada se levantar pela metade.
@export var trail_half_life := 7.0
## Segundos para a grama queimada voltar a crescer pela metade.
@export var burn_half_life := 120.0
## Altura do chão em cada ponto (x, z) → y. Devolve < -0.5 para "sem grama
## aqui" (atrás de um paredão). Vazio = chão plano em 0. Com isso a grama do
## campo continua no alto dos platôs e dos paredões (M8).
var height_fn: Callable
## Quem limpa a grama em volta (Aren).
@export var clear_target: Node3D
@export var seed := 11

const DEFAULT_COLORS := [
	Color(0.20, 0.55, 0.50), Color(0.25, 0.62, 0.42), Color(0.45, 0.62, 0.32),
	Color(0.18, 0.46, 0.58), Color(0.30, 0.66, 0.58),
]

## Cores das lâminas (vazio = verdes-azulados padrão).
@export var colors: Array[Color] = []
## Se este campo grava o mapa de pisoteio (só o campo principal; os outros
## leem o mesmo mapa global).
@export var trample := true
## Cores das flores (vazio = branco).
@export var flower_colors: Array[Color] = []
## Fração de lâminas com flor (ponto branco maior na ponta).
@export var flower_ratio := 0.035

const FLOWER := Color(0.86, 0.9, 0.95)

var instance_count := 0
var _burn_frames := 0
var _trail_vp: SubViewport
var _trail_mat: ShaderMaterial

var _built := false

func _ready() -> void:
	if trample:
		_setup_trail()
	if not _built:
		build()

## Monta as lâminas (MultiMesh por bloco). Pode rodar numa thread antes de o
## nó entrar na árvore (streaming de chunks, world/stream/world_streamer.gd).
func build() -> void:
	_built = true
	var palette: Array = colors if not colors.is_empty() else DEFAULT_COLORS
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
			var top_y := 0.0
			var n := int(r.get_area() * density)
			for i in n:
				var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
				if _excluded(p):
					continue
				var gy := 0.0
				if height_fn.is_valid():
					gy = height_fn.call(p)
					if gy < -0.5:
						continue
				top_y = maxf(top_y, gy)
				# eixo Y da instância = lâmina (direção e comprimento)
				var lean := rng.randf_range(-max_lean, max_lean)
				var tilt := rng.randf_range(-max_lean, max_lean) * 0.5
				var up := Vector3(sin(lean), cos(lean), sin(tilt)).normalized() * rng.randf_range(blade_length.x, blade_length.y)
				var b := Basis(Vector3(0.05, 0, 0), up, Vector3(0, 0, 0.05))
				xf.append(Transform3D(b, Vector3(p.x - r.get_center().x, gy, p.y - r.get_center().y)))
				var c: Color
				if rng.randf() < flower_ratio:
					c = (flower_colors[rng.randi() % flower_colors.size()] if not flower_colors.is_empty() else FLOWER) * rng.randf_range(0.8, 1.0)
					c.a = 1.3  # ponto maior
				else:
					c = palette[rng.randi() % palette.size()] * rng.randf_range(0.45, 1.0)
					c.a = 1.0
				cols.append(c)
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
			mmi.custom_aabb = AABB(Vector3(-r.size.x * 0.5 - 1, -0.1, -r.size.y * 0.5 - 1), Vector3(r.size.x + 2, 1.2 + top_y, r.size.y + 2))
			add_child(mmi)

func _excluded(p: Vector2) -> bool:
	for e in exclude:
		if e.has_point(p):
			return true
	return false

func _process(delta: float) -> void:
	if not trample:
		return
	_trail_mat.set_shader_parameter("recover", pow(0.5, delta / trail_half_life))
	_trail_mat.set_shader_parameter("burn_recover", pow(0.5, delta / burn_half_life))
	# o carimbo de queimada vale por um quadro
	if _burn_frames > 0:
		_burn_frames -= 1
		if _burn_frames == 0:
			_trail_mat.set_shader_parameter("burn_radius", 0.0)
	if clear_target:
		var p := clear_target.global_position
		RenderingServer.global_shader_parameter_set("ascii_clear_center", p)
		var v: Vector3 = clear_target.get("velocity") if clear_target.get("velocity") != null else Vector3.ZERO
		_trail_mat.set_shader_parameter("actor", Vector2(p.x, p.z))
		_trail_mat.set_shader_parameter("actor_vel", Vector2(v.x, v.z))

## Queima a grama num círculo (raio do clima). Devolve false se o ponto está
## fora do campo (o raio caiu na água, na pedra...).
func burn(at: Vector3, radius: float) -> bool:
	if not trample or not area.has_point(Vector2(at.x, at.z)):
		return false
	for e in exclude:
		if e.has_point(Vector2(at.x, at.z)):
			return false
	_trail_mat.set_shader_parameter("burn_center", Vector2(at.x, at.z))
	_trail_mat.set_shader_parameter("burn_radius", radius)
	_burn_frames = 2
	return true

## Mapa de pisoteio na GPU: uma SubViewport que lê a própria cópia do quadro
## anterior (copy é filha dela, então é desenhada antes), como a histerese do filtro.
func _setup_trail() -> void:
	var size := Vector2i((area.size * TRAIL_RES).ceil())
	_trail_vp = SubViewport.new()
	_trail_vp.size = size
	_trail_vp.use_hdr_2d = true  # o apagar lento precisa de precisão (8 bits travaria)
	_trail_vp.transparent_bg = true
	_trail_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_trail_vp.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	add_child(_trail_vp)
	var rect := ColorRect.new()
	rect.size = Vector2(size)
	_trail_mat = ShaderMaterial.new()
	_trail_mat.shader = TRAIL_SHADER
	_trail_mat.set_shader_parameter("rect", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	rect.material = _trail_mat
	_trail_vp.add_child(rect)
	var copy := SubViewport.new()
	copy.size = size
	copy.use_hdr_2d = true
	copy.transparent_bg = true
	copy.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_trail_vp.add_child(copy)
	var tr := TextureRect.new()
	tr.texture = _trail_vp.get_texture()
	tr.size = Vector2(size)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	tr.material = cm
	copy.add_child(tr)
	_trail_mat.set_shader_parameter("prev", copy.get_texture())
	RenderingServer.global_shader_parameter_set("ascii_trail", _trail_vp.get_texture())
	RenderingServer.global_shader_parameter_set("ascii_trail_rect", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))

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
