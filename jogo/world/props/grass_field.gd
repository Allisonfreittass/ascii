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
@export var density := 95.0
@export var chunk_size := 8.0
## Blocos além desta distância da câmera não são desenhados.
@export var cut_distance := 42.0
@export var blade_length := Vector2(0.32, 0.72)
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
## Janela do mapa de pisoteio que acompanha Aren (metros; 0 = fixo na área).
## Com ela o rastro existe em qualquer lugar do mundo contínuo, e os campos de
## grama dos chunks (que não gravam) leem o mesmo mapa global.
@export var follow_window := 0.0
var _trail_rect := Rect2()
## Quem limpa a grama em volta (Aren).
@export var clear_target: Node3D
@export var seed := 11

## Verdes saturados (referências: producao/referencias/ref-8.webp, video-contato.jpg):
## a maioria verde-folha, alguns verde-azulados e um verde-amarelado.
## Cores como aparecem na tela (sRGB); o build converte para linear (a lâmina é
## unshaded: sem a conversão, o verde virava menta claro).
const DEFAULT_COLORS := [
	Color(0.16, 0.45, 0.24), Color(0.24, 0.53, 0.28), Color(0.12, 0.39, 0.30),
	Color(0.32, 0.50, 0.22), Color(0.15, 0.46, 0.37), Color(0.10, 0.34, 0.20),
	# verde-azulado apagado (ref-vegetacao-3: o campo à noite)
	Color(0.2, 0.36, 0.34), Color(0.26, 0.42, 0.38),
]

## Cores das lâminas (vazio = verdes-azulados padrão).
@export var colors: Array[Color] = []
## Se este campo grava o mapa de pisoteio (só o campo principal; os outros
## leem o mesmo mapa global).
@export var trample := true
## Cores das flores (vazio = branco).
@export var flower_colors: Array[Color] = []
## Fração de lâminas com flor (ponto branco maior na ponta).
@export var flower_ratio := 0.04

const FLOWER := Color(0.9, 0.93, 0.95)
## Tufos altos e claros (capim seco, verde-amarelado) e canteiros de rosas.
const TALL := [Color(0.62, 0.66, 0.38), Color(0.7, 0.68, 0.42), Color(0.5, 0.6, 0.34)]
const ROSES := [Color(0.85, 0.16, 0.2), Color(0.95, 0.42, 0.5), Color(0.7, 0.1, 0.16)]
## Manchas de vegetação (tufos altos, grama escura, rosas) e poças sem grama.
@export var patches := true
## Sem canteiros de rosas (os Campos de Veyr têm papoulas só perto das covas).
@export var roses := true
## Papoulas: lugares (x, z, raio) onde a grama tem flores vermelhas.
var poppy_spots: Array = []
## Distância extra até uma área sem grama de forma livre (ex.: uma estrada que
## faz curva): Callable(p: Vector2) -> float, < 0 dentro.
var edge_fn: Callable
@export var puddle_gaps := true
## Pétalas: de vez em quando uma flor colorida no meio do orvalho branco.
const PETALS := [Color(0.95, 0.85, 0.45), Color(0.9, 0.42, 0.25), Color(0.75, 0.6, 0.95)]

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
	var palette: Array = colors if not colors.is_empty() else DEFAULT_COLORS.map(func(c): return (c as Color).srgb_to_linear())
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
			var zones := {}
			var n := int(r.get_area() * density)
			for i in n:
				var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
				var edge_d := _edge(p) if not exclude.is_empty() or edge_fn.is_valid() else 99.0
				if edge_d < 0.0:
					continue
				# faixa de transição: mais rala perto da borda
				if edge_d < 1.2 and rng.randf() > 0.25 + 0.75 * (edge_d / 1.2):
					continue
				# manchas de vegetação (referências ref-vegetacao-*.jpg): presas ao
				# mundo, as mesmas em qualquer chunk
				var zone := 0   # 0 comum, 1 tufo alto e claro, 2 baixa e escura, 3 canteiro de rosas
				if patches:
					# o ruído é calculado uma vez por meio metro (cache), mas a
					# célula é escolhida com o ponto sacudido e o limiar varia por
					# lâmina: a borda da mancha sai esfarrapada, sem escadinha
					var jp := p + Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45))
					var key := Vector2i(floori(jp.x * 2.0), floori(jp.y * 2.0))
					var nz3: Vector3 = zones.get(key, Vector3(-1, 0, 0))
					if nz3.x < 0.0:
						nz3 = _zone_noise(Vector2(key) * 0.5)
						zones[key] = nz3
					var jt := rng.randf_range(-0.05, 0.05)
					var zc := 3 if (nz3.y > 0.84 + jt and roses) else (1 if nz3.x > 0.6 + jt else (2 if nz3.x < 0.36 + jt else 0))
					# poças: manchas pequenas sem grama (o chão escuro aparece)
					if puddle_gaps and nz3.z > 0.86 + jt * 0.5:
						zc = -1
					if zc == -1:
						continue
					zone = zc
				var gy := 0.0
				if height_fn.is_valid():
					gy = height_fn.call(p)
					if gy < -0.5:
						continue
				top_y = maxf(top_y, gy)
				# eixo Y da instância = lâmina (direção e comprimento)
				var lean := rng.randf_range(-max_lean, max_lean)
				var tilt := rng.randf_range(-max_lean, max_lean) * 0.5
				var blen := rng.randf_range(blade_length.x, blade_length.y)
				if edge_d < 1.2:
					blen *= 0.55 + 0.45 * (edge_d / 1.2)   # mais baixa na beira
				if zone == 1:
					blen *= 1.9
					lean *= 0.6
				elif zone == 2:
					blen *= 0.65
				var up := Vector3(sin(lean), cos(lean), sin(tilt)).normalized() * blen
				var b := Basis(Vector3(0.05, 0, 0), up, Vector3(0, 0, 0.05))
				xf.append(Transform3D(b, Vector3(p.x - r.get_center().x, gy, p.y - r.get_center().y)))
				var c: Color
				var poppy := false
				for ps in poppy_spots:
					if p.distance_to(Vector2(ps.x, ps.y)) < ps.z * (0.7 + 0.5 * _vn(p * 0.8, 23)):
						poppy = true
						break
				if poppy and rng.randf() < 0.18:
					# papoula: ponto vermelho vivo (o campo de batalha que se recupera)
					c = Color(0.85, 0.1, 0.08).srgb_to_linear() * rng.randf_range(0.8, 1.0)
					c.a = rng.randf_range(1.2, 1.7)
				elif zone == 3 and rng.randf() < 0.22:
					# rosa: ponto vermelho ou rosado grande, no caule verde
					c = (ROSES[rng.randi() % ROSES.size()] as Color).srgb_to_linear() * rng.randf_range(0.8, 1.0)
					c.a = rng.randf_range(1.1, 1.6)
				elif zone == 1:
					c = (TALL[rng.randi() % TALL.size()] as Color).srgb_to_linear() * rng.randf_range(0.7, 1.0)
					c.a = 0.9 if rng.randf() < 0.25 else 0.0   # sementes na ponta
				elif rng.randf() < flower_ratio:
					# orvalho e flores: só estas têm ponto na ponta
					if not flower_colors.is_empty():
						c = flower_colors[rng.randi() % flower_colors.size()]
					elif rng.randf() < 0.18:
						c = (PETALS[rng.randi() % PETALS.size()] as Color).srgb_to_linear()
					else:
						c = FLOWER
					c *= rng.randf_range(0.75, 1.0)
					c.a = rng.randf_range(0.8, 1.3)
				else:
					# lâmina comum: só o traço, sem ponto (senão o campo vira alfinetes)
					c = palette[rng.randi() % palette.size()] * rng.randf_range(0.5, 1.0)
					if zone == 2:
						c *= 0.55
					c.a = 0.0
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

## Ruído das manchas num ponto: (capim alto/baixo, rosas, poças). As
## coordenadas são giradas e entortadas por outro ruído, para as manchas não
## seguirem os eixos x/z (ruído de valor puro deixa as manchas quadradas).
static func _zone_noise(cp: Vector2) -> Vector3:
	var q := cp.rotated(0.61)
	q += Vector2(_vn(cp * 0.045 + Vector2(3.0, 7.0), 41) - 0.5, _vn(cp * 0.045 + Vector2(19.0, 2.0), 43) - 0.5) * 14.0
	var pt := _vn(q * 0.11, 3) * 0.75 + _vn(q * 0.33, 4) * 0.25
	var pr := _vn(q.rotated(0.9) * 0.07 + Vector2(40.0, 13.0), 9)
	var pg := _vn(q.rotated(-0.7) * 0.19 + Vector2(7.0, 91.0), 5)
	return Vector3(pt, pr, pg)

## Ruído de valor preso ao mundo (puro: roda em qualquer thread).
static func _h(ix: int, iz: int, sd: int) -> float:
	var n := (ix * 374761393 + iz * 668265263 + sd * 982451653) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n & 0xffff) / 65535.0

static func _vn(q: Vector2, sd: int) -> float:
	var i := Vector2i(floori(q.x), floori(q.y))
	var f := q - Vector2(i)
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	var a := lerpf(_h(i.x, i.y, sd), _h(i.x + 1, i.y, sd), f.x)
	var b := lerpf(_h(i.x, i.y + 1, sd), _h(i.x + 1, i.y + 1, sd), f.x)
	return lerpf(a, b, f.y)

## Borda irregular nas áreas sem grama (pedido do usuário: "parece que a grama
## segue uma parede invisível"): a linha da borda ondula por ruído (até ~0,9 m
## para dentro ou para fora), e perto dela a grama fica mais rala e mais baixa.
## Devolve true se o ponto fica sem grama.
func _excluded(p: Vector2) -> bool:
	return _edge(p) < 0.0

## Distância (com a borda ondulada) até a área sem grama mais próxima: < 0
## dentro dela; até ~1,2 m é a faixa de transição.
func _edge(p: Vector2) -> float:
	var best := 99.0
	for e in exclude:
		var r: Rect2 = e
		var dx := maxf(r.position.x - p.x, p.x - r.end.x)
		var dz := maxf(r.position.y - p.y, p.y - r.end.y)
		var d := maxf(dx, dz) if (dx > 0.0 or dz > 0.0) else maxf(dx, dz)
		if dx > 0.0 and dz > 0.0:
			d = Vector2(dx, dz).length()
		best = minf(best, d)
	if edge_fn.is_valid():
		best = minf(best, edge_fn.call(p))
	if best > 2.5:
		return best
	# ondulação: grande (forma da borda) + pequena (tufos)
	var wob := (_vn(p * 0.45, 17) - 0.5) * 1.6 + (_vn(p * 2.3, 19) - 0.5) * 0.5 + 0.55   # a grama invade a beira
	return best + wob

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
	# a janela anda com Aren (passos de 4 m quando ele se afasta 10 m do centro)
	var prev := _trail_rect
	if follow_window > 0.0 and clear_target:
		var c := Vector2(clear_target.global_position.x, clear_target.global_position.z)
		if c.distance_to(_trail_rect.get_center()) > 10.0:
			var nc := (c / 4.0).round() * 4.0
			_trail_rect = Rect2(nc - Vector2.ONE * follow_window * 0.5, Vector2.ONE * follow_window)
			_trail_mat.set_shader_parameter("rect", Vector4(_trail_rect.position.x, _trail_rect.position.y, _trail_rect.size.x, _trail_rect.size.y))
			RenderingServer.global_shader_parameter_set("ascii_trail_rect", Vector4(_trail_rect.position.x, _trail_rect.position.y, _trail_rect.size.x, _trail_rect.size.y))
	_trail_mat.set_shader_parameter("prev_rect", Vector4(prev.position.x, prev.position.y, prev.size.x, prev.size.y))
	if clear_target:
		var p := clear_target.global_position
		RenderingServer.global_shader_parameter_set("ascii_clear_center", p)
		var v: Vector3 = clear_target.get("velocity") if clear_target.get("velocity") != null else Vector3.ZERO
		_trail_mat.set_shader_parameter("actor", Vector2(p.x, p.z))
		_trail_mat.set_shader_parameter("actor_vel", Vector2(v.x, v.z))

## Queima a grama num círculo (raio do clima). Devolve false se o ponto está
## fora do campo (o raio caiu na água, na pedra...).
func burn(at: Vector3, radius: float) -> bool:
	if not trample or not (area.has_point(Vector2(at.x, at.z)) or (follow_window > 0.0 and _trail_rect.has_point(Vector2(at.x, at.z)))):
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
	_trail_rect = area if follow_window <= 0.0 else Rect2(area.get_center() - Vector2.ONE * follow_window * 0.5, Vector2.ONE * follow_window)
	var size := Vector2i((_trail_rect.size * TRAIL_RES).ceil())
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
	_trail_mat.set_shader_parameter("rect", Vector4(_trail_rect.position.x, _trail_rect.position.y, _trail_rect.size.x, _trail_rect.size.y))
	_trail_mat.set_shader_parameter("prev_rect", Vector4(_trail_rect.position.x, _trail_rect.position.y, _trail_rect.size.x, _trail_rect.size.y))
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
	RenderingServer.global_shader_parameter_set("ascii_trail_rect", Vector4(_trail_rect.position.x, _trail_rect.position.y, _trail_rect.size.x, _trail_rect.size.y))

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
