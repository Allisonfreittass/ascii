## Menu de pausa (Esc): Continuar, Configurações, Salvar e sair para o título.
## Filho da HUD. Não abre por cima de outra tela (inventário e mapa pausam o
## jogo; atributos e cenas põem Aren em CENA), nem em diálogo ou com Aren morto.
## Em combate não salva: o save do jogo é sempre fora de luta, então "sair"
## volta ao último save (fogueira, capítulo, escolha).
extends CanvasLayer

const Opcoes := preload("res://ui/config_opcoes.gd")
const TITULO := "res://ui/title/title.tscn"
const SEL := Color(0.98, 0.86, 0.62)
const NORMAL := Color(0.72, 0.74, 0.8)
const FRACO := Color(0.5, 0.52, 0.58)

var aberto := false
var _cfg := false        # mostrando as configurações
var _sel := 0
var _confirma := false   # pediu para sair: "Esc/E de novo"
var _mono: SystemFont
var _dim: ColorRect
var _box: VBoxContainer

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pausa")
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "Consolas", "Courier New", "monospace"])
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.5)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_dim)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.92)
	sb.border_color = Color(0.78, 0.8, 0.84, 0.55)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(560, 0)
	panel.position = Vector2(680, 380)
	root.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	panel.add_child(_box)
	visible = false

func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", _mono)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l

func _em_combate() -> bool:
	return Telemetry.in_combat

func _itens() -> Array:
	if _cfg:
		return Opcoes.items()
	var sair := "Sair para o título (volta ao último save)" if _em_combate() else "Salvar e sair para o título"
	return [["Continuar", ""], ["Configurações", ""], [sair, ""]]

func _redraw() -> void:
	for ch in _box.get_children():
		ch.queue_free()
	_box.add_child(_label(" ".join(("CONFIGURAÇÕES" if _cfg else "PAUSA").split("")), 12, Color(0.6, 0.62, 0.68)))
	var it := _itens()
	for i in it.size():
		var on := i == _sel
		var val: String = ("< %s >" % it[i][1]) if it[i][1] != "" else ""
		_box.add_child(_label(("> " if on else "  ") + "%-22s %s" % [it[i][0], val], 16, SEL if on else NORMAL))
	if _confirma:
		_box.add_child(_label("Em combate o progresso desde o último save se perde. E — sair  ·  Esc — ficar", 11, SEL))
	elif _cfg:
		_box.add_child(_label("←→ / E — mudar  ·  Esc — voltar", 11, FRACO))
	else:
		_box.add_child(_label("↑↓ — escolher  ·  E — confirmar  ·  Esc — continuar", 11, FRACO))

## Pode abrir agora? (nenhuma outra tela, cena ou diálogo)
func pode_abrir() -> bool:
	if get_tree().paused or InkBridge.active:
		return false
	if get_tree().get_first_node_in_group("painel_atributos"):
		return false
	var p := get_tree().get_first_node_in_group("jogador")
	if p and p.get("estado") != null and int(p.get("estado")) >= 7:   # MORTO, CENA
		return false
	return true

func abrir() -> void:
	aberto = true
	_cfg = false
	_confirma = false
	_sel = 0
	visible = true
	get_tree().paused = true
	_redraw()

func fechar() -> void:
	aberto = false
	visible = false
	get_tree().paused = false

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.physical_keycode
	if not aberto:
		if k == KEY_ESCAPE and pode_abrir():
			abrir()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	var n := _itens().size()
	var ok := k in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if _confirma:
		if ok:
			_sair(false)
		elif k == KEY_ESCAPE:
			_confirma = false
			_redraw()
		return
	match k:
		KEY_UP, KEY_W:
			_sel = posmod(_sel - 1, n)
		KEY_DOWN, KEY_S:
			_sel = posmod(_sel + 1, n)
		KEY_ESCAPE:
			if _cfg:
				_cfg = false
				_sel = 1
			else:
				fechar()
				return
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			if _cfg and _sel != Opcoes.VOLTAR:
				Opcoes.change(_sel, -1 if k in [KEY_LEFT, KEY_A] else 1)
		_:
			if not ok:
				return
			if _cfg:
				if not Opcoes.change(_sel, 0):
					_cfg = false
					_sel = 1
			else:
				match _sel:
					0:
						fechar()
						return
					1:
						_cfg = true
						_sel = 0
					2:
						if _em_combate():
							_confirma = true
						else:
							_sair(true)
							return
	_redraw()

func _sair(salvar: bool) -> void:
	if salvar:
		SaveSystem.save_now("pausa")
	aberto = false
	get_tree().paused = false
	get_tree().change_scene_to_file(TITULO)
