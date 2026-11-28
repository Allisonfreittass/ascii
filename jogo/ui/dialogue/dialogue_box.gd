## Caixa de diálogo (camada nítida, render-ascii.md §9), estilo terminal.
## Mostra o que o InkBridge devolve: linhas com locutor (texto aparecendo letra a
## letra) e opções numeradas. Enquanto aberta, o jogador fica em cena (não anda
## nem ataca); o mundo continua vivo (não pausa).
## Teclas: E / Enter / Espaço / clique avançam (ou completam o texto);
## 1–9 ou ↑↓ + E escolhem.
extends CanvasLayer

const BG := Color(0.0, 0.0, 0.0, 0.9)
const LINHA := Color(0.78, 0.8, 0.84, 0.55)
const TEXTO := Color(0.88, 0.9, 0.94)
const FRACO := Color(0.58, 0.61, 0.68)
const COR_LOCUTOR := {"MARA": Color(0.95, 0.8, 0.6), "AREN": Color(0.75, 0.86, 1.0), "GARRAN": Color(0.95, 0.65, 0.55)}
const CPS := 55.0

var mono: SystemFont
var _panel: PanelContainer
var _speaker: Label
var _text: Label
var _choices: VBoxContainer
var _hint: Label
var _cur := {}
var _visible_chars := 0.0
var _sel := 0
var _guard := 0.0
var _player: Node
# escolha com tempo: a opção "# silencio # tempo:N" é escolhida se o jogador
# hesitar. A espera aparece como os toques da corneta, não como cronômetro.
var _timer := -1.0
var _timer_total := 0.0
var _silent_index := -1
var _horn: Label

func _ready() -> void:
	layer = 11
	mono = SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "Consolas", "monospace"])
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = mono
	th.default_font_size = 15
	root.theme = th
	add_child(root)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG
	sb.border_color = LINHA
	sb.set_border_width_all(1)
	sb.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -560
	_panel.offset_right = 560
	_panel.offset_bottom = -150
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.custom_minimum_size = Vector2(1120, 150)
	_panel.visible = false
	root.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_speaker = _label("", 12, FRACO)
	v.add_child(_speaker)
	_text = _label("", 17, TEXTO)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 1080
	v.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	v.add_child(_choices)
	_horn = _label("", 13, Color(0.85, 0.7, 0.45))
	v.add_child(_horn)
	_hint = _label("", 11, FRACO)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_hint)
	Events.dialogue_started.connect(_on_started)
	Events.dialogue_ended.connect(_on_ended)

func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func _spaced(t: String) -> String:
	return " ".join(t.to_upper().split(""))

func _on_started(_knot: String) -> void:
	_player = get_tree().get_first_node_in_group("jogador")
	if _player and _player.has_method("set_cutscene"):
		_player.set_cutscene(true)
	_panel.visible = true
	_guard = 0.2
	_advance()

func _on_ended(_knot: String) -> void:
	_panel.visible = false
	_cur = {}
	if _player and is_instance_valid(_player) and _player.has_method("set_cutscene"):
		_player.set_cutscene(false)

func _advance() -> void:
	_cur = InkBridge.next()
	for c in _choices.get_children():
		c.queue_free()
	match _cur.get("type", "end"):
		"line":
			var sp: String = _cur.speaker
			_speaker.text = _spaced(sp) if sp != "" else ""
			_text.text = _cur.text
			_text.add_theme_color_override("font_color", COR_LOCUTOR.get(sp, TEXTO) if sp != "" else FRACO)
			_visible_chars = 0.0
			_text.visible_characters = 0
			_hint.text = "E — continuar"
		"choices":
			_speaker.text = _spaced("Aren")
			_text.text = ""
			_sel = 0
			_timer = -1.0
			_silent_index = -1
			for c in _cur.choices:
				var tempo := -1.0
				var silent := false
				for t in c.tags:
					if t.begins_with("tempo:"):
						tempo = float(t.substr(6))
					if t == "silencio":
						silent = true
				if silent and tempo > 0.0:
					_silent_index = c.index
					_timer = tempo
					_timer_total = tempo
			_draw_choices()
			var nvis: int = _cur.choices.size() - (1 if _silent_index >= 0 else 0)
			_hint.text = "1–%d ou ↑↓ — escolher  ·  E — confirmar" % nvis

func _draw_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()
	for c in _cur.choices:
		if c.index == _silent_index:
			continue  # o silêncio não é uma linha: é não escolher a tempo
		var on: bool = c.index == _sel
		var num: int = c.index + 1 - (1 if _silent_index >= 0 and c.index > _silent_index else 0)
		var l := _label("%s [%d]  %s" % [">" if on else " ", num, c.text], 16, COR_LOCUTOR.AREN if on else FRACO)
		_choices.add_child(l)

func _process(delta: float) -> void:
	_guard -= delta
	if _panel.visible and _cur.get("type", "") == "choices" and _timer > 0.0:
		_timer -= delta
		var played := clampi(int((1.0 - _timer / _timer_total) * 3.0) + 1, 1, 3)
		var marks := PackedStringArray()
		for i in 3:
			marks.append("~~~" if i < played else "   ")
		_horn.text = "a corneta toca  " + "  ".join(marks)
		if _timer <= 0.0:
			_horn.text = ""
			_pick(_silent_index)
	elif _horn.text != "":
		_horn.text = ""
	if _panel.visible and _cur.get("type", "") == "line" and _text.visible_characters < _text.text.length():
		_visible_chars += delta * CPS * float(Profile.config.get("texto", 1.0))
		_text.visible_characters = int(_visible_chars)

func _unhandled_input(event: InputEvent) -> void:
	if not _panel.visible or _guard > 0.0:
		return
	var confirm: bool = event.is_action_pressed("interagir") or event.is_action_pressed("ui_accept") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if _cur.get("type", "") == "line":
		if confirm:
			if _text.visible_characters < _text.text.length():
				_text.visible_characters = -1
				_visible_chars = 9999.0
			else:
				_advance()
			get_viewport().set_input_as_handled()
	elif _cur.get("type", "") == "choices":
		var n: int = _cur.choices.size()
		if event is InputEventKey and event.pressed and not event.echo:
			var k: int = event.physical_keycode
			var visible_idx := []
			for c in _cur.choices:
				if c.index != _silent_index:
					visible_idx.append(c.index)
			if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < visible_idx.size():
				_pick(visible_idx[k - KEY_1])
				get_viewport().set_input_as_handled()
				return
			if k == KEY_UP or k == KEY_W or k == KEY_DOWN or k == KEY_S:
				var step := -1 if (k == KEY_UP or k == KEY_W) else 1
				_sel = posmod(_sel + step, n)
				if _sel == _silent_index:
					_sel = posmod(_sel + step, n)
				_draw_choices()
		if confirm:
			_pick(_sel)
		get_viewport().set_input_as_handled()

func _pick(i: int) -> void:
	InkBridge.choose(i)
	_advance()

## Para testes: avança até o fim escolhendo sempre `pick`.
func auto_play(pick := 0) -> void:
	var guard := 0
	while _panel.visible and guard < 300:
		guard += 1
		if _cur.get("type", "") == "choices":
			_pick(mini(pick, _cur.choices.size() - 1))
		else:
			_advance()
