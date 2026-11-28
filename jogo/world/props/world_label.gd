## Texto preso a um ponto do mundo, desenhado na camada nítida quando Aren está
## perto (o que está escrito em paredes e livros). O texto vem de uma função das
## flags, então muda com o que aconteceu (o registro da capela).
extends Node3D

@export var radius := 4.0
## Callable que devolve o texto ("" = nada).
var text_fn: Callable

var _label: Label
var _player: Node3D

func _ready() -> void:
	_label = Label.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "monospace"])
	_label.add_theme_font_override("font", mono)
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.7))
	_label.add_theme_constant_override("outline_size", 5)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.modulate.a = 0.0
	_attach.call_deferred()

func _attach() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.add_world_label(_label)

func _process(delta: float) -> void:
	if _label == null or not _label.is_inside_tree():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("jogador")
		if _player == null:
			return
	var t: String = text_fn.call() if text_fn.is_valid() else ""
	var near := t != "" and _player.global_position.distance_to(global_position) < radius
	_label.text = t
	_label.modulate.a = move_toward(_label.modulate.a, 1.0 if near else 0.0, delta * 2.5)
	var view := get_tree().get_first_node_in_group("ascii_view")
	if view and not view.cam.is_position_behind(global_position):
		var uv: Vector2 = view.cam.unproject_position(global_position) / Vector2(view.world_vp.size)
		var px: Vector2 = uv * (_label.get_parent() as Control).size
		var cp: Vector2 = view.cell_px
		_label.position = (px / cp).floor() * cp - Vector2(_label.size.x * 0.5, 0)
