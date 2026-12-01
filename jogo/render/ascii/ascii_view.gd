## Filtro ASCII da tela inteira.
## Renderiza a cena 3D em SubViewports (cor, ID de material, reflexo planar e
## estado da histerese) e desenha o resultado como caracteres, com um modo de
## desenho por material configurado em materials.tres. Ver tecnico/render-ascii.md.
class_name AsciiView
extends Control

const ID_LAYER := 20
## Camada do raio-x: gêmeos de ID só dos personagens, sem nada na frente.
const XRAY_LAYER := 19
## Camadas visuais do reflexo (render-ascii.md §7).
const LAYER_MUNDO := 1
const LAYER_LUZ_DESCONHECIDA := 2
const LAYER_SO_REFLEXO := 3
const LAYER_SEM_REFLEXO := 4
const ID_SHADER := preload("res://render/ascii/id_pass.gdshader")
const SCREEN_SHADER := preload("res://render/ascii/ascii_screen.gdshader")
const STATE_SHADER := preload("res://render/ascii/ascii_state.gdshader")
const MaterialSet := preload("res://render/ascii/ascii_material_set.gd")

## Nó que define posição e projeção da câmera (CameraRig).
@export var rig: Node3D
## Raiz da cena 3D: todos os MeshInstance3D abaixo dela ganham gêmeo de ID.
@export var world_root: Node3D
@export var materials: Resource = preload("res://render/ascii/materials.tres")
@export var cell_px := Vector2(8, 14)
## Resolução do passe de cor (e de ID) em relação à tela. A grama em traços
## finos precisa de 1.0; 0.75 alivia GPUs fracas.
@export_range(0.25, 1.0) var color_scale := 1.0
@export var msaa := Viewport.MSAA_2X
## Resolução do passe de ID em relação ao passe de cor.
@export_range(0.25, 1.0) var id_scale := 0.5
## Resolução do reflexo em relação ao passe de cor, e a cada quantos quadros
## ele é renderizado (é um 3D inteiro: o passe mais caro depois da cena).
@export_range(0.125, 1.0) var refl_scale := 0.25
@export_range(1, 4) var refl_every := 2
## Raio (m) em volta de cada personagem onde o halo e o brilho são testados.
@export var halo_radius := 1.6
## Altura do plano da água (reflexo planar).
@export var water_height := -0.6

var world_vp: SubViewport
var id_vp: SubViewport
var refl_vp: SubViewport
var xray_vp: SubViewport
var cam_xray: Camera3D
var state_vp: SubViewport
var copy_vp: SubViewport
var cam: Camera3D
var cam_id: Camera3D
var cam_refl: Camera3D
var screen: ColorRect
var mat: ShaderMaterial
var state_mat: ShaderMaterial
var ascii_on := true
var region := 0
var _palette_count := 1
var _vision_target := 0.0
var _glitch := 0.0
var _vision := 0.0
var _dither := false
var _id_mat: ShaderMaterial
var _last_cell := Vector2i.ZERO
var _perf_label: Label

func _ready() -> void:
	add_to_group("ascii_view")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_id_mat = ShaderMaterial.new()
	_id_mat.shader = ID_SHADER

	# cor: tudo menos o passe de ID e o que só existe no reflexo
	world_vp = _make_vp(false)
	world_vp.msaa_3d = msaa
	cam = _make_cam(world_vp, _mask_all_except([ID_LAYER, XRAY_LAYER, LAYER_SO_REFLEXO]))

	# ID de material + profundidade
	id_vp = _make_vp(true)
	cam_id = _make_cam(id_vp, 1 << (ID_LAYER - 1))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam_id.environment = env

	# raio-x: só os personagens, para desenhá-los quando algo os cobre
	xray_vp = _make_vp(true)
	cam_xray = _make_cam(xray_vp, 1 << (XRAY_LAYER - 1))
	cam_xray.environment = env

	# reflexo planar: câmera espelhada no plano da água
	refl_vp = _make_vp(false)
	cam_refl = _make_cam(refl_vp, _mask_all_except([ID_LAYER, XRAY_LAYER, LAYER_LUZ_DESCONHECIDA, LAYER_SEM_REFLEXO]))

	# histerese: state_vp lê copy_vp (o estado do quadro anterior). copy_vp é
	# filha de state_vp, então é desenhada antes dela em todo quadro.
	state_vp = _make_vp(true)
	state_vp.transparent_bg = true
	state_vp.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	var state_rect := ColorRect.new()
	state_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	state_mat = ShaderMaterial.new()
	state_mat.shader = STATE_SHADER
	state_rect.material = state_mat
	state_vp.add_child(state_rect)
	copy_vp = _make_vp(true, state_vp)
	copy_vp.transparent_bg = true
	var copy_rect := TextureRect.new()
	copy_rect.texture = state_vp.get_texture()
	copy_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	copy_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	copy_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# o alfa do estado guarda dado (cor azul da célula): copiar sem misturar
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	copy_rect.material = cm
	copy_vp.add_child(copy_rect)
	state_mat.set_shader_parameter("prev_state", copy_vp.get_texture())

	screen = ColorRect.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = SCREEN_SHADER
	mat.set_shader_parameter("glyph_atlas", load("res://render/ascii/glyph_atlas.png"))
	mat.set_shader_parameter("state_tex", state_vp.get_texture())
	screen.material = mat
	add_child(screen)

	region = materials.region
	_apply_materials()

	_perf_label = Label.new()
	_perf_label.position = Vector2(8, 8)
	_perf_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	_perf_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_perf_label.add_theme_constant_override("outline_size", 4)
	_perf_label.visible = false
	add_child(_perf_label)
	for vp in [world_vp, id_vp, refl_vp, state_vp, get_viewport()]:
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)

	get_viewport().size_changed.connect(_resize)
	_resize()
	apply_style()
	if world_root:
		_make_id_twins(world_root, 2)
	_setup_reflection_env.call_deferred()

## A câmera do reflexo fica abaixo da água: com névoa de altura, só enxergaria
## névoa. Ela usa uma cópia do ambiente sem névoa.
func _setup_reflection_env() -> void:
	var env: Environment = world_vp.find_world_3d().environment
	if env:
		var e := env.duplicate() as Environment
		e.fog_enabled = false
		e.volumetric_fog_enabled = false
		cam_refl.environment = e

func _make_vp(hdr: bool, parent: Node = self) -> SubViewport:
	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.use_hdr_2d = hdr
	parent.add_child(vp)
	return vp

func _make_cam(vp: SubViewport, mask: int) -> Camera3D:
	var c := Camera3D.new()
	c.cull_mask = mask
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(c)
	return c

func _mask_all_except(layers: Array) -> int:
	var m := 0xFFFFF
	for l in layers:
		m &= ~(1 << (l - 1))
	return m

# ---------- materiais, rampas e paletas (materials.tres → uniforms do shader)
func _apply_materials() -> void:
	var f := FileAccess.open("res://render/ascii/glyphs.json", FileAccess.READ)
	var info: Dictionary = JSON.parse_string(f.get_as_text())
	var glyphs: String = info.glyphs
	var grid := Vector2i(int(info.cols), int(info.rows))
	var e: Dictionary = info.edges
	for s in [mat]:
		s.set_shader_parameter("atlas_grid", Vector2(grid))
		s.set_shader_parameter("glyph_vbar", int(e["|"]))
		s.set_shader_parameter("glyph_hbar", int(e["_"]))
		s.set_shader_parameter("glyph_slash", int(e["/"]))
		s.set_shader_parameter("glyph_bslash", int(e["\\"]))
		s.set_shader_parameter("glyph_star", int(info.star))

	var ink := _measure_ink(grid)
	var lut := Image.create(16, MaterialSet.MAX_MATERIALS, false, Image.FORMAT_R8)
	var ms := PackedVector4Array()
	var expo := PackedVector4Array()
	var tint := PackedVector4Array()
	var col := PackedVector4Array()
	var glow := PackedVector4Array()
	for id in MaterialSet.MAX_MATERIALS:
		var d: Resource = materials.get_def(id)
		ms.append(Vector4(d.mode, d.cell_scale(), 1.0 if d.edges else 0.0, 1.0 if d.halo else 0.0))
		expo.append(Vector4(d.black, d.white, d.gamma, d.min_value))
		tint.append(Vector4(d.tint.r, d.tint.g, d.tint.b, d.tint_strength))
		col.append(Vector4(d.gain, d.palette_strength, 1.0 if d.reflective else 0.0, d.reflect_height - water_height))
		glow.append(Vector4(d.glow.r, d.glow.g, d.glow.b, d.mirror))
		# rampa: espaço primeiro, depois os glifos ordenados pela tinta medida
		var chars: Array = []
		for ch in d.ramp:
			if ch != " " and glyphs.find(ch) >= 0 and not chars.has(ch):
				chars.append(ch)
		chars.sort_custom(func(x, y): return ink[glyphs.find(x)] < ink[glyphs.find(y)])
		chars.push_front(" ")
		for s in 16:
			var ch: String = chars[mini(chars.size() - 1, int(float(s) / 16.0 * chars.size()))]
			lut.set_pixel(s, id, Color(glyphs.find(ch) / 255.0, 0, 0))
	for s in [mat, state_mat]:
		s.set_shader_parameter("mat_ms", ms)
		s.set_shader_parameter("mat_expo", expo)
		s.set_shader_parameter("mat_tint", tint)
		s.set_shader_parameter("mat_col", col)
		s.set_shader_parameter("mat_glow", glow)
	mat.set_shader_parameter("ramp_lut", ImageTexture.create_from_image(lut))

	# paletas por região: uma linha de LUT por gradiente
	var pals: Array = materials.palettes
	_palette_count = maxi(1, pals.size())
	# uma linha a mais no fim: a paleta dinâmica (mistura por hora e clima)
	_pal_img = Image.create(256, _palette_count + 1, false, Image.FORMAT_RGB8)
	for r in pals.size():
		for x in 256:
			_pal_img.set_pixel(x, r, (pals[r] as Gradient).sample(x / 255.0))
	_pal_tex = ImageTexture.create_from_image(_pal_img)
	mat.set_shader_parameter("palette_lut", _pal_tex)
	mat.set_shader_parameter("palette_rows", float(_palette_count + 1))
	_set_region(region)

## Tinta de cada glifo medida no próprio atlas (a técnica da ascii-magic-art,
## que ordena as rampas pela cobertura real de cada caractere na fonte).
func _measure_ink(grid: Vector2i) -> PackedFloat32Array:
	var img: Image = (load("res://render/ascii/glyph_atlas.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var cw := img.get_width() / grid.x
	var ch := img.get_height() / grid.y
	var out := PackedFloat32Array()
	for i in grid.x * grid.y:
		var ox := (i % grid.x) * cw
		var oy := (i / grid.x) * ch
		var acc := 0.0
		for y in range(0, ch, 2):
			for x in range(0, cw, 2):
				acc += img.get_pixel(ox + x, oy + y).r
		out.append(acc)
	return out

var _pal_img: Image
var _pal_tex: ImageTexture
var _dynamic := false
var _override := false

## Paleta dinâmica: mistura as paletas de materials.tres pelos pesos
## (índice → peso). Usada pelo ciclo do dia e pelo clima (sky_cycle.gd).
func set_palette_weights(weights: Dictionary) -> void:
	var pals: Array = materials.palettes
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	if total <= 0.0:
		return
	var row := _palette_count
	for x in 256:
		var c := Color(0, 0, 0)
		for k in weights:
			var i := int(k)
			if i < pals.size():
				c += (pals[i] as Gradient).sample(x / 255.0) * (float(weights[k]) / total)
		_pal_img.set_pixel(x, row, c)
	_pal_tex.update(_pal_img)
	_dynamic = true
	if not _override:
		mat.set_shader_parameter("palette_row", float(row))
		var bg := _pal_img.get_pixel(0, row)
		mat.set_shader_parameter("background", Vector3(bg.r, bg.g, bg.b))

## Clarão do raio (0..1), somado à tela inteira pelo filtro.
func set_flash(v: float) -> void:
	mat.set_shader_parameter("flash", v)

func _set_region(r: int) -> void:
	region = posmod(r, _palette_count)
	mat.set_shader_parameter("palette_row", float(region))
	var pals: Array = materials.palettes
	if region < pals.size():
		var bg: Color = (pals[region] as Gradient).sample(0.0)
		mat.set_shader_parameter("background", Vector3(bg.r, bg.g, bg.b))

func region_name() -> String:
	if _dynamic and not _override:
		return "paleta dinâmica"
	var n: PackedStringArray = materials.palette_names
	return n[region] if region < n.size() else str(region)

## Tamanhos de célula da configuração (Profile.config.celula): grande é o do M1.
const CELULAS := [Vector2(8, 14), Vector2(6, 10), Vector2(5, 8)]

## Intensidade do ASCII e tamanho da célula, da configuração do jogador.
## Testes e capturas (--ascii=N, --celula=N) podem forçar.
func apply_style() -> void:
	var amount: float = float(Profile.config.get("ascii", 0.3))
	var ci: int = int(Profile.config.get("celula", 1))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ascii="):
			amount = float(a.substr(8))
		elif a.begins_with("--celula="):
			ci = int(a.substr(9))
	mat.set_shader_parameter("ascii_amount", clampf(amount, 0.0, 1.0))
	var c: Vector2 = CELULAS[clampi(ci, 0, CELULAS.size() - 1)]
	if c != cell_px:
		cell_px = c
		_resize()

func _resize() -> void:
	var s := get_viewport().get_visible_rect().size
	world_vp.size = Vector2i(s * color_scale)
	id_vp.size = Vector2i(s * color_scale * id_scale)
	xray_vp.size = id_vp.size
	refl_vp.size = Vector2i(s * color_scale * refl_scale)
	var grid := (s / cell_px).ceil()
	state_vp.size = Vector2i(grid)
	copy_vp.size = Vector2i(grid)
	for m in [mat, state_mat]:
		m.set_shader_parameter("screen_px", s)
		m.set_shader_parameter("cell_px", cell_px)
		m.set_shader_parameter("grid", grid)
		m.set_shader_parameter("world_tex", world_vp.get_texture())
		m.set_shader_parameter("id_tex", id_vp.get_texture())
		m.set_shader_parameter("refl_tex", refl_vp.get_texture())
	mat.set_shader_parameter("xray_tex", xray_vp.get_texture())
	if rig:
		rig.screen_px = s
		rig.cell_px = cell_px

## Cria, para cada malha, um gêmeo na camada de ID com o material do pai.
## O material vem do metadado "ascii_material" do nó ou do ancestral mais próximo.
## Nós com o metadado "ascii_no_twin" (a grama) ficam de fora: o chão embaixo
## deles já dá o ID.
## Gêmeo de malha com esqueleto (corpo de verdade): usa a mesma pele e o mesmo
## esqueleto, senão fica parado na pose de repouso.
static func _follow_skin(src: MeshInstance3D, twin: MeshInstance3D) -> void:
	if src.skin == null or src.skeleton.is_empty():
		return
	twin.skin = src.skin
	twin.skeleton = NodePath("../" + String(src.skeleton))

func _make_id_twins(node: Node, inherited: int) -> void:
	var m := inherited
	if node.has_meta("ascii_material"):
		m = int(node.get_meta("ascii_material"))
	if node.has_meta("ascii_no_twin"):
		return
	if (node is MeshInstance3D or node is MultiMeshInstance3D) and not node.has_meta("ascii_twin"):
		var src := node as GeometryInstance3D
		var twin: GeometryInstance3D
		if src is MeshInstance3D:
			twin = MeshInstance3D.new()
			twin.mesh = src.mesh
			_follow_skin(src as MeshInstance3D, twin as MeshInstance3D)
		else:
			twin = MultiMeshInstance3D.new()
			twin.multimesh = src.multimesh
		twin.set_meta("ascii_twin", true)
		twin.layers = 1 << (ID_LAYER - 1)
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		twin.material_override = _id_mat
		src.add_child(twin)
		twin.set_instance_shader_parameter("material_id", m)
		# personagens ganham um segundo gêmeo na camada do raio-x
		if materials.get_def(m).halo and src is MeshInstance3D:
			var xr := MeshInstance3D.new()
			xr.mesh = (src as MeshInstance3D).mesh
			_follow_skin(src as MeshInstance3D, xr)
			xr.set_meta("ascii_twin", true)
			xr.layers = 1 << (XRAY_LAYER - 1)
			xr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			xr.material_override = _id_mat
			src.add_child(xr)
			xr.set_instance_shader_parameter("material_id", m)
		if src.has_meta("ascii_sway"):
			twin.set_instance_shader_parameter("sway_amount", float(src.get_meta("ascii_sway")))
	for child in node.get_children():
		if not child.has_meta("ascii_twin"):
			_make_id_twins(child, m)

## Troca o material ASCII de um nó em tempo de jogo (ex.: baú aberto deixa de
## ser "interativo"): atualiza o metadado e os gêmeos de ID abaixo dele.
static func set_ascii_material(node: Node, id: int) -> void:
	node.set_meta("ascii_material", id)
	_retint_twins(node, id)

static func _retint_twins(node: Node, id: int) -> void:
	for c in node.get_children():
		if c.has_meta("ascii_twin"):
			(c as GeometryInstance3D).set_instance_shader_parameter("material_id", id)
		elif not c.has_meta("ascii_material"):
			_retint_twins(c, id)

func _process(delta: float) -> void:
	if rig:
		for c in [cam, cam_id, cam_refl, cam_xray]:
			c.size = rig.size
			c.near = rig.near
			c.far = rig.far
		cam.global_transform = rig.global_transform
		cam_id.global_transform = rig.global_transform
		cam_xray.global_transform = rig.global_transform
		cam_refl.global_transform = _mirrored(rig.global_transform)
		# passo da câmera em células: a histerese lê o estado anterior deslocado
		var cc: Vector2i = rig.cell_coord
		var d := cc - _last_cell
		_last_cell = cc
		state_mat.set_shader_parameter("shift", Vector2(d.x, -d.y))
		mat.set_shader_parameter("cam_cell", Vector2(cc))
		# diferença de altura do plano refletor → deslocamento em uv (poças)
		var rk: float = 2.0 * cos(deg_to_rad(rig.pitch_deg)) / rig.size
		mat.set_shader_parameter("refl_k", rk)
		state_mat.set_shader_parameter("refl_k", rk)
		state_mat.set_shader_parameter("cam_cell", Vector2(cc))
		RenderingServer.global_shader_parameter_set("ascii_px_world", rig.size / maxf(world_vp.size.y, 1.0))
	_update_lights()
	_update_halo_boxes()
	if refl_every > 1:
		refl_vp.render_target_update_mode = SubViewport.UPDATE_ONCE if Engine.get_process_frames() % refl_every == 0 else SubViewport.UPDATE_DISABLED
	# transição do modo de visão com glitch
	if absf(_vision - _vision_target) > 0.001:
		_vision = move_toward(_vision, _vision_target, delta * 2.5)
		_glitch = 1.0
	_glitch = move_toward(_glitch, 0.0, delta * 2.0)
	mat.set_shader_parameter("vision_mode", _vision)
	mat.set_shader_parameter("glitch", _glitch)
	if _perf_label.visible:
		_perf_label.text = perf_text()

func _mirrored(t: Transform3D) -> Transform3D:
	var p := t.origin
	p.y = 2.0 * water_height - p.y
	var fwd := -t.basis.z
	fwd.y = -fwd.y
	var up := t.basis.y
	up.y = -up.y
	return Transform3D(Basis.looking_at(fwd, up), p)

func _screen_cell(c: Camera3D, vp: SubViewport, p: Vector3, flip_x: bool) -> Vector2:
	var uv := c.unproject_position(p) / Vector2(vp.size)
	if flip_x:
		uv.x = 1.0 - uv.x
	var scr := get_viewport().get_visible_rect().size
	return (uv * scr / cell_px).floor()

func _update_lights() -> void:
	var cells := PackedVector2Array()
	var refl := PackedVector2Array()
	var depths := PackedFloat32Array()
	var far_dist := 120.0
	for n in get_tree().get_nodes_in_group("luz_habitada"):
		if cells.size() >= 8:
			break
		var p: Vector3 = (n as Node3D).global_position
		if cam.is_position_behind(p):
			continue
		cells.append(_screen_cell(cam, world_vp, p, false))
		depths.append(clampf(-(cam.global_transform.affine_inverse() * p).z / far_dist, 0.0, 1.0))
		# só luzes conhecidas (camada mundo) aparecem no reflexo
		var known: bool = n.get("known") if n.get("known") != null else true
		refl.append(_screen_cell(cam_refl, refl_vp, p, true) if known else Vector2(-99, -99))
	var count := cells.size()
	while cells.size() < 8:
		cells.append(Vector2(-99, -99))
		refl.append(Vector2(-99, -99))
		depths.append(0.0)
	mat.set_shader_parameter("light_cells", cells)
	mat.set_shader_parameter("refl_cells", refl)
	mat.set_shader_parameter("light_depth", depths)
	mat.set_shader_parameter("light_count", count)

## Retângulos de tela em volta dos personagens (grupo "ascii_halo"): o shader
## só procura halo e brilho dentro deles, em vez de em toda a tela.
func _update_halo_boxes() -> void:
	var boxes := PackedVector4Array()
	var vs := Vector2(world_vp.size)
	var r := Vector2(halo_radius / (rig.size * vs.x / vs.y), halo_radius / rig.size) if rig else Vector2(0.1, 0.1)
	# o jogador primeiro; depois o que estiver na tela, até 8
	var nodes := get_tree().get_nodes_in_group("ascii_halo")
	nodes.sort_custom(func(a, b): return a.is_in_group("jogador") and not b.is_in_group("jogador"))
	for n in nodes:
		if boxes.size() >= 8:
			break
		var p: Vector3 = (n as Node3D).global_position
		if cam.is_position_behind(p):
			continue
		var c := cam.unproject_position(p) / vs
		if c.x < -r.x or c.y < -r.y or c.x > 1.0 + r.x or c.y > 1.0 + r.y:
			continue
		boxes.append(Vector4(c.x - r.x, c.y - r.y, c.x + r.x, c.y + r.y))
	var count := boxes.size()
	while boxes.size() < 8:
		boxes.append(Vector4(-1, -1, -1, -1))
	mat.set_shader_parameter("halo_boxes", boxes)
	mat.set_shader_parameter("halo_count", count)

## Tempo de GPU (ms) do filtro e da cena, para conferir o orçamento (§10).
func perf_ms() -> Dictionary:
	var g := func(vp: Viewport) -> float:
		return RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	return {
		"fps": Engine.get_frames_per_second(),
		"filtro": g.call(get_viewport()) + g.call(state_vp),
		"cena": g.call(world_vp),
		"id": g.call(id_vp),
		"reflexo": g.call(refl_vp),
	}

func perf_text() -> String:
	var p := perf_ms()
	return "%d fps | filtro %.2f ms | cena %.2f | id %.2f | reflexo %.2f | %s%s" % [
		p.fps, p.filtro, p.cena, p.id, p.reflexo, region_name(), " | dither" if _dither else ""]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F9:
				ascii_on = not ascii_on
				screen.visible = ascii_on
				if not ascii_on:
					# depuração: mostra a imagem 3D crua
					var tr := TextureRect.new()
					tr.name = "Raw"
					tr.texture = world_vp.get_texture()
					tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
					tr.stretch_mode = TextureRect.STRETCH_SCALE
					tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					add_child(tr)
				elif has_node("Raw"):
					get_node("Raw").queue_free()
			KEY_V:
				_vision_target = 1.0 - _vision_target
			KEY_B:
				_dither = not _dither
				mat.set_shader_parameter("dither_mode", _dither)
			KEY_P:
				# P: força uma paleta fixa por vez; depois da última volta à dinâmica
				if not _override:
					_override = true
					_set_region(0)
				elif region < _palette_count - 1:
					_set_region(region + 1)
				else:
					_override = false
					mat.set_shader_parameter("palette_row", float(_palette_count))
					var bg := _pal_img.get_pixel(0, _palette_count)
					mat.set_shader_parameter("background", Vector3(bg.r, bg.g, bg.b))
			KEY_F3:
				_perf_label.visible = not _perf_label.visible
