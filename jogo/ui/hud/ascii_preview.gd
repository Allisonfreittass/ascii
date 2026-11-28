## Prévia do personagem em ASCII ao vivo (janela do inventário, como a tela de
## armadura da referência). Uma câmera própria vê só a camada do personagem
## (camada 5) em volta de Aren; o shader converte em glifos coloridos.
## Botão direito arrasta para girar; a roda aproxima.
extends Control

const SHADER := preload("res://ui/hud/ascii_preview.gdshader")
const LAYER_PERSONAGEM := 5

var yaw := 0.4
var zoom := 2.7
var _vp: SubViewport
var _cam: Camera3D
var _light: DirectionalLight3D
var _rect: TextureRect
var _drag := false

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.size = Vector2i(600, 600)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.cull_mask = 1 << (LAYER_PERSONAGEM - 1)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.62)
	env.ambient_light_energy = 0.7
	_cam.environment = env
	_vp.add_child(_cam)
	_rect = TextureRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.texture = _vp.get_texture()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("src", _vp.get_texture())
	m.set_shader_parameter("glyph_atlas", load("res://render/ascii/glyph_atlas.png"))
	_rect.material = m
	add_child(_rect)
	resized.connect(_on_resize)
	_on_resize()
	_setup_ramp.call_deferred()

func _setup_ramp() -> void:
	var view := get_tree().get_first_node_in_group("ascii_view")
	var f := FileAccess.open("res://render/ascii/glyphs.json", FileAccess.READ)
	var info: Dictionary = JSON.parse_string(f.get_as_text())
	var glyphs: String = info.glyphs
	var chars := [".", ":", "-", "=", "+", "*", "x", "o", "%", "#", "@", "&"]
	if view:
		var ink: PackedFloat32Array = view._measure_ink(Vector2i(int(info.cols), int(info.rows)))
		chars.sort_custom(func(a, b): return ink[glyphs.find(a)] < ink[glyphs.find(b)])
	var ramp := PackedInt32Array()
	for ch in chars:
		ramp.append(maxi(glyphs.find(ch), 0))
	var m := _rect.material as ShaderMaterial
	m.set_shader_parameter("ramp", ramp)
	m.set_shader_parameter("ramp_len", ramp.size())
	m.set_shader_parameter("atlas_grid", Vector2(int(info.cols), int(info.rows)))

func _on_resize() -> void:
	if size.x < 4 or size.y < 4:
		return
	_vp.size = Vector2i(size)
	(_rect.material as ShaderMaterial).set_shader_parameter("size_px", size)

## Liga e desliga a renderização (só enquanto a janela está aberta).
func set_active(on: bool) -> void:
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if on and _light == null:
		_light = DirectionalLight3D.new()
		_light.light_cull_mask = 1 << (LAYER_PERSONAGEM - 1)
		_light.light_energy = 0.9
		_light.light_color = Color(0.95, 0.93, 0.88)
		_vp.add_child(_light)
	if _light:
		_light.visible = on

func _process(delta: float) -> void:
	if _vp.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	var p := get_tree().get_first_node_in_group("jogador") as Node3D
	if p == null:
		return
	if not _drag:
		yaw += delta * 0.25
	var target := p.global_position + Vector3(0, 0.05, 0)
	var off := Vector3(sin(yaw), 0.28, cos(yaw)).normalized() * 6.0
	_cam.global_position = target + off
	_cam.look_at(target, Vector3.UP)
	_cam.size = zoom
	_light.global_transform = _cam.global_transform
	_light.rotate_object_local(Vector3.UP, 0.5)
	_light.rotate_object_local(Vector3.RIGHT, -0.4)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_drag = event.pressed
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom = maxf(zoom - 0.2, 1.2)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom = minf(zoom + 0.2, 4.0)
	elif event is InputEventMouseMotion and _drag:
		yaw -= event.relative.x * 0.01
